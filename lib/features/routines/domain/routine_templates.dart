import '../../../core/models/app_models.dart';

/// Exercise prescription slot inside a predefined starter routine template.
class RoutineTemplateSlot {
  const RoutineTemplateSlot({
    required this.preferredNames,
    required this.fallbackGroup,
    required this.warmupSets,
    required this.workingSets,
    required this.targetRepsMin,
    required this.targetRepsMax,
    required this.restSeconds,
    required this.notesEs,
    required this.notesEn,
  });

  final List<String> preferredNames;
  final MuscleGroup fallbackGroup;
  final int warmupSets;
  final int workingSets;
  final int targetRepsMin;
  final int targetRepsMax;
  final int restSeconds;
  final String notesEs;
  final String notesEn;
}

/// Predefined starter routine template (inspired by strength / PPL splits) that
/// materializes into a normal editable user [Routine].
class RoutineTemplatePreset {
  const RoutineTemplatePreset({
    required this.id,
    required this.nameEs,
    required this.nameEn,
    required this.tagEs,
    required this.tagEn,
    required this.notesEs,
    required this.notesEn,
    required this.slots,
  });

  final String id;
  final String nameEs;
  final String nameEn;
  final String tagEs;
  final String tagEn;
  final String notesEs;
  final String notesEn;
  final List<RoutineTemplateSlot> slots;

  String name({required bool isEnglish}) => isEnglish ? nameEn : nameEs;
  String tag({required bool isEnglish}) => isEnglish ? tagEn : tagEs;
  String notes({required bool isEnglish}) => isEnglish ? notesEn : notesEs;
}

