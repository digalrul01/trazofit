import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:uuid/uuid.dart';

import '../models/app_models.dart';

/// Strips UTF-8/UTF-16 BOM, stray null bytes and normalizes CRLF/CR line
/// endings to LF so pasted or Android-shared CSV files parse cleanly.
String normalizeCsvText(String rawCsv) {
  var text = rawCsv.replaceAll('\u0000', '');
  while (text.startsWith('\uFEFF')) {
    text = text.substring(1);
  }
  if (text.startsWith('\u00EF\u00BB\u00BF')) {
    text = text.substring(3);
  }
  return text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
}

/// Decodes raw CSV bytes handling UTF-8 BOM, UTF-16 LE/BE BOM, UTF-8, and
/// Latin-1 fallback for files exported by spreadsheets or mobile apps.
String decodeCsvBytes(List<int> bytes, {bool allowMalformed = false}) {
  if (bytes.isEmpty) {
    return '';
  }
  if (bytes.length >= 2) {
    final isUtf16Le = bytes[0] == 0xFF && bytes[1] == 0xFE;
    final isUtf16Be = bytes[0] == 0xFE && bytes[1] == 0xFF;
    if (isUtf16Le || isUtf16Be) {
      final codeUnits = <int>[];
      for (var i = 2; i + 1 < bytes.length; i += 2) {
        final unit = isUtf16Le
            ? (bytes[i] | (bytes[i + 1] << 8))
            : ((bytes[i] << 8) | bytes[i + 1]);
        codeUnits.add(unit);
      }
      return normalizeCsvText(String.fromCharCodes(codeUnits));
    }
  }
  final slice = (bytes.length >= 3 &&
          bytes[0] == 0xEF &&
          bytes[1] == 0xBB &&
          bytes[2] == 0xBF)
      ? bytes.sublist(3)
      : bytes;
  String decoded;
  try {
    decoded = utf8.decode(slice, allowMalformed: false);
  } on FormatException {
    decoded = allowMalformed
        ? utf8.decode(slice, allowMalformed: true)
        : latin1.decode(slice);
  }
  return normalizeCsvText(decoded);
}

/// Offloads [decodeCsvBytes] to a background isolate for large files (>16 KB)
/// so decoding never blocks the UI thread.
Future<String> decodeCsvBytesAsync(
  List<int> bytes, {
  bool allowMalformed = false,
}) async {
  if (bytes.length > 16384) {
    return Isolate.run(
      () => decodeCsvBytes(bytes, allowMalformed: allowMalformed),
    );
  }
  return decodeCsvBytes(bytes, allowMalformed: allowMalformed);
}

/// Reads a CSV [file] safely as bytes, stripping any UTF-8 BOM and
/// normalizing CRLF/CR line endings.
Future<String> readCsvFileSafely(File file) async {
  final bytes = await file.readAsBytes();
  return decodeCsvBytesAsync(bytes);
}

/// Preview result produced before confirming a Hevy-style CSV import.
class HevyImportPreview {
  const HevyImportPreview({
    required this.newSessions,
    required this.duplicateSessionsCount,
    required this.totalRowsParsed,
    required this.skippedRowsCount,
  });

  final List<WorkoutSession> newSessions;
  final int duplicateSessionsCount;
  final int totalRowsParsed;
  final int skippedRowsCount;

  int get totalSetsToImport =>
      newSessions.fold<int>(0, (sum, session) => sum + session.sets.length);

  bool get hasSessionsToImport => newSessions.isNotEmpty;
}

/// Detects the CSV column delimiter (`;`, `\t`, or `,`) from the header line
/// outside double-quoted strings.
String _detectCsvDelimiter(String cleanedCsv) {
  final firstLineEnd = cleanedCsv.indexOf('\n');
  final headerLine =
      firstLineEnd >= 0 ? cleanedCsv.substring(0, firstLineEnd) : cleanedCsv;
  var commas = 0;
  var semicolons = 0;
  var tabs = 0;
  var inQuotes = false;
  for (var i = 0; i < headerLine.length; i++) {
    final ch = headerLine[i];
    if (ch == '"') {
      inQuotes = !inQuotes;
    } else if (!inQuotes) {
      if (ch == ',') commas++;
      if (ch == ';') semicolons++;
      if (ch == '\t') tabs++;
    }
  }
  if (semicolons > commas && semicolons >= tabs) return ';';
  if (tabs > commas && tabs > semicolons) return '\t';
  return ',';
}

/// Parses RFC 4180 CSV text into rows of cell strings, handling `,`, `;`, or
/// `\t` delimiters, quoted fields, doubled quotes (`""`), embedded newlines,
/// CRLF/LF and UTF-8 BOM.
List<List<String>> parseCsvRows(String rawCsv) {
  final cleaned = normalizeCsvText(rawCsv);
  if (cleaned.trim().isEmpty) {
    return const [];
  }

  final delimiter = _detectCsvDelimiter(cleaned);
  final rows = <List<String>>[];
  var currentRow = <String>[];
  final cell = StringBuffer();
  var inQuotes = false;

  for (var i = 0; i < cleaned.length; i++) {
    final ch = cleaned[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < cleaned.length && cleaned[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        cell.write(ch);
      }
    } else {
      if (ch == '"') {
        inQuotes = true;
      } else if (ch == delimiter) {
        currentRow.add(cell.toString());
        cell.clear();
      } else if (ch == '\r') {
        if (i + 1 < cleaned.length && cleaned[i + 1] == '\n') {
          i++;
        }
        currentRow.add(cell.toString());
        cell.clear();
        if (currentRow.any((v) => v.trim().isNotEmpty)) {
          rows.add(currentRow);
        }
        currentRow = <String>[];
      } else if (ch == '\n') {
        currentRow.add(cell.toString());
        cell.clear();
        if (currentRow.any((v) => v.trim().isNotEmpty)) {
          rows.add(currentRow);
        }
        currentRow = <String>[];
      } else {
        cell.write(ch);
      }
    }
  }

  if (cell.isNotEmpty || currentRow.isNotEmpty) {
    currentRow.add(cell.toString());
    if (currentRow.any((v) => v.trim().isNotEmpty)) {
      rows.add(currentRow);
    }
  }
  return rows;
}

/// Parses [rawCsv] off the main UI isolate when large so heavy imports do not
/// freeze frames or trigger ANRs.
Future<HevyImportPreview> parseHevyWorkoutsCsvAsync({
  required String rawCsv,
  required List<Exercise> exercises,
  required List<WorkoutSession> existingSessions,
}) async {
  if (rawCsv.length > 12000) {
    return Isolate.run(() {
      const uuid = Uuid();
      return parseHevyWorkoutsCsv(
        rawCsv: rawCsv,
        exercises: exercises,
        existingSessions: existingSessions,
        generateId: uuid.v4,
      );
    });
  }
  const uuid = Uuid();
  return parseHevyWorkoutsCsv(
    rawCsv: rawCsv,
    exercises: exercises,
    existingSessions: existingSessions,
    generateId: uuid.v4,
  );
}

