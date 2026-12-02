import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/app_models.dart';

/// Supported user data export formats.
enum DataExportFormat {
  fullBackupJson,
  workoutsCsv,
  bodyWeightsCsv,
}

/// Generated in-memory export payload ready to write to disk or copy.
class GeneratedExportFile {
  const GeneratedExportFile({
    required this.format,
    required this.fileName,
    required this.mimeType,
    required this.content,
  });

  final DataExportFormat format;
  final String fileName;
  final String mimeType;
  final String content;
}

/// Result returned after attempting disk write, native share and clipboard
/// fallback.
class DataExportOutcome {
  const DataExportOutcome({
    required this.format,
    required this.fileName,
    required this.sharedViaSystemSheet,
    required this.copiedToClipboard,
    this.filePath,
  });

  final DataExportFormat format;
  final String fileName;
  final bool sharedViaSystemSheet;
  final bool copiedToClipboard;
  final String? filePath;
}

/// Formats [date] as `YYYY-MM-DD` for deterministic export filenames.
String formatExportDateStamp(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

/// Escapes a single CSV field according to RFC 4180 (quotes fields containing
/// commas, double quotes, CR or LF and doubles internal quotes).
String escapeCsvField(Object? value) {
  final raw = value?.toString() ?? '';
  final needsQuotes = raw.contains(',') ||
      raw.contains('"') ||
      raw.contains('\n') ||
      raw.contains('\r');
  if (!needsQuotes) {
    return raw;
  }
  return '"${raw.replaceAll('"', '""')}"';
}

/// Builds a versioned full JSON backup including profile, nutrition goals,
/// routines, completed workouts (with sets and PRs), body metrics and nutrition
/// logs while remaining compatible with `AppState.fromJson`.
String buildFullBackupJson(AppState state, {DateTime? exportedAt}) {
  final stamp = (exportedAt ?? DateTime.now()).toUtc();
  final payload = <String, dynamic>{
    'schemaVersion': 1,
    'app': 'TRAZOFIT',
    'exportedAt': stamp.toIso8601String(),
    'profile': state.profile?.toJson(),
    'nutritionGoal': state.nutritionGoal.toJson(),
    'routines': state.routines.map((item) => item.toJson()).toList(),
    'completedSessions':
        state.completedSessions.map((item) => item.toJson()).toList(),
    'bodyMetrics': state.bodyMetrics.map((item) => item.toJson()).toList(),
    'foodLogs': state.foodLogs.map((item) => item.toJson()).toList(),
    'waterLogs': state.waterLogs.map((item) => item.toJson()).toList(),
    'habits': state.habits.map((item) => item.toJson()).toList(),
    'habitLogs': state.habitLogs.map((item) => item.toJson()).toList(),
  };
  return const JsonEncoder.withIndent('  ').convert(payload);
}

/// Builds a spreadsheet-ready CSV of completed workout sets.
String buildWorkoutsCsv(List<WorkoutSession> completedSessions) {
  final buffer = StringBuffer()
    ..writeln(
      'session_id,date,routine_name,duration_minutes,exercise_name,set_number,is_warmup,weight_kg,reps,volume_kg,completed,prs_count,comment',
    );

  final sorted = [...completedSessions]..sort(
      (a, b) => (b.completedAt ?? b.startedAt)
          .compareTo(a.completedAt ?? a.startedAt),
    );

  for (final session in sorted) {
    final sessionDate = (session.completedAt ?? session.startedAt).toIso8601String();
    final durationMinutes = session.elapsed.inMinutes;
    final prsCount = session.personalRecords.length;

    if (session.sets.isEmpty) {
      buffer.writeln(
        [
          session.id,
          sessionDate,
          session.routineName,
          durationMinutes,
          '',
          '',
          '',
          '',
          '',
          0,
          false,
          prsCount,
          session.comment,
        ].map(escapeCsvField).join(','),
      );
      continue;
    }

    for (final set in session.sets) {
      buffer.writeln(
        [
          session.id,
          sessionDate,
          session.routineName,
          durationMinutes,
          set.exerciseName,
          set.setNumber,
          set.isWarmup,
          _formatNumber(set.weightKg),
          set.reps,
          _formatNumber(set.volume),
          set.completed,
          prsCount,
          session.comment,
        ].map(escapeCsvField).join(','),
      );
    }
  }

  return buffer.toString();
}

/// Builds a spreadsheet-ready CSV of logged body weight entries.
String buildBodyWeightsCsv(List<BodyMetric> bodyMetrics) {
  final buffer = StringBuffer()..writeln('day,weight_kg,notes');
  final sorted = [...bodyMetrics]..sort((a, b) => b.day.compareTo(a.day));
  for (final metric in sorted) {
    buffer.writeln(
      [
        metric.day,
        _formatNumber(metric.weightKg),
        metric.notes,
      ].map(escapeCsvField).join(','),
    );
  }
  return buffer.toString();
}

/// Generates filename, MIME type and content for [format] from [state].
GeneratedExportFile buildExportFile({
  required AppState state,
  required DataExportFormat format,
  DateTime? now,
}) {
  final date = now ?? DateTime.now();
  final stamp = formatExportDateStamp(date);
  return switch (format) {
    DataExportFormat.fullBackupJson => GeneratedExportFile(
        format: format,
        fileName: 'trazofit_backup_$stamp.json',
        mimeType: 'application/json',
        content: buildFullBackupJson(state, exportedAt: date),
      ),
    DataExportFormat.workoutsCsv => GeneratedExportFile(
        format: format,
        fileName: 'trazofit_workouts_$stamp.csv',
        mimeType: 'text/csv',
        content: buildWorkoutsCsv(state.completedSessions),
      ),
    DataExportFormat.bodyWeightsCsv => GeneratedExportFile(
        format: format,
        fileName: 'trazofit_weights_$stamp.csv',
        mimeType: 'text/csv',
        content: buildBodyWeightsCsv(state.bodyMetrics),
      ),
  };
}

String _formatNumber(double value) {
  if (value.truncateToDouble() == value) {
    return value.toStringAsFixed(0);
  }
  return value.toStringAsFixed(1);
}

final dataExportServiceProvider = Provider<DataExportService>((ref) {
  return DataExportService();
});

/// Writes exported JSON/CSV payloads to temporary storage and shares them via
/// `share_plus`, falling back cleanly to the system clipboard when native
/// sharing is unavailable.
class DataExportService {
  DataExportService({
    Future<Directory> Function()? getTempDirectory,
    Future<String> Function(String fileName, String content)? writeTempFile,
    Future<void> Function(List<XFile> files, {String? text})? shareFiles,
    Future<void> Function(String text)? copyToClipboard,
  })  : _getTempDirectory = getTempDirectory ?? getTemporaryDirectory,
        _writeTempFile = writeTempFile,
        _shareFiles = shareFiles ?? _defaultShareFiles,
        _copyToClipboard = copyToClipboard ?? _defaultCopyToClipboard;

  final Future<Directory> Function() _getTempDirectory;
  final Future<String> Function(String fileName, String content)? _writeTempFile;
  final Future<void> Function(List<XFile> files, {String? text}) _shareFiles;
  final Future<void> Function(String text) _copyToClipboard;

  static Future<void> _defaultShareFiles(List<XFile> files, {String? text}) {
    return Share.shareXFiles(files, text: text);
  }

  static Future<void> _defaultCopyToClipboard(String text) {
    return Clipboard.setData(ClipboardData(text: text));
  }

  Future<DataExportOutcome> exportAndShare({
    required AppState state,
    required DataExportFormat format,
    DateTime? now,
  }) async {
    final payload = buildExportFile(state: state, format: format, now: now);
    String? filePath;

    try {
      if (_writeTempFile != null) {
        filePath = await _writeTempFile(payload.fileName, payload.content);
      } else {
        final tempDir = await _getTempDirectory();
        final outFile = File('${tempDir.path}/${payload.fileName}');
        await outFile.writeAsString(payload.content);
        filePath = outFile.path;
      }

      try {
        await _shareFiles(
          [
            XFile(
              filePath,
              mimeType: payload.mimeType,
              name: payload.fileName,
            ),
          ],
          text: payload.fileName,
        );
        return DataExportOutcome(
          format: format,
          fileName: payload.fileName,
          sharedViaSystemSheet: true,
          copiedToClipboard: false,
          filePath: filePath,
        );
      } catch (e) {
        debugPrint('DataExportService share fallback ($e)');
      }
    } catch (e) {
      debugPrint('DataExportService file write fallback ($e)');
    }

    await _copyToClipboard(payload.content);
    return DataExportOutcome(
      format: format,
      fileName: payload.fileName,
      sharedViaSystemSheet: false,
      copiedToClipboard: true,
      filePath: filePath,
    );
  }
}