const List<RoutineTemplatePreset> starterRoutineTemplates = [
  RoutineTemplatePreset(
    id: 'tpl_legs_strength',
    nameEs: 'Pierna — Fuerza',
    nameEn: 'Legs — Strength',
    tagEs: 'Fuerza · Pierna',
    tagEn: 'Strength · Legs',
    notesEs:
        'Básicos pesados de tren inferior seguidos de accesorio controlado.',
    notesEn: 'Heavy lower-body compounds followed by controlled accessory work.',
    slots: [
      RoutineTemplateSlot(
        preferredNames: ['barbell full squat', 'barbell squat', 'sentadilla'],
        fallbackGroup: MuscleGroup.legs,
        warmupSets: 2,
        workingSets: 4,
        targetRepsMin: 5,
        targetRepsMax: 6,
        restSeconds: 180,
        notesEs: 'Prioriza profundidad y control en la bajada.',
        notesEn: 'Prioritize depth and controlled eccentric.',
      ),
      RoutineTemplateSlot(
        preferredNames: [
          'barbell romanian deadlift',
          'romanian deadlift',
          'peso muerto rumano',
        ],
        fallbackGroup: MuscleGroup.legs,
        warmupSets: 1,
        workingSets: 3,
        targetRepsMin: 6,
        targetRepsMax: 8,
        restSeconds: 150,
        notesEs: 'Bisagra de cadera limpia manteniendo espalda neutra.',
        notesEn: 'Clean hip hinge with a neutral spine.',
      ),
      RoutineTemplateSlot(
        preferredNames: [
          'sled 45° leg press',
          'lever alternate leg press',
          'lever leg extension',
          'prensa',
        ],
        fallbackGroup: MuscleGroup.legs,
        warmupSets: 0,
        workingSets: 3,
        targetRepsMin: 10,
        targetRepsMax: 12,
        restSeconds: 90,
        notesEs: 'Rango completo sin bloquear rodillas arriba.',
        notesEn: 'Full range without locking knees at the top.',
      ),
      RoutineTemplateSlot(
        preferredNames: [
          'standing calf raise',
          'calf raise',
          'gemelo',
        ],
        fallbackGroup: MuscleGroup.calves,
        warmupSets: 0,
        workingSets: 4,
        targetRepsMin: 12,
        targetRepsMax: 15,
        restSeconds: 60,
        notesEs: 'Pausa 1 segundo abajo y arriba.',
        notesEn: 'Pause 1 second at bottom and peak contraction.',
      ),
    ],
  ),
  RoutineTemplatePreset(
    id: 'tpl_upper_strength',
    nameEs: 'Torso — Fuerza',
    nameEn: 'Upper — Strength',
    tagEs: 'Fuerza · Torso',
    tagEn: 'Strength · Upper',
    notesEs: 'Empuje y tirón pesado de tren superior con descansos completos.',
    notesEn: 'Heavy upper-body push and pull compounds with full rests.',
    slots: [
      RoutineTemplateSlot(
        preferredNames: [
          'barbell bench press',
          'press de banca con barra',
          'bench press',
        ],
        fallbackGroup: MuscleGroup.chest,
        warmupSets: 2,
        workingSets: 4,
        targetRepsMin: 5,
        targetRepsMax: 6,
        restSeconds: 180,
        notesEs: 'Escápulas retraídas y pies firmes.',
        notesEn: 'Retracted scapulae and solid leg drive.',
      ),
      RoutineTemplateSlot(
        preferredNames: [
          'barbell bent over row',
          'bent over row',
          'remo con barra',
        ],
        fallbackGroup: MuscleGroup.back,
        warmupSets: 1,
        workingSets: 4,
        targetRepsMin: 6,
        targetRepsMax: 8,
        restSeconds: 150,
        notesEs: 'Tira hacia la cadera sin balancear el torso.',
        notesEn: 'Row toward your hips without torso momentum.',
      ),
      RoutineTemplateSlot(
        preferredNames: [
          'barbell seated overhead press',
          'dumbbell seated shoulder press',
          'overhead press',
          'press militar',
        ],
        fallbackGroup: MuscleGroup.shoulders,
        warmupSets: 1,
        workingSets: 3,
        targetRepsMin: 8,
        targetRepsMax: 10,
        restSeconds: 120,
        notesEs: 'Abdomen apretado y recorrido vertical.',
        notesEn: 'Brace core and press straight overhead.',
      ),
      RoutineTemplateSlot(
        preferredNames: [
          'alternate lateral pulldown',
          'pulldown',
          'assisted pull-up',
          'pull-up',
          'dominadas',
        ],
        fallbackGroup: MuscleGroup.back,
        warmupSets: 0,
        workingSets: 3,
        targetRepsMin: 8,
        targetRepsMax: 12,
        restSeconds: 90,
        notesEs: 'Controla el estiramiento arriba en cada repetición.',
        notesEn: 'Control the full stretch at the top of each rep.',
      ),
    ],
  ),
  RoutineTemplatePreset(
    id: 'tpl_push',
    nameEs: 'Empuje',
    nameEn: 'Push',
    tagEs: 'PPL · Pecho/Hombro/Tríceps',
    tagEn: 'PPL · Chest/Shoulders/Triceps',
    notesEs: 'Sesión enfocada en pecho, deltoides anterior/lateral y tríceps.',
    notesEn: 'Focused session for chest, front/side delts and triceps.',
    slots: [
      RoutineTemplateSlot(
        preferredNames: [
          'barbell bench press',
          'press de banca con barra',
          'bench press',
        ],
        fallbackGroup: MuscleGroup.chest,
        warmupSets: 2,
        workingSets: 4,
        targetRepsMin: 6,
        targetRepsMax: 8,
        restSeconds: 150,
        notesEs: 'Serie principal pesada de empuje.',
        notesEn: 'Primary heavy horizontal press.',
      ),
      RoutineTemplateSlot(
        preferredNames: [
          'barbell incline bench press',
          'incline bench press',
          'press inclinado',
        ],
        fallbackGroup: MuscleGroup.chest,
        warmupSets: 1,
        workingSets: 3,
        targetRepsMin: 8,
        targetRepsMax: 10,
        restSeconds: 120,
        notesEs: 'Controla la bajada hacia la parte alta del pecho.',
        notesEn: 'Lower under control toward upper chest.',
      ),
      RoutineTemplateSlot(
        preferredNames: [
          'cable lateral raise',
          'lateral raise',
          'elevaciones laterales',
        ],
        fallbackGroup: MuscleGroup.shoulders,
        warmupSets: 0,
        workingSets: 3,
        targetRepsMin: 12,
        targetRepsMax: 15,
        restSeconds: 60,
        notesEs: 'Codos ligeramente flexionados, sin encoger trapecios.',
        notesEn: 'Soft elbows without shrugging the traps.',
      ),
      RoutineTemplateSlot(
        preferredNames: [
          'triceps extension',
          'triceps',
          'extensión de tríceps',
        ],
        fallbackGroup: MuscleGroup.triceps,
        warmupSets: 0,
        workingSets: 3,
        targetRepsMin: 10,
        targetRepsMax: 15,
        restSeconds: 60,
        notesEs: 'Codos fijos junto al costado.',
        notesEn: 'Keep elbows tucked and fixed.',
      ),
    ],
  ),
  RoutineTemplatePreset(
    id: 'tpl_pull',
    nameEs: 'Tirón',
    nameEn: 'Pull',
    tagEs: 'PPL · Espalda/Bíceps',
    tagEn: 'PPL · Back/Biceps',
    notesEs: 'Densidad y amplitud de espalda junto con trabajo directo de bíceps.',
    notesEn: 'Back width and thickness paired with direct biceps work.',
    slots: [
      RoutineTemplateSlot(
        preferredNames: [
          'barbell bent over row',
          'bent over row',
          'remo con barra',
        ],
        fallbackGroup: MuscleGroup.back,
        warmupSets: 2,
        workingSets: 4,
        targetRepsMin: 6,
        targetRepsMax: 8,
        restSeconds: 150,
        notesEs: 'Pausa breve arriba juntando escápulas.',
        notesEn: 'Brief pause at peak contraction squeezing shoulder blades.',
      ),
      RoutineTemplateSlot(
        preferredNames: [
          'alternate lateral pulldown',
          'pulldown',
          'assisted pull-up',
          'jalón',
        ],
        fallbackGroup: MuscleGroup.back,
        warmupSets: 1,
        workingSets: 3,
        targetRepsMin: 8,
        targetRepsMax: 12,
        restSeconds: 120,
        notesEs: 'Pecho alto y tracción con los codos.',
        notesEn: 'Chest proud, drive elbows down.',
      ),
      RoutineTemplateSlot(
        preferredNames: [
          'barbell alternate biceps curl',
          'biceps curl',
          'curl',
        ],
        fallbackGroup: MuscleGroup.biceps,
        warmupSets: 0,
        workingSets: 3,
        targetRepsMin: 10,
        targetRepsMax: 12,
        restSeconds: 60,
        notesEs: 'Evita balanceos lumbares.',
        notesEn: 'Avoid lower-back swing.',
      ),
    ],
  ),
];