/// Parses a Hevy-style workout CSV export (English/Spanish column variants)
/// into [WorkoutSession] records grouped by workout date & title, filtering out
/// sessions already present in [existingSessions] to avoid duplicates.
HevyImportPreview parseHevyWorkoutsCsv({
  required String rawCsv,
  required List<Exercise> exercises,
  required List<WorkoutSession> existingSessions,
  required String Function() generateId,
}) {
  final exerciseIndex = _HevyExerciseLookupIndex(exercises);
  final rows = parseCsvRows(rawCsv);
  if (rows.length < 2) {
    return const HevyImportPreview(
      newSessions: [],
      duplicateSessionsCount: 0,
      totalRowsParsed: 0,
      skippedRowsCount: 0,
    );
  }

  final headers = rows.first.map(_normalizeHeader).toList();
  final colIndex = <String, int>{
    for (var i = 0; i < headers.length; i++) headers[i]: i,
  };

  int? findCol(List<String> candidates, {bool Function(String)? fuzzyMatch}) {
    for (final c in candidates) {
      final idx = colIndex[c];
      if (idx != null) return idx;
    }
    if (fuzzyMatch != null) {
      for (var i = 0; i < headers.length; i++) {
        if (fuzzyMatch(headers[i])) return i;
      }
    }
    return null;
  }

  final titleCol = findCol([
    'title',
    'titulo',
    'routine_name',
    'workout_title',
    'workout_name',
    'rutina',
    'entrenamiento',
    'nombre_rutina',
    'nombre_de_la_rutina',
    'nombre_del_entrenamiento',
    'nombre',
  ]);
  final startCol = findCol([
    'start_time',
    'date',
    'started_at',
    'fecha',
    'fecha_de_inicio',
    'fecha_inicio',
    'hora_de_inicio',
    'inicio',
  ]);
  final endCol = findCol([
    'end_time',
    'completed_at',
    'fecha_de_fin',
    'fecha_de_finalizacion',
    'fecha_fin',
    'hora_de_fin',
    'hora_de_finalizacion',
    'fin',
  ]);
  final exerciseCol = findCol(
    [
      'exercise_title',
      'exercise_name',
      'exercise',
      'ejercicio',
      'nombre_del_ejercicio',
      'nombre_ejercicio',
      'titulo_del_ejercicio',
      'titulo_ejercicio',
    ],
    fuzzyMatch: (h) =>
        (h.contains('exercise') || h.contains('ejercicio')) &&
        !h.contains('note') &&
        !h.contains('nota'),
  );
  final setIndexCol = findCol([
    'set_index',
    'set_number',
    'serie',
    'numero_de_serie',
    'num_serie',
    'indice_de_serie',
    'indice_serie',
    'set',
  ]);
  final setTypeCol = findCol([
    'set_type',
    'is_warmup',
    'tipo_serie',
    'tipo_de_serie',
    'tipo',
  ]);
  final completedCol = findCol([
    'completed',
    'is_completed',
    'is_set_completed',
    'completada',
    'serie_completada',
  ]);
  final weightKgCol = findCol(
    [
      'weight_kg',
      'weight',
      'peso_kg',
      'peso',
      'peso_en_kg',
      'weight_in_kg',
      'carga',
      'kg',
      'kilogramos',
    ],
    fuzzyMatch: (h) =>
        (h.contains('weight') || h.contains('peso')) &&
        !h.contains('lb') &&
        !h.contains('libra'),
  );
  final weightLbsCol = findCol(
    ['weight_lbs', 'lbs', 'peso_lbs', 'peso_en_lbs', 'weight_lb', 'libras'],
    fuzzyMatch: (h) =>
        (h.contains('weight') || h.contains('peso')) &&
        (h.contains('lb') || h.contains('libra')),
  );
  final repsCol = findCol(
    ['reps', 'repeticiones', 'repeticion', 'rep'],
    fuzzyMatch: (h) => h.startsWith('rep'),
  );
  final durationCol = findCol([
    'duration_seconds',
    'duracion_segundos',
    'duration',
    'duracion',
    'seconds',
    'segundos',
  ]);
  final distanceCol = findCol([
    'distance_km',
    'distancia_km',
    'distance',
    'distancia',
  ]);
  final notesCol = findCol([
    'description',
    'comment',
    'workout_notes',
    'exercise_notes',
    'notas',
    'descripcion',
    'comentarios',
  ]);

  if (exerciseCol == null) {
    return HevyImportPreview(
      newSessions: const [],
      duplicateSessionsCount: 0,
      totalRowsParsed: rows.length - 1,
      skippedRowsCount: rows.length - 1,
    );
  }

  String cellAt(List<String> row, int? idx) {
    if (idx == null || idx < 0 || idx >= row.length) return '';
    return row[idx].trim();
  }

  final groups = <String, _HevySessionAccumulator>{};
  var skipped = 0;
  var parsedCount = 0;

  for (final row in rows.skip(1)) {
    final exerciseName = cellAt(row, exerciseCol);
    if (exerciseName.isEmpty) {
      skipped++;
      continue;
    }

    final rawStart = cellAt(row, startCol);
    final rawEnd = cellAt(row, endCol);
    final parsedStart = parseHevyDateTime(rawStart) ?? DateTime.now();
    final parsedEnd = parseHevyDateTime(rawEnd) ??
        parsedStart.add(const Duration(minutes: 45));
    final rawTitle = cellAt(row, titleCol);
    final title = rawTitle.isEmpty ? 'Hevy Workout' : rawTitle;
    final notes = cellAt(row, notesCol);

    final rawWeightKgCell = cellAt(row, weightKgCol);
    final rawWeightKgValue = _parseCsvDouble(rawWeightKgCell);
    final rawWeightKg = rawWeightKgValue != null &&
            RegExp(r'(?:^|\d|\s)lbs?\b', caseSensitive: false)
                .hasMatch(rawWeightKgCell)
        ? rawWeightKgValue * 0.45359237
        : rawWeightKgValue;
    final rawWeightLbs = _parseCsvDouble(cellAt(row, weightLbsCol));
    final double weightKg;
    if (rawWeightKg != null && rawWeightKg > 0) {
      weightKg = rawWeightKg;
    } else if (rawWeightLbs != null && rawWeightLbs > 0) {
      weightKg = rawWeightLbs * 0.45359237;
    } else {
      weightKg = rawWeightKg ?? 0.0;
    }

    final reps = _parseCsvInt(cellAt(row, repsCol)) ?? 0;
    final durationSeconds = _parseCsvInt(cellAt(row, durationCol)) ?? 0;
    final distanceKm = _parseCsvDouble(cellAt(row, distanceCol)) ?? 0.0;
    final isWarmup = _isWarmupLabel(cellAt(row, setTypeCol));
    final completed = _parseImportedCompleted(cellAt(row, completedCol));

    final rawSetIndex = int.tryParse(cellAt(row, setIndexCol));
    final exerciseId = exerciseIndex.resolve(exerciseName);

    final groupKey = _hevySessionGroupKey(parsedStart, title);
    final acc = groups.putIfAbsent(
      groupKey,
      () => _HevySessionAccumulator(
        title: title,
        startedAt: parsedStart,
        completedAt: parsedEnd.isBefore(parsedStart)
            ? parsedStart.add(const Duration(minutes: 45))
            : parsedEnd,
        comment: notes,
      ),
    );

    acc.rawEntries.add(
      _ParsedSetSeed(
        exerciseId: exerciseId,
        exerciseName: exerciseName,
        rawSetNumber: rawSetIndex ?? (acc.rawEntries.length + 1),
        isWarmup: isWarmup,
        weightKg: max<double>(0, weightKg),
        reps: max(0, reps),
        completedAt: acc.completedAt,
        completed: completed,
        durationSeconds: max(0, durationSeconds),
        distanceKm: max<double>(0, distanceKm),
      ),
    );
    parsedCount++;
  }

  final groupedResult = _buildSessionsFromGroups(
    groups: groups,
    existingSessions: existingSessions,
    generateId: generateId,
  );

  return HevyImportPreview(
    newSessions: groupedResult.newSessions,
    duplicateSessionsCount: groupedResult.duplicateCount,
    totalRowsParsed: parsedCount,
    skippedRowsCount: skipped,
  );
}

