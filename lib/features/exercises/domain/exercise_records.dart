import 'dart:math';

import '../../../core/models/app_models.dart';

/// Personal records computed from a user's completed workout history for one exercise.
class ExercisePersonalRecords {
  const ExercisePersonalRecords({
    required this.maxWeightKg,
    required this.maxWeightReps,
    required this.bestEstimated1RmKg,
    required this.bestSetVolumeKg,
    required this.bestSessionVolumeKg,
  });

  final double maxWeightKg;
  final int maxWeightReps;
  final double bestEstimated1RmKg;
  final double bestSetVolumeKg;
  final double bestSessionVolumeKg;

  bool get hasAnyRecords =>
      maxWeightKg > 0 ||
      bestEstimated1RmKg > 0 ||
      bestSetVolumeKg > 0 ||
      bestSessionVolumeKg > 0;

  static const empty = ExercisePersonalRecords(
    maxWeightKg: 0,
    maxWeightReps: 0,
    bestEstimated1RmKg: 0,
    bestSetVolumeKg: 0,
    bestSessionVolumeKg: 0,
  );
}

/// Completed sets grouped by workout session for an exercise's chronological history.
class ExerciseHistorySession {
  const ExerciseHistorySession({
    required this.session,
    required this.sets,
  });

  final WorkoutSession session;
  final List<WorkoutSetEntry> sets;

  DateTime get date => session.completedAt ?? session.startedAt;
}

/// Estimates 1RM using the Epley formula: `weight * (1 + reps / 30)`.
/// Returns `weightKg` directly for single-rep max attempts (`reps == 1`).
double estimateOneRepMaxEpley(double weightKg, int reps) {
  if (weightKg <= 0 || reps <= 0) {
    return 0;
  }
  if (reps == 1) {
    return weightKg;
  }
  return weightKg * (1 + reps / 30.0);
}

/// Computes Hevy-style personal records for [exerciseId] across [completedSessions].
///
/// PR-specific set and session volume excludes warmups, unlike all-set workout
/// totals, because only working sets qualify for these records.
ExercisePersonalRecords calculateExercisePersonalRecords(
  List<WorkoutSession> completedSessions,
  String exerciseId,
) {
  var maxWeightKg = 0.0;
  var maxWeightReps = 0;
  var best1Rm = 0.0;
  var bestSetVolume = 0.0;
  var bestSessionVolume = 0.0;

  for (final session in completedSessions) {
    final workingSets = session.sets
        .where(
          (set) =>
              set.exerciseId == exerciseId &&
              set.completed &&
              !set.isWarmup &&
              set.reps > 0,
        )
        .toList();
    if (workingSets.isEmpty) continue;

    var sessionVolume = 0.0;
    for (final set in workingSets) {
      if (set.weightKg > maxWeightKg ||
          (set.weightKg == maxWeightKg &&
              set.weightKg > 0 &&
              set.reps > maxWeightReps)) {
        maxWeightKg = set.weightKg;
        maxWeightReps = set.reps;
      }
      best1Rm = max(best1Rm, estimateOneRepMaxEpley(set.weightKg, set.reps));
      bestSetVolume = max(bestSetVolume, set.volume);
      sessionVolume += set.volume;
    }
    bestSessionVolume = max(bestSessionVolume, sessionVolume);
  }

  return ExercisePersonalRecords(
    maxWeightKg: maxWeightKg,
    maxWeightReps: maxWeightReps,
    bestEstimated1RmKg: best1Rm,
    bestSetVolumeKg: bestSetVolume,
    bestSessionVolumeKg: bestSessionVolume,
  );
}

/// Returns past sessions containing completed sets for [exerciseId], newest first.
List<ExerciseHistorySession> buildExerciseHistorySessions(
  List<WorkoutSession> completedSessions,
  String exerciseId,
) {
  final entries = <ExerciseHistorySession>[];
  for (final session in completedSessions) {
    final matchingSets = session.sets
        .where((set) => set.exerciseId == exerciseId && set.completed)
        .toList()
      ..sort((a, b) => a.setNumber.compareTo(b.setNumber));
    if (matchingSets.isNotEmpty) {
      entries.add(ExerciseHistorySession(session: session, sets: matchingSets));
    }
  }
  entries.sort((a, b) => b.date.compareTo(a.date));
  return entries;
}