/// Resolves an exercise ID from [exercises] matching [preferredNames] (exact,
/// then substring in EN/ES name) with deterministic fallback to [fallbackGroup].
String resolveExerciseIdForTemplate(
  List<Exercise> exercises,
  List<String> preferredNames, {
  required MuscleGroup fallbackGroup,
}) {
  if (exercises.isEmpty) return '';
  final normalizedTargets = preferredNames.map(_normalizeText).toList();

  for (final target in normalizedTargets) {
    final exact = exercises.where((exercise) {
      return _normalizeText(exercise.name) == target ||
          _normalizeText(exercise.nameForLanguage('es')) == target;
    }).firstOrNull;
    if (exact != null) return exact.id;
  }

  for (final target in normalizedTargets) {
    final contains = exercises.where((exercise) {
      return _normalizeText(exercise.name).contains(target) ||
          _normalizeText(exercise.nameForLanguage('es')).contains(target);
    }).firstOrNull;
    if (contains != null) return contains.id;
  }

  return exercises
          .where((exercise) => exercise.muscleGroup == fallbackGroup)
          .firstOrNull
          ?.id ??
      exercises.first.id;
}

/// Builds a normal, fully editable user [Routine] from a starter [template].
Routine buildRoutineFromTemplate({
  required RoutineTemplatePreset template,
  required List<Exercise> exercises,
  required String routineId,
  required String Function() generateEntryId,
  required bool isEnglish,
  DateTime? now,
}) {
  final resolvedItems = <RoutineExercise>[];
  for (var index = 0; index < template.slots.length; index++) {
    final slot = template.slots[index];
    final exerciseId = resolveExerciseIdForTemplate(
      exercises,
      slot.preferredNames,
      fallbackGroup: slot.fallbackGroup,
    );
    if (exerciseId.isEmpty) continue;
    resolvedItems.add(
      RoutineExercise(
        id: generateEntryId(),
        exerciseId: exerciseId,
        order: resolvedItems.length,
        warmupSets: slot.warmupSets,
        workingSets: slot.workingSets,
        targetReps: slot.targetRepsMax,
        targetRepsMin: slot.targetRepsMin,
        targetRepsMax: slot.targetRepsMax,
        restSeconds: slot.restSeconds,
        notes: isEnglish ? slot.notesEn : slot.notesEs,
      ),
    );
  }

  return Routine(
    id: routineId,
    name: template.name(isEnglish: isEnglish),
    notes: template.notes(isEnglish: isEnglish),
    isTemplate: false,
    exercises: resolvedItems,
    updatedAt: now ?? DateTime.now(),
  );
}