/// Checks whether [candidate] duplicates [existing] by calendar day, normalized
/// title, total sets and total volume (`±1.0 kg`).
bool isDuplicateWorkoutSession(
  WorkoutSession candidate,
  WorkoutSession existing,
) {
  final candDate = (candidate.completedAt ?? candidate.startedAt).toLocal();
  final existDate = (existing.completedAt ?? existing.startedAt).toLocal();
  final sameDay = candDate.year == existDate.year &&
      candDate.month == existDate.month &&
      candDate.day == existDate.day;
  if (!sameDay) return false;

  final sameTitle = candidate.routineName.trim().toLowerCase() ==
      existing.routineName.trim().toLowerCase();
  if (!sameTitle) return false;

  final sameSetCount = candidate.totalSets == existing.totalSets;
  final closeVolume =
      (candidate.totalVolume - existing.totalVolume).abs() <= 1.0;
  return sameSetCount && closeVolume;
}

/// Returns `true` when [session] was imported from Hevy, safely excluding
/// manually recorded workouts and custom user routines.
bool isHevyImportedSession(
  WorkoutSession session, {
  List<Routine> routines = const [],
}) {
  final idLower = session.id.trim().toLowerCase();
  if (idLower.startsWith('hevy_')) {
    return true;
  }
  if (session.routineId.trim() == 'hevy_import') {
    return true;
  }
  final hasHevySet = session.sets.any((set) {
    final setId = set.id.trim().toLowerCase();
    final exId = set.exerciseId.trim().toLowerCase();
    return setId.startsWith('hevy_') || exId.startsWith('hevy_');
  });
  if (hasHevySet) {
    return true;
  }
  final matchingRoutine =
      routines.where((r) => r.id == session.routineId).firstOrNull;
  if (matchingRoutine != null) {
    final notes = matchingRoutine.notes.trim();
    final isHevyRoutine =
        notes == 'Importada desde Hevy' || notes == 'Imported from Hevy';
    if (isHevyRoutine) {
      final sessionDate = (session.completedAt ?? session.startedAt).toLocal();
      if (!sessionDate.isAfter(
        matchingRoutine.updatedAt.toLocal().add(const Duration(minutes: 1)),
      )) {
        return true;
      }
    }
  }
  return false;
}

/// Result returned when deriving reusable [Routine] definitions from imported
/// workout sessions.
class ImportedRoutinesResult {
  const ImportedRoutinesResult({
    required this.routines,
    required this.createdCount,
    required this.updatedSessions,
  });

  final List<Routine> routines;
  final int createdCount;
  final List<WorkoutSession> updatedSessions;
}

/// Creates or updates reusable [Routine] entries from [importedSessions] while
/// deduplicating by normalized routine name or ordered exercise structure.
ImportedRoutinesResult buildRoutinesFromImportedSessions({
  required List<WorkoutSession> importedSessions,
  required List<Routine> existingRoutines,
  required String Function() generateId,
  bool isEnglish = false,
}) {
  if (importedSessions.isEmpty) {
    return ImportedRoutinesResult(
      routines: existingRoutines,
      createdCount: 0,
      updatedSessions: const [],
    );
  }

  final sortedDesc = [...importedSessions]..sort(
      (a, b) => (b.completedAt ?? b.startedAt)
          .compareTo(a.completedAt ?? a.startedAt),
    );

  // Pick the newest session as the representative template per routine name
  // and count occurrences so one-off historical titles don't drown active ones.
  const genericWorkoutNames = {
    'hevy workout',
    'workout',
    'entrenamiento',
    'entreno',
    'untitled',
    'rutina',
    'sesion',
  };
  const maxNewImportedRoutines = 6;

  final repByNormName = <String, WorkoutSession>{};
  final countByNormName = <String, int>{};
  for (final session in sortedDesc) {
    final norm = _normalizeToken(session.routineName);
    final key = norm.isEmpty ? 'hevy_workout' : norm;
    countByNormName[key] = (countByNormName[key] ?? 0) + 1;
    repByNormName.putIfAbsent(key, () => session);
  }

  final prioritizedEntries = repByNormName.entries.toList()
    ..sort((a, b) {
      final countDiff =
          (countByNormName[b.key] ?? 0) - (countByNormName[a.key] ?? 0);
      if (countDiff != 0) return countDiff;
      return (b.value.completedAt ?? b.value.startedAt)
          .compareTo(a.value.completedAt ?? a.value.startedAt);
    });

  final nextRoutines = [...existingRoutines];
  final routineIdxByNormName = <String, int>{};
  for (var i = 0; i < nextRoutines.length; i++) {
    final norm = _normalizeToken(nextRoutines[i].name);
    if (norm.isNotEmpty) {
      routineIdxByNormName.putIfAbsent(norm, () => i);
    }
  }
  final resolvedRoutineIdByNormName = <String, String>{};
  var createdCount = 0;

  for (final entry in prioritizedEntries) {
    final normName = entry.key;
    final templateSession = entry.value;
    final candidateExercises = _routineExercisesFromSession(
      templateSession,
      generateId,
    );
    if (candidateExercises.isEmpty) continue;

    final sessionDate =
        (templateSession.completedAt ?? templateSession.startedAt).toLocal();
    final rawName = templateSession.routineName.trim();
    final displayName = rawName.isNotEmpty
        ? rawName
        : (isEnglish ? 'Hevy Workout' : 'Rutina Hevy');

    final nameMatchIdx = routineIdxByNormName[normName];
    if (nameMatchIdx != null) {
      final existing = nextRoutines[nameMatchIdx];
      resolvedRoutineIdByNormName[normName] = existing.id;
      if (existing.exercises.isEmpty ||
          sessionDate.isAfter(existing.updatedAt)) {
        nextRoutines[nameMatchIdx] = existing.copyWith(
          exercises: candidateExercises,
          updatedAt: sessionDate,
        );
      }
      continue;
    }

    final structureMatchIdx = nextRoutines.indexWhere(
      (r) => _hasSameExerciseStructure(r.exercises, candidateExercises),
    );
    if (structureMatchIdx >= 0) {
      resolvedRoutineIdByNormName[normName] =
          nextRoutines[structureMatchIdx].id;
      continue;
    }

    if (genericWorkoutNames.contains(normName) ||
        createdCount >= maxNewImportedRoutines) {
      continue;
    }

    final newRoutineId = generateId();
    nextRoutines.add(
      Routine(
        id: newRoutineId,
        name: displayName,
        notes: isEnglish ? 'Imported from Hevy' : 'Importada desde Hevy',
        isTemplate: false,
        exercises: candidateExercises,
        updatedAt: sessionDate,
      ),
    );
    routineIdxByNormName[normName] = nextRoutines.length - 1;
    resolvedRoutineIdByNormName[normName] = newRoutineId;
    createdCount++;
  }

  final updatedSessions = importedSessions.map((session) {
    final norm = _normalizeToken(session.routineName);
    final key = norm.isEmpty ? 'hevy_workout' : norm;
    final resolvedId = resolvedRoutineIdByNormName[key];
    final shouldReplaceId = session.routineId.trim().isEmpty ||
        session.routineId == 'hevy_import' ||
        session.routineId == 'json_import';
    if (resolvedId != null && shouldReplaceId) {
      return session.copyWith(routineId: resolvedId);
    }
    return session;
  }).toList();

  return ImportedRoutinesResult(
    routines: nextRoutines,
    createdCount: createdCount,
    updatedSessions: updatedSessions,
  );
}

