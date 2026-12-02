import 'dart:math';

import '../../../core/models/app_models.dart';

/// Recommended progression direction when all working sets hit the top of the
/// target rep range in the previous completed session.
enum ProgressionSuggestionKind { increaseWeight, increaseReps }

/// Actionable, non-intrusive progression hint computed from the previous
/// completed session of an exercise.
class ExerciseProgressionSuggestion {
  const ExerciseProgressionSuggestion({
    required this.kind,
    required this.targetUpperReps,
    this.weightIncrementKg = 0,
    this.repIncrement = 0,
    this.suggestedWeightKg,
    this.suggestedReps,
  });

  final ProgressionSuggestionKind kind;
  final int targetUpperReps;
  final double weightIncrementKg;
  final int repIncrement;
  final double? suggestedWeightKg;
  final int? suggestedReps;
}

/// Compact last-session reference and optional progression suggestion for an
/// exercise inside an active workout card.
class ExerciseLastSessionHint {
  const ExerciseLastSessionHint({
    required this.referenceWeightKg,
    required this.referenceReps,
    required this.lastSessionDate,
    required this.completedWorkingSets,
    this.suggestion,
  });

  final double referenceWeightKg;
  final int referenceReps;
  final DateTime lastSessionDate;
  final int completedWorkingSets;
  final ExerciseProgressionSuggestion? suggestion;
}

/// Computes the most recent completed session reference for [exercise] and,
/// when [targetRepsMax] is provided and all completed working sets in that last
/// session reached `>= targetRepsMax`, returns a conservative load or rep
/// progression suggestion (`+2.5 kg` or `+1 rep`).
ExerciseLastSessionHint? buildExerciseLastSessionHint({
  required Exercise exercise,
  required List<WorkoutSession> completedSessions,
  String? excludeSessionId,
  int? targetRepsMax,
}) {
  final matchingSessions = completedSessions
      .where(
        (session) =>
            session.id != excludeSessionId &&
            session.sets.any(
              (set) => set.exerciseId == exercise.id && set.completed,
            ),
      )
      .toList()
    ..sort(
      (a, b) => (b.completedAt ?? b.startedAt)
          .compareTo(a.completedAt ?? a.startedAt),
    );

  if (matchingSessions.isEmpty) {
    return null;
  }

  final lastSession = matchingSessions.first;
  final allCompletedSets = lastSession.sets
      .where((set) => set.exerciseId == exercise.id && set.completed)
      .toList();
  final workingSets =
      allCompletedSets.where((set) => !set.isWarmup).toList();
  final referencePool = workingSets.isNotEmpty ? workingSets : allCompletedSets;

  final bestSet = _pickBestReferenceSet(referencePool);
  final suggestion = _evaluateProgression(
    exercise: exercise,
    workingSets: workingSets,
    targetRepsMax: targetRepsMax,
  );

  return ExerciseLastSessionHint(
    referenceWeightKg: bestSet.weightKg,
    referenceReps: bestSet.reps,
    lastSessionDate: lastSession.completedAt ?? lastSession.startedAt,
    completedWorkingSets: workingSets.length,
    suggestion: suggestion,
  );
}

WorkoutSetEntry _pickBestReferenceSet(List<WorkoutSetEntry> sets) {
  var best = sets.first;
  for (final candidate in sets.skip(1)) {
    if (candidate.weightKg > best.weightKg) {
      best = candidate;
    } else if (candidate.weightKg == best.weightKg &&
        candidate.reps > best.reps) {
      best = candidate;
    } else if (candidate.weightKg == best.weightKg &&
        candidate.reps == best.reps &&
        candidate.setNumber > best.setNumber) {
      best = candidate;
    }
  }
  return best;
}

ExerciseProgressionSuggestion? _evaluateProgression({
  required Exercise exercise,
  required List<WorkoutSetEntry> workingSets,
  required int? targetRepsMax,
}) {
  if (workingSets.isEmpty || targetRepsMax == null || targetRepsMax <= 0) {
    return null;
  }
  final hitUpperBoundEveryWorkingSet =
      workingSets.every((set) => set.reps >= targetRepsMax);
  if (!hitUpperBoundEveryWorkingSet) {
    return null;
  }

  final topWorkingWeight = workingSets.map((s) => s.weightKg).reduce(max);
  final equipment = _normalizeEquipment(exercise.equipment);

  final isBodyweightOrZeroLoad = topWorkingWeight <= 0 ||
      equipment.contains('peso corporal') ||
      equipment.contains('body weight') ||
      equipment.contains('bodyweight') ||
      equipment.contains('banda') ||
      equipment.contains('band') ||
      equipment.contains('assisted') ||
      equipment.contains('asistido') ||
      equipment.contains('sin equipo') ||
      equipment.contains('ninguno') ||
      equipment == 'none';

  final isSmallDumbbellOrKettlebell = topWorkingWeight > 0 &&
      topWorkingWeight <= 12 &&
      (equipment.contains('mancuerna') ||
          equipment.contains('dumbbell') ||
          equipment.contains('kettlebell') ||
          equipment.contains('pesa rusa'));

  if (isBodyweightOrZeroLoad || isSmallDumbbellOrKettlebell) {
    return ExerciseProgressionSuggestion(
      kind: ProgressionSuggestionKind.increaseReps,
      targetUpperReps: targetRepsMax,
      repIncrement: 1,
      suggestedReps: targetRepsMax + 1,
    );
  }

  return ExerciseProgressionSuggestion(
    kind: ProgressionSuggestionKind.increaseWeight,
    targetUpperReps: targetRepsMax,
    weightIncrementKg: 2.5,
    suggestedWeightKg: topWorkingWeight + 2.5,
  );
}

String _normalizeEquipment(String value) {
  var lower = value.toLowerCase().trim();
  const accents = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u'};
  accents.forEach((k, v) => lower = lower.replaceAll(k, v));
  return lower;
}