/// Parses a structured text block into an editable [Routine].
///
/// Supported format:
/// - Optional routine title on first line if it has no `|` and doesn't match
///   an exercise directly (or `Routine: Name`).
/// - Exercise lines: `Exercise name | 4x6-8 | 150s` or `Exercise name | 3x10`
///   or just `Exercise name`. Optional warmup prefix like `1W+4x8` or `1C+4x8`.
Routine? parseStructuredRoutineImport({
  required String rawText,
  required List<Exercise> exercises,
  required String routineId,
  required String Function() generateEntryId,
  required bool isEnglish,
  DateTime? now,
}) {
  if (exercises.isEmpty) return null;
  final lines = rawText
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  if (lines.isEmpty) return null;

  var routineName = isEnglish ? 'Imported routine' : 'Rutina importada';
  var startIndex = 0;

  final first = lines.first;
  if (first.toLowerCase().startsWith('rutina:') ||
      first.toLowerCase().startsWith('routine:')) {
    final candidate = first.substring(first.indexOf(':') + 1).trim();
    if (candidate.isNotEmpty) routineName = candidate;
    startIndex = 1;
  } else if (!first.contains('|') &&
      _matchExerciseByQuery(exercises, first) == null &&
      lines.length > 1) {
    routineName = first;
    startIndex = 1;
  }

  final items = <RoutineExercise>[];
  for (var i = startIndex; i < lines.length; i++) {
    final parts = lines[i].split('|').map((p) => p.trim()).toList();
    final query = parts.first;
    final matched = _matchExerciseByQuery(exercises, query);
    if (matched == null) continue;

    var warmupSets = 0;
    var workingSets = 3;
    var repsMin = 8;
    var repsMax = 10;
    var restSeconds = 90;

    for (final part in parts.skip(1)) {
      final restMatch =
          RegExp(r'^(\d+)\s*(s|sec|seg|m|min)$', caseSensitive: false)
              .firstMatch(part);
      if (restMatch != null) {
        final rawNum = int.parse(restMatch.group(1)!);
        final unit = restMatch.group(2)!.toLowerCase();
        restSeconds =
            (unit.startsWith('m') ? rawNum * 60 : rawNum).clamp(0, 600);
        continue;
      }

      final prescriptionMatch = RegExp(
        r'^(?:(\d+)\s*[wc]\s*\+\s*)?(\d+)\s*[x×]\s*(\d+)(?:\s*-\s*(\d+))?$',
        caseSensitive: false,
      ).firstMatch(part);
      if (prescriptionMatch != null) {
        warmupSets = int.tryParse(prescriptionMatch.group(1) ?? '0') ?? 0;
        workingSets =
            (int.tryParse(prescriptionMatch.group(2) ?? '3') ?? 3).clamp(1, 12);
        repsMin =
            (int.tryParse(prescriptionMatch.group(3) ?? '8') ?? 8).clamp(1, 50);
        repsMax =
            (int.tryParse(prescriptionMatch.group(4) ?? '$repsMin') ?? repsMin)
                .clamp(repsMin, 50);
      }
    }

    items.add(
      RoutineExercise(
        id: generateEntryId(),
        exerciseId: matched.id,
        order: items.length,
        warmupSets: warmupSets,
        workingSets: workingSets,
        targetReps: repsMax,
        targetRepsMin: repsMin,
        targetRepsMax: repsMax,
        restSeconds: restSeconds,
        notes: '',
      ),
    );
  }

  if (items.isEmpty) return null;

  return Routine(
    id: routineId,
    name: routineName,
    notes: '',
    isTemplate: false,
    exercises: items,
    updatedAt: now ?? DateTime.now(),
  );
}

Exercise? _matchExerciseByQuery(List<Exercise> exercises, String query) {
  final normalized = _normalizeText(query);
  if (normalized.isEmpty) return null;

  for (final exercise in exercises) {
    if (_normalizeText(exercise.name) == normalized ||
        _normalizeText(exercise.nameForLanguage('es')) == normalized) {
      return exercise;
    }
  }
  for (final exercise in exercises) {
    if (_normalizeText(exercise.name).contains(normalized) ||
        _normalizeText(exercise.nameForLanguage('es')).contains(normalized)) {
      return exercise;
    }
  }
  return null;
}

String _normalizeText(String value) {
  var lower = value.toLowerCase().trim();
  const accents = {
    'á': 'a',
    'à': 'a',
    'ä': 'a',
    'â': 'a',
    'é': 'e',
    'è': 'e',
    'ë': 'e',
    'ê': 'e',
    'í': 'i',
    'ì': 'i',
    'ï': 'i',
    'î': 'i',
    'ó': 'o',
    'ò': 'o',
    'ö': 'o',
    'ô': 'o',
    'ú': 'u',
    'ù': 'u',
    'ü': 'u',
    'û': 'u',
    'ñ': 'n',
  };
  accents.forEach((k, v) => lower = lower.replaceAll(k, v));
  return lower.replaceAll(RegExp(r'\s+'), ' ');
}