List<RoutineExercise> _routineExercisesFromSession(
  WorkoutSession session,
  String Function() generateId,
) {
  final orderedExerciseIds = <String>[];
  final setsByExercise = <String, List<WorkoutSetEntry>>{};
  for (final set in session.sets) {
    if (set.exerciseId.trim().isEmpty) continue;
    if (!setsByExercise.containsKey(set.exerciseId)) {
      orderedExerciseIds.add(set.exerciseId);
      setsByExercise[set.exerciseId] = <WorkoutSetEntry>[];
    }
    setsByExercise[set.exerciseId]!.add(set);
  }

  final result = <RoutineExercise>[];
  for (var i = 0; i < orderedExerciseIds.length; i++) {
    final exerciseId = orderedExerciseIds[i];
    final exSets = setsByExercise[exerciseId]!;
    final working = exSets.where((s) => !s.isWarmup).toList();
    final warmupCount = working.isEmpty ? 0 : exSets.length - working.length;
    final effectiveSets = working.isEmpty ? exSets : working;
    final workingCount = max(1, effectiveSets.length);

    final validReps =
        effectiveSets.map((s) => s.reps).where((r) => r > 0).toList();
    final minReps = validReps.isEmpty ? 10 : validReps.reduce(min).clamp(1, 50);
    final maxReps =
        validReps.isEmpty ? 10 : validReps.reduce(max).clamp(minReps, 50);
    final restSeconds =
        exSets.first.restSeconds > 0 ? exSets.first.restSeconds : 90;

    result.add(
      RoutineExercise(
        id: generateId(),
        exerciseId: exerciseId,
        order: i,
        warmupSets: warmupCount,
        workingSets: workingCount,
        targetReps: maxReps,
        targetRepsMin: minReps,
        targetRepsMax: maxReps,
        restSeconds: restSeconds,
        notes: '',
      ),
    );
  }
  return result;
}

bool _hasSameExerciseStructure(
  List<RoutineExercise> a,
  List<RoutineExercise> b,
) {
  if (a.isEmpty || a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i].exerciseId != b[i].exerciseId) return false;
  }
  return true;
}

/// Parses Hevy export timestamps such as:
/// - ISO-8601: `2026-12-01T18:00:00Z`, `2026-12-01 18:00:00`
/// - Hevy human format: `1 Dec 2026, 18:00`, `28 Nov 2026, 09:15`
/// - Slash format: `01/12/2026 18:00`
DateTime? parseHevyDateTime(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  final iso = DateTime.tryParse(trimmed.replaceFirst(' ', 'T'));
  if (iso != null) return iso.toLocal();

  const months = {
    'jan': 1,
    'ene': 1,
    'feb': 2,
    'mar': 3,
    'apr': 4,
    'abr': 4,
    'may': 5,
    'jun': 6,
    'jul': 7,
    'aug': 8,
    'ago': 8,
    'sep': 9,
    'set': 9,
    'oct': 10,
    'nov': 11,
    'dec': 12,
    'dic': 12,
  };

  int adjustAmPm(int hour, String? ampm) {
    if (ampm == null) return hour;
    final lower = ampm.toLowerCase();
    if (lower == 'pm' && hour < 12) return hour + 12;
    if (lower == 'am' && hour == 12) return 0;
    return hour;
  }

  // `1 Dec 2026, 18:00` or `1 dic. 2026, 18:00` or `1 de dic. de 2026, 6:30 PM`
  final dayFirstMatch = RegExp(
    r'^(\d{1,2})\s+(?:de\s+)?([A-Za-zÀ-ÿ]{3,})\.?\s+(?:de\s+)?(\d{4})(?:[,\s]+(\d{1,2}):(\d{2})(?::(\d{2}))?\s*(am|pm)?)?$',
    caseSensitive: false,
  ).firstMatch(trimmed);
  if (dayFirstMatch != null) {
    final day = int.parse(dayFirstMatch.group(1)!);
    final monthKey = dayFirstMatch.group(2)!.toLowerCase().substring(0, 3);
    final month = months[monthKey];
    final year = int.parse(dayFirstMatch.group(3)!);
    final rawHour = int.tryParse(dayFirstMatch.group(4) ?? '12') ?? 12;
    final hour = adjustAmPm(rawHour, dayFirstMatch.group(7));
    final minute = int.tryParse(dayFirstMatch.group(5) ?? '0') ?? 0;
    final second = int.tryParse(dayFirstMatch.group(6) ?? '0') ?? 0;
    if (month != null) {
      return DateTime(year, month, day, hour, minute, second);
    }
  }

  // US Hevy export format: `Dec 1, 2026, 18:00` or `Dec 1, 2026, 6:00 PM`
  final monthFirstMatch = RegExp(
    r'^([A-Za-zÀ-ÿ]{3,})\.?\s+(\d{1,2}),\s*(\d{4})(?:[,\s]+(\d{1,2}):(\d{2})(?::(\d{2}))?\s*(am|pm)?)?$',
    caseSensitive: false,
  ).firstMatch(trimmed);
  if (monthFirstMatch != null) {
    final monthKey = monthFirstMatch.group(1)!.toLowerCase().substring(0, 3);
    final month = months[monthKey];
    final day = int.parse(monthFirstMatch.group(2)!);
    final year = int.parse(monthFirstMatch.group(3)!);
    final rawHour = int.tryParse(monthFirstMatch.group(4) ?? '12') ?? 12;
    final hour = adjustAmPm(rawHour, monthFirstMatch.group(7));
    final minute = int.tryParse(monthFirstMatch.group(5) ?? '0') ?? 0;
    final second = int.tryParse(monthFirstMatch.group(6) ?? '0') ?? 0;
    if (month != null) {
      return DateTime(year, month, day, hour, minute, second);
    }
  }

  final slashMatch = RegExp(
    r'^(\d{1,2})/(\d{1,2})/(\d{4})(?:[\s,]+(\d{1,2}):(\d{2})(?::(\d{2}))?\s*(am|pm)?)?$',
    caseSensitive: false,
  ).firstMatch(trimmed);
  if (slashMatch != null) {
    var first = int.parse(slashMatch.group(1)!);
    var second = int.parse(slashMatch.group(2)!);
    final year = int.parse(slashMatch.group(3)!);
    if (second > 12 && first <= 12) {
      final tmp = first;
      first = second;
      second = tmp;
    }
    final rawHour = int.tryParse(slashMatch.group(4) ?? '12') ?? 12;
    final hour = adjustAmPm(rawHour, slashMatch.group(7));
    final minute = int.tryParse(slashMatch.group(5) ?? '0') ?? 0;
    final sec = int.tryParse(slashMatch.group(6) ?? '0') ?? 0;
    return DateTime(year, second, first, hour, minute, sec);
  }

  return null;
}

String _hevySessionGroupKey(DateTime startedAt, String title) {
  return '${startedAt.year}-${startedAt.month}-${startedAt.day}_${startedAt.hour}:${startedAt.minute}_${title.toLowerCase()}';
}

bool _isWarmupLabel(String rawLabel) {
  final rawSetType = rawLabel.trim().toLowerCase();
  return rawSetType == 'true' ||
      rawSetType == '1' ||
      rawSetType.contains('warmup') ||
      rawSetType.contains('warm_up') ||
      rawSetType.contains('calentamiento') ||
      rawSetType == 'w' ||
      rawSetType == 'c';
}

({List<WorkoutSession> newSessions, int duplicateCount})
_buildSessionsFromGroups({
  required Map<String, _HevySessionAccumulator> groups,
  required List<WorkoutSession> existingSessions,
  required String Function() generateId,
}) {
  final parsedSessions = <WorkoutSession>[];
  for (final acc in groups.values) {
    if (acc.rawEntries.isEmpty) continue;
    final sets = _buildNormalizedSets(acc.rawEntries, generateId);
    final rawId = generateId();
    final hevyId = rawId.startsWith('hevy_') ? rawId : 'hevy_$rawId';
    parsedSessions.add(
      WorkoutSession(
        id: hevyId,
        routineId: 'hevy_import',
        routineName: acc.title,
        startedAt: acc.startedAt,
        completedAt: acc.completedAt,
        sets: sets,
        notes: acc.comment,
        comment: acc.comment,
      ),
    );
  }

  final nonDuplicates = <WorkoutSession>[];
  var duplicateCount = 0;

  for (final candidate in parsedSessions) {
    final isDuplicate = existingSessions.any(
          (existing) => isDuplicateWorkoutSession(candidate, existing),
        ) ||
        nonDuplicates.any(
          (pending) => isDuplicateWorkoutSession(candidate, pending),
        );
    if (isDuplicate) {
      duplicateCount++;
    } else {
      nonDuplicates.add(candidate);
    }
  }

  nonDuplicates.sort(
    (a, b) => (b.completedAt ?? b.startedAt)
        .compareTo(a.completedAt ?? a.startedAt),
  );

  return (newSessions: nonDuplicates, duplicateCount: duplicateCount);
}

List<WorkoutSetEntry> _buildNormalizedSets(
  List<_ParsedSetSeed> rawEntries,
  String Function() generateId,
) {
  final warmupsByExercise = <String, int>{};
  final workingByExercise = <String, int>{};
  final result = <WorkoutSetEntry>[];

  for (final seed in rawEntries) {
    final int setNum;
    if (seed.isWarmup) {
      setNum = (warmupsByExercise[seed.exerciseId] ?? 0) + 1;
      warmupsByExercise[seed.exerciseId] = setNum;
    } else {
      setNum = (workingByExercise[seed.exerciseId] ?? 0) + 1;
      workingByExercise[seed.exerciseId] = setNum;
    }
    result.add(
      WorkoutSetEntry(
        id: generateId(),
        exerciseId: seed.exerciseId,
        exerciseName: seed.exerciseName,
        setNumber: setNum,
        isWarmup: seed.isWarmup,
        weightKg: seed.weightKg,
        reps: seed.reps,
        restSeconds: 90,
        completed: seed.completed,
        completedAt: seed.completedAt,
        durationSeconds: seed.durationSeconds,
        distanceKm: seed.distanceKm,
      ),
    );
  }
  return result;
}

class _IndexedCatalogExercise {
  const _IndexedCatalogExercise({
    required this.id,
    required this.enNorm,
    required this.esNorm,
    required this.enTokens,
    required this.esTokens,
  });

  final String id;
  final String enNorm;
  final String esNorm;
  final Set<String> enTokens;
  final Set<String> esTokens;
}

/// Pre-indexes catalog exercises once per import batch so resolving hundreds of
/// CSV/JSON rows stays fast without repeated regex normalization.
class _HevyExerciseLookupIndex {
  _HevyExerciseLookupIndex(List<Exercise> exercises) {
    for (final ex in exercises) {
      final en = _normalizeToken(ex.name);
      final es = _normalizeToken(ex.nameForLanguage('es'));
      if (en.isNotEmpty) _exactByNorm.putIfAbsent(en, () => ex.id);
      if (es.isNotEmpty) _exactByNorm.putIfAbsent(es, () => ex.id);
      _entries.add(
        _IndexedCatalogExercise(
          id: ex.id,
          enNorm: en,
          esNorm: es,
          enTokens: _meaningfulTokens(en),
          esTokens: _meaningfulTokens(es),
        ),
      );
    }
  }

  static const _stopWords = {
    'con',
    'de',
    'del',
    'la',
    'el',
    'en',
    'with',
    'the',
    'on',
    'in',
    'a',
  };

  static Set<String> _meaningfulTokens(String norm) {
    if (norm.isEmpty) return const {};
    return norm
        .split(' ')
        .where((t) => t.isNotEmpty && !_stopWords.contains(t))
        .toSet();
  }

  final Map<String, String> _exactByNorm = {};
  final List<_IndexedCatalogExercise> _entries = [];
  final Map<String, String> _memo = {};

  String resolve(String exerciseName) {
    final cached = _memo[exerciseName];
    if (cached != null) return cached;

    final norm = _normalizeToken(exerciseName);
    final exact = _exactByNorm[norm];
    if (exact != null) {
      return _memo[exerciseName] = exact;
    }

    for (final entry in _entries) {
      if ((entry.enNorm.isNotEmpty &&
              (entry.enNorm.contains(norm) || norm.contains(entry.enNorm))) ||
          (entry.esNorm.isNotEmpty &&
              (entry.esNorm.contains(norm) || norm.contains(entry.esNorm)))) {
        return _memo[exerciseName] = entry.id;
      }
    }

    final inputTokens = _meaningfulTokens(norm);
    if (inputTokens.length >= 2) {
      for (final entry in _entries) {
        for (final candTokens in [entry.enTokens, entry.esTokens]) {
          if (candTokens.isNotEmpty &&
              (inputTokens.every(candTokens.contains) ||
                  candTokens.every(inputTokens.contains))) {
            return _memo[exerciseName] = entry.id;
          }
        }
      }
    }

    return _memo[exerciseName] =
        'hevy_${norm.isEmpty ? 'exercise' : norm.replaceAll(' ', '_')}';
  }
}

String _normalizeHeader(String raw) {
  var lower = raw.trim().toLowerCase();
  const accents = {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ü': 'u',
    'ñ': 'n',
  };
  accents.forEach((k, v) => lower = lower.replaceAll(k, v));
  return lower
      .replaceAll('(', '_')
      .replaceAll(')', '_')
      .replaceAll('.', '_')
      .replaceAll('-', '_')
      .replaceAll(' ', '_')
      .replaceAll(RegExp(r'_+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
}

double? _parseCsvDouble(String raw) {
  var cleaned = raw
      .trim()
      .replaceAll(RegExp(r'\s*(kgs?|lbs?|reps?)\b', caseSensitive: false), '')
      .replaceAll(RegExp(r'[^0-9,.\-]'), '');
  if (cleaned.isEmpty) return null;
  final lastComma = cleaned.lastIndexOf(',');
  final lastDot = cleaned.lastIndexOf('.');
  if (lastComma >= 0 && lastDot >= 0) {
    if (lastComma > lastDot) {
      cleaned = cleaned.replaceAll('.', '').replaceAll(',', '.');
    } else {
      cleaned = cleaned.replaceAll(',', '');
    }
  } else if (lastComma >= 0) {
    cleaned = cleaned.replaceAll(',', '.');
  }
  return double.tryParse(cleaned);
}

bool _parseImportedCompleted(dynamic raw, {bool fallback = true}) {
  if (raw is bool) return raw;
  if (raw is num) return raw != 0;
  switch (raw?.toString().trim().toLowerCase()) {
    case 'true':
    case '1':
    case 'yes':
    case 'si':
    case 'sí':
    case 'completed':
    case 'complete':
    case 'completada':
      return true;
    case 'false':
    case '0':
    case 'no':
    case 'incomplete':
    case 'incompleta':
      return false;
    default:
      return fallback;
  }
}

int? _parseCsvInt(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final direct = int.tryParse(trimmed);
  if (direct != null) return direct;
  final asDouble = _parseCsvDouble(trimmed);
  return asDouble?.round();
}

String _normalizeToken(String raw) {
  var lower = raw.toLowerCase().trim();
  const accents = {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ñ': 'n',
  };
  accents.forEach((k, v) => lower = lower.replaceAll(k, v));
  return lower.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

class _HevySessionAccumulator {
  _HevySessionAccumulator({
    required this.title,
    required this.startedAt,
    required this.completedAt,
    required this.comment,
  });

  final String title;
  final DateTime startedAt;
  final DateTime completedAt;
  final String comment;
  final List<_ParsedSetSeed> rawEntries = [];
}

class _ParsedSetSeed {
  _ParsedSetSeed({
    required this.exerciseId,
    required this.exerciseName,
    required this.rawSetNumber,
    required this.isWarmup,
    required this.weightKg,
    required this.reps,
    required this.completedAt,
    required this.completed,
    this.durationSeconds = 0,
    this.distanceKm = 0.0,
  });

  final String exerciseId;
  final String exerciseName;
  final int rawSetNumber;
  final bool isWarmup;
  final double weightKg;
  final int reps;
  final DateTime completedAt;
  final bool completed;
  final int durationSeconds;
  final double distanceKm;
}

/// Type of JSON payload recognized by [parseJsonImportPreview].
enum JsonImportKind {
  fullBackup,
  workoutSessions,
}

/// Preview metadata parsed from a `.json` backup or workout-history export.
class JsonImportPreview {
  const JsonImportPreview({
    required this.kind,
    required this.routinesCount,
    required this.sessionsCount,
    required this.duplicateSessionsCount,
    required this.bodyMetricsCount,
    required this.foodLogsCount,
    required this.customMealsCount,
    required this.newSessions,
    required this.normalizedBackupJson,
  });

  final JsonImportKind kind;
  final int routinesCount;
  final int sessionsCount;
  final int duplicateSessionsCount;
  final int bodyMetricsCount;
  final int foodLogsCount;
  final int customMealsCount;
  final List<WorkoutSession> newSessions;
  final String normalizedBackupJson;

  int get totalSetsToImport =>
      newSessions.fold<int>(0, (sum, session) => sum + session.sets.length);

  bool get hasSessionsToImport =>
      kind == JsonImportKind.fullBackup || newSessions.isNotEmpty;
}

/// Returns true when [raw] looks like a JSON object or array after trimming BOM
/// and whitespace.
bool looksLikeJsonPayload(String raw) {
  final trimmed = normalizeCsvText(raw).trimLeft();
  return trimmed.startsWith('{') || trimmed.startsWith('[');
}

/// Returns true when non-empty CSV text produced neither new sessions nor
/// recognized duplicate sessions (for example missing headers or unparseable rows).
bool isInvalidCsvImport(String rawCsv, HevyImportPreview preview) {
  if (rawCsv.trim().isEmpty) {
    return false;
  }
  return preview.newSessions.isEmpty && preview.duplicateSessionsCount == 0;
}

/// Offloads [parseJsonImportPreview] to a background isolate for large JSON
/// payloads (>12 KB) so heavy files do not freeze the UI thread.
Future<JsonImportPreview> parseJsonImportPreviewAsync({
  required String rawJson,
  required List<Exercise> exercises,
  required List<WorkoutSession> existingSessions,
}) async {
  if (rawJson.length > 12000) {
    return Isolate.run(() {
      const uuid = Uuid();
      return parseJsonImportPreview(
        rawJson: rawJson,
        exercises: exercises,
        existingSessions: existingSessions,
        generateId: uuid.v4,
      );
    });
  }
  const uuid = Uuid();
  return parseJsonImportPreview(
    rawJson: rawJson,
    exercises: exercises,
    existingSessions: existingSessions,
    generateId: uuid.v4,
  );
}

/// Parses and validates a `.json` file as either a full TrazoFit backup
/// (`AppState.fromJson`) or a standalone workout-history JSON list, throwing
/// [FormatException] when the syntax or structure is invalid.
JsonImportPreview parseJsonImportPreview({
  required String rawJson,
  required List<Exercise> exercises,
  required List<WorkoutSession> existingSessions,
  required String Function() generateId,
}) {
  final cleaned = normalizeCsvText(rawJson).trim();
  if (cleaned.isEmpty) {
    throw const FormatException('Empty JSON input');
  }

  final dynamic decoded = jsonDecode(cleaned);

  if (decoded is Map) {
    final map = Map<String, dynamic>.from(decoded);
    const backupKeys = <String>{
      'schemaVersion',
      'app',
      'profile',
      'nutritionGoal',
      'routines',
      'completedSessions',
      'bodyMetrics',
      'foodLogs',
      'waterLogs',
      'habits',
      'habitLogs',
      'customMeals',
      'recentFoods',
      'favoriteFoods',
      'customFoods',
    };
    final hasWorkoutListKey = map.containsKey('workouts') ||
        map.containsKey('sessions') ||
        map.containsKey('workout_sessions') ||
        map.containsKey('rows') ||
        map.containsKey('data');
    final hasBackupKey = map.keys.any(backupKeys.contains);

    if (hasWorkoutListKey && !hasBackupKey) {
      final rawList = map['workouts'] ??
          map['sessions'] ??
          map['workout_sessions'] ??
          map['rows'] ??
          map['data'];
      if (rawList is! List) {
        throw const FormatException('Expected a workout list');
      }
      return _buildWorkoutListJsonPreview(
        rawList: rawList,
        exercises: exercises,
        existingSessions: existingSessions,
        generateId: generateId,
      );
    }

    if (!hasBackupKey) {
      final looksLikeSingleWorkout = map.containsKey('exercises') ||
          map.containsKey('sets') ||
          map.containsKey('start_time') ||
          map.containsKey('startedAt');
      if (looksLikeSingleWorkout) {
        return _buildWorkoutListJsonPreview(
          rawList: [map],
          exercises: exercises,
          existingSessions: existingSessions,
          generateId: generateId,
        );
      }
      throw const FormatException('Unrecognized JSON backup structure');
    }

    if (map.containsKey('app') &&
        map['app'] != null &&
        map['app'].toString().toUpperCase() != 'TRAZOFIT') {
      throw const FormatException('Unsupported backup application');
    }

    try {
      final restored = AppState.fromJson(map);
      return JsonImportPreview(
        kind: JsonImportKind.fullBackup,
        routinesCount: restored.routines.length,
        sessionsCount: restored.completedSessions.length,
        duplicateSessionsCount: 0,
        bodyMetricsCount: restored.bodyMetrics.length,
        foodLogsCount: restored.foodLogs.length,
        customMealsCount: restored.customMeals.length,
        newSessions: const [],
        normalizedBackupJson: jsonEncode(map),
      );
    } catch (error) {
      throw FormatException('Invalid TrazoFit JSON backup: $error');
    }
  }

  if (decoded is List) {
    return _buildWorkoutListJsonPreview(
      rawList: decoded,
      exercises: exercises,
      existingSessions: existingSessions,
      generateId: generateId,
    );
  }

  throw const FormatException('Unsupported JSON root type');
}

JsonImportPreview _buildWorkoutListJsonPreview({
  required List<dynamic> rawList,
  required List<Exercise> exercises,
  required List<WorkoutSession> existingSessions,
  required String Function() generateId,
}) {
  if (rawList.isEmpty) {
    throw const FormatException('Workout JSON list is empty');
  }

  final maps = <Map<String, dynamic>>[];
  for (final item in rawList) {
    if (item is! Map) {
      throw const FormatException('Each workout entry must be a JSON object');
    }
    maps.add(Map<String, dynamic>.from(item));
  }

  if (_looksLikeFlatHevyRowList(maps)) {
    return _parseFlatHevyRowJsonList(
      rows: maps,
      exercises: exercises,
      existingSessions: existingSessions,
      generateId: generateId,
    );
  }

  final exerciseIndex = _HevyExerciseLookupIndex(exercises);
  final parsedSessions = maps
      .map(
        (map) => _parseSingleWorkoutSessionJson(
          map: map,
          exerciseIndex: exerciseIndex,
          generateId: generateId,
        ),
      )
      .toList();

  var duplicates = 0;
  final newSessions = <WorkoutSession>[];
  for (final session in parsedSessions) {
    final alreadyExists = existingSessions.any(
          (existing) => isDuplicateWorkoutSession(session, existing),
        ) ||
        newSessions.any(
          (pending) => isDuplicateWorkoutSession(session, pending),
        );
    if (alreadyExists) {
      duplicates++;
    } else {
      newSessions.add(session);
    }
  }

  newSessions.sort(
    (a, b) => (b.completedAt ?? b.startedAt)
        .compareTo(a.completedAt ?? a.startedAt),
  );

  return JsonImportPreview(
    kind: JsonImportKind.workoutSessions,
    routinesCount: 0,
    sessionsCount: newSessions.length,
    duplicateSessionsCount: duplicates,
    bodyMetricsCount: 0,
    foodLogsCount: 0,
    customMealsCount: 0,
    newSessions: newSessions,
    normalizedBackupJson: '',
  );
}

bool _looksLikeFlatHevyRowList(List<Map<String, dynamic>> maps) {
  return maps.any((map) {
    final hasNested = map['sets'] is List || map['exercises'] is List;
    if (hasNested) return false;
    return map.containsKey('exercise_title') ||
        map.containsKey('exerciseTitle') ||
        map.containsKey('exercise_name') ||
        map.containsKey('exerciseName') ||
        map.containsKey('exercise') ||
        map.containsKey('ejercicio') ||
        map.containsKey('nombre_del_ejercicio');
  });
}

JsonImportPreview _parseFlatHevyRowJsonList({
  required List<Map<String, dynamic>> rows,
  required List<Exercise> exercises,
  required List<WorkoutSession> existingSessions,
  required String Function() generateId,
}) {
  final exerciseIndex = _HevyExerciseLookupIndex(exercises);
  final groups = <String, _HevySessionAccumulator>{};

  for (final row in rows) {
    final exerciseName = (row['exercise_title'] ??
            row['exerciseTitle'] ??
            row['exercise_name'] ??
            row['exerciseName'] ??
            row['exercise'] ??
            row['ejercicio'] ??
            row['nombre_del_ejercicio'] ??
            '')
        .toString()
        .trim();
    if (exerciseName.isEmpty) {
      continue;
    }

    final rawTitle = (row['title'] ??
            row['titulo'] ??
            row['routineName'] ??
            row['routine_name'] ??
            row['workout_title'] ??
            row['workout_name'] ??
            row['name'] ??
            '')
        .toString()
        .trim();
    final title = rawTitle.isEmpty ? 'Hevy Workout' : rawTitle;

    final rawStart = (row['start_time'] ??
            row['startedAt'] ??
            row['started_at'] ??
            row['date'] ??
            row['fecha_de_inicio'] ??
            row['fecha_inicio'] ??
            '')
        .toString();
    final parsedStart = parseHevyDateTime(rawStart) ??
        DateTime.tryParse(rawStart)?.toLocal() ??
        DateTime.now();

    final rawEnd = (row['end_time'] ??
            row['completedAt'] ??
            row['completed_at'] ??
            row['fecha_de_fin'] ??
            row['fecha_de_finalizacion'] ??
            row['hora_de_fin'] ??
            row['hora_de_finalizacion'] ??
            '')
        .toString();
    final parsedEnd = parseHevyDateTime(rawEnd) ??
        DateTime.tryParse(rawEnd)?.toLocal() ??
        parsedStart.add(const Duration(minutes: 45));

    final notes = (row['workout_notes'] ??
            row['description'] ??
            row['notes'] ??
            row['comment'] ??
            row['exercise_notes'] ??
            '')
        .toString()
        .trim();

    final weightKg = _extractJsonWeightKg(row);
    final reps = _extractJsonReps(row);
    final durationSeconds = _extractJsonDurationSeconds(row);
    final distanceKm = _extractJsonDistanceKm(row);
    final isWarmup = row['isWarmup'] == true ||
        row['is_warmup'] == true ||
        _isWarmupLabel(
          (row['set_type'] ?? row['setType'] ?? row['type'] ?? '').toString(),
        );
    final completed = _parseImportedCompleted(
      row['completed'] ?? row['is_completed'],
    );
    final rawSetIndex = _parseCsvInt(
      (row['set_index'] ??
              row['setIndex'] ??
              row['set_number'] ??
              row['setNumber'] ??
              '')
          .toString(),
    );

    final exerciseId = exerciseIndex.resolve(exerciseName);
    final groupKey = _hevySessionGroupKey(parsedStart, title);
    final acc = groups.putIfAbsent(
      groupKey,
      () => _HevySessionAccumulator(
        title: title,
        startedAt: parsedStart,
        completedAt: parsedEnd.isBefore(parsedStart)
            ? parsedStart.add(const Duration(minutes: 45))
            : parsedEnd,
        comment: notes,
      ),
    );

    acc.rawEntries.add(
      _ParsedSetSeed(
        exerciseId: exerciseId,
        exerciseName: exerciseName,
        rawSetNumber: rawSetIndex ?? (acc.rawEntries.length + 1),
        isWarmup: isWarmup,
        weightKg: max<double>(0, weightKg),
        reps: max(0, reps),
        completedAt: acc.completedAt,
        completed: completed,
        durationSeconds: max(0, durationSeconds),
        distanceKm: max<double>(0, distanceKm),
      ),
    );
  }

  final groupedResult = _buildSessionsFromGroups(
    groups: groups,
    existingSessions: existingSessions,
    generateId: generateId,
  );

  return JsonImportPreview(
    kind: JsonImportKind.workoutSessions,
    routinesCount: 0,
    sessionsCount: groupedResult.newSessions.length,
    duplicateSessionsCount: groupedResult.duplicateCount,
    bodyMetricsCount: 0,
    foodLogsCount: 0,
    customMealsCount: 0,
    newSessions: groupedResult.newSessions,
    normalizedBackupJson: '',
  );
}

WorkoutSession _parseSingleWorkoutSessionJson({
  required Map<String, dynamic> map,
  required _HevyExerciseLookupIndex exerciseIndex,
  required String Function() generateId,
}) {
  final hasRecognizedWorkoutField = map.containsKey('routineName') ||
      map.containsKey('title') ||
      map.containsKey('name') ||
      map.containsKey('sets') ||
      map.containsKey('exercises') ||
      map.containsKey('startedAt') ||
      map.containsKey('start_time') ||
      map.containsKey('date');
  if (!hasRecognizedWorkoutField) {
    throw const FormatException('Missing workout fields in JSON object');
  }

  if (map.containsKey('routineName') && map['sets'] is List) {
    try {
      final parsed = WorkoutSession.fromJson(map);
      if (parsed.id.trim().isEmpty) {
        return parsed.copyWith(id: generateId());
      }
      return parsed;
    } catch (error) {
      throw FormatException('Invalid workout session JSON: $error');
    }
  }

  final title = (map['routineName'] ?? map['title'] ?? map['name'] ?? 'Workout')
      .toString()
      .trim();
  final rawStart = (map['startedAt'] ?? map['start_time'] ?? map['date'] ?? '')
      .toString();
  final startedAt =
      parseHevyDateTime(rawStart) ?? DateTime.tryParse(rawStart) ?? DateTime.now();
  final rawEnd = (map['completedAt'] ?? map['end_time'] ?? '').toString();
  final completedAt = parseHevyDateTime(rawEnd) ??
      DateTime.tryParse(rawEnd) ??
      startedAt.add(const Duration(minutes: 45));

  final rawExercises = map['exercises'];
  if (rawExercises != null && rawExercises is! List) {
    throw const FormatException('Workout exercises must be a JSON list');
  }

  final rawSets = map['sets'];
  if (rawSets != null && rawSets is! List) {
    throw const FormatException('Workout sets must be a JSON list');
  }

  final sets = <WorkoutSetEntry>[];
  final warmupsByExercise = <String, int>{};
  final workingByExercise = <String, int>{};

  void addJsonSet(
    dynamic item, {
    String? fallbackExerciseName,
  }) {
    if (item is! Map) {
      throw const FormatException('Each set entry must be a JSON object');
    }
    final setMap = Map<String, dynamic>.from(item);
    if (setMap.containsKey('exerciseId') && setMap.containsKey('exerciseName')) {
      sets.add(WorkoutSetEntry.fromJson(setMap));
      return;
    }
    final exerciseName = (setMap['exerciseName'] ??
            setMap['exercise_title'] ??
            setMap['exercise'] ??
            setMap['title'] ??
            fallbackExerciseName ??
            '')
        .toString()
        .trim();
    if (exerciseName.isEmpty) {
      throw const FormatException('Set entry missing exercise name');
    }
    final exerciseId = exerciseIndex.resolve(exerciseName);
    final weightKg = _extractJsonWeightKg(setMap);
    final reps = _extractJsonReps(setMap);
    final rawSetType =
        (setMap['type'] ?? setMap['set_type'] ?? setMap['setType'] ?? '')
            .toString()
            .trim()
            .toLowerCase();
    final isWarmup = setMap['isWarmup'] == true ||
        setMap['is_warmup'] == true ||
        rawSetType == 'true' ||
        rawSetType == '1' ||
        rawSetType.contains('warmup') ||
        rawSetType.contains('warm_up') ||
        rawSetType.contains('calentamiento') ||
        rawSetType == 'w' ||
        rawSetType == 'c';

    final explicitSetNumber =
        (setMap['setNumber'] as num?)?.toInt() ??
        _parseCsvInt((setMap['set_number'] ?? '').toString());
    final int setNum;
    if (explicitSetNumber != null && explicitSetNumber > 0) {
      setNum = explicitSetNumber;
    } else if (isWarmup) {
      setNum = (warmupsByExercise[exerciseId] ?? 0) + 1;
      warmupsByExercise[exerciseId] = setNum;
    } else {
      setNum = (workingByExercise[exerciseId] ?? 0) + 1;
      workingByExercise[exerciseId] = setNum;
    }

    final rawSetId = setMap['id']?.toString().trim() ?? '';
    final restSeconds =
        (setMap['restSeconds'] as num?)?.toInt() ??
        (setMap['rest_seconds'] as num?)?.toInt() ??
        0;
    final durationSeconds = _extractJsonDurationSeconds(setMap);
    final distanceKm = _extractJsonDistanceKm(setMap);

    sets.add(
      WorkoutSetEntry(
        id: rawSetId.isNotEmpty ? rawSetId : generateId(),
        exerciseId: exerciseId,
        exerciseName: exerciseName,
        setNumber: setNum,
        isWarmup: isWarmup,
        weightKg: max<double>(0, weightKg),
        reps: max(0, reps),
        restSeconds: restSeconds,
        completed: _parseImportedCompleted(
          setMap['completed'] ?? setMap['is_completed'],
        ),
        completedAt: completedAt,
        durationSeconds: max(0, durationSeconds),
        distanceKm: max<double>(0, distanceKm),
      ),
    );
  }

  if (rawExercises is List) {
    for (final exerciseItem in rawExercises) {
      if (exerciseItem is! Map) {
        throw const FormatException('Each exercise entry must be a JSON object');
      }
      final exerciseMap = Map<String, dynamic>.from(exerciseItem);
      final exerciseName = (exerciseMap['exerciseName'] ??
              exerciseMap['exercise_title'] ??
              exerciseMap['title'] ??
              exerciseMap['name'] ??
              exerciseMap['exercise'] ??
              '')
          .toString()
          .trim();
      final nestedSets = exerciseMap['sets'];
      if (nestedSets == null) continue;
      if (nestedSets is! List) {
        throw const FormatException('Exercise sets must be a JSON list');
      }
      for (final nestedSet in nestedSets) {
        addJsonSet(nestedSet, fallbackExerciseName: exerciseName);
      }
    }
  }

  if (rawSets is List) {
    for (final item in rawSets) {
      addJsonSet(item);
    }
  }

  final isHevyStyleJson =
      map.containsKey('exercises') || map.containsKey('start_time');
  final rawSessionId = map['id']?.toString().trim() ?? '';
  final resolvedSessionId = rawSessionId.isNotEmpty
      ? rawSessionId
      : (isHevyStyleJson ? 'hevy_${generateId()}' : generateId());

  return WorkoutSession(
    id: resolvedSessionId,
    routineId: map['routineId']?.toString() ??
        (isHevyStyleJson ? 'hevy_import' : 'json_import'),
    routineName: title.isEmpty ? 'Workout' : title,
    startedAt: startedAt,
    completedAt: completedAt.isBefore(startedAt)
        ? startedAt.add(const Duration(minutes: 45))
        : completedAt,
    sets: sets,
    notes: map['notes']?.toString() ?? map['description']?.toString() ?? '',
    comment: map['comment']?.toString() ??
        map['notes']?.toString() ??
        map['description']?.toString() ??
        '',
  );
}

double _extractJsonWeightKg(Map<String, dynamic> setMap) {
  final rawKg =
      setMap['weightKg'] ??
      setMap['weight_kg'] ??
      setMap['weight'] ??
      setMap['peso_kg'] ??
      setMap['peso'];
  if (rawKg != null) {
    if (rawKg is num) {
      if (rawKg > 0) return rawKg.toDouble();
    } else {
      final rawText = rawKg.toString().trim();
      final parsed = _parseCsvDouble(rawText);
      if (parsed != null && parsed > 0) {
        final hasLbsSuffix = RegExp(
          r'(?:^|\d|\s)lbs?\b',
          caseSensitive: false,
        ).hasMatch(rawText);
        return hasLbsSuffix ? parsed * 0.45359237 : parsed;
      }
    }
  }

  final rawLbs =
      setMap['weightLbs'] ??
      setMap['weight_lbs'] ??
      setMap['lbs'] ??
      setMap['peso_lbs'];
  if (rawLbs != null) {
    final parsedLbs = rawLbs is num
        ? rawLbs.toDouble()
        : _parseCsvDouble(rawLbs.toString());
    if (parsedLbs != null && parsedLbs > 0) {
      return parsedLbs * 0.45359237;
    }
  }

  return 0.0;
}

int _extractJsonReps(Map<String, dynamic> setMap) {
  final rawReps =
      setMap['reps'] ??
      setMap['rep'] ??
      setMap['repeticiones'] ??
      setMap['repetitions'] ??
      0;
  if (rawReps is num) {
    return rawReps.round();
  }
  return _parseCsvInt(rawReps.toString()) ?? 0;
}

int _extractJsonDurationSeconds(Map<String, dynamic> setMap) {
  final raw =
      setMap['durationSeconds'] ??
      setMap['duration_seconds'] ??
      setMap['duracion_segundos'] ??
      setMap['duration'] ??
      0;
  if (raw is num) {
    return raw.round();
  }
  return _parseCsvInt(raw.toString()) ?? 0;
}

double _extractJsonDistanceKm(Map<String, dynamic> setMap) {
  final raw =
      setMap['distanceKm'] ??
      setMap['distance_km'] ??
      setMap['distancia_km'] ??
      setMap['distance'] ??
      0;
  if (raw is num) {
    return raw.toDouble();
  }
  return _parseCsvDouble(raw.toString()) ?? 0.0;
}
