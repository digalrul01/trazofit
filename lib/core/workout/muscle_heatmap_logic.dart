import 'dart:math';

import '../models/app_models.dart';
import '../widgets/muscle_map_widget.dart';

/// Aggregated weekly load summary for a single canonical [MuscleGroup].
class MuscleGroupLoadSummary {
  const MuscleGroupLoadSummary({
    required this.group,
    required this.equivalentSets,
    required this.level,
  });

  final MuscleGroup group;
  final double equivalentSets;
  final MuscleHeatLevel level;
}

/// Result of analyzing completed effective sets over a trailing N-day window.
class WeeklyMuscleHeatmapResult {
  const WeeklyMuscleHeatmapResult({
    required this.regionLevels,
    required this.regionLoads,
    required this.topGroups,
    required this.underworkedGroups,
    required this.sessionsCount,
    required this.effectiveSetsCount,
  });

  final Map<String, MuscleHeatLevel> regionLevels;
  final Map<String, double> regionLoads;
  final List<MuscleGroupLoadSummary> topGroups;
  final List<MuscleGroup> underworkedGroups;
  final int sessionsCount;
  final int effectiveSetsCount;

  bool get hasData => effectiveSetsCount > 0;
}

/// Maps accumulated equivalent sets onto the 3-tier TrazoFit heatmap scale:
/// - `<= 0`: [MuscleHeatLevel.none]
/// - `< 4`: [MuscleHeatLevel.low]
/// - `4..9.99`: [MuscleHeatLevel.medium]
/// - `>= 10`: [MuscleHeatLevel.high]
MuscleHeatLevel classifyMuscleHeatLevel(double equivalentSets) {
  if (equivalentSets <= 0) {
    return MuscleHeatLevel.none;
  }
  if (equivalentSets < 4) {
    return MuscleHeatLevel.low;
  }
  if (equivalentSets < 10) {
    return MuscleHeatLevel.medium;
  }
  return MuscleHeatLevel.high;
}

/// Computes weekly anatomical SVG heatmap levels and muscle-group summaries
/// across completed workouts in the last [days] days (default 7).
///
/// Each completed non-warmup set (`!isWarmup`) adds:
/// - `+1.0` to primary muscle (`primaryMuscles` / `target`) SVG regions
/// - `+0.5` to secondary muscle (`secondaryMuscles`) SVG regions
WeeklyMuscleHeatmapResult calculateWeeklyMuscleHeatmap(
  List<WorkoutSession> sessions, {
  List<Exercise> exercises = const [],
  DateTime? now,
  int days = 7,
}) {
  final reference = (now ?? DateTime.now()).toLocal();
  final safeDays = max(1, days);
  final windowEnd = DateTime(
    reference.year,
    reference.month,
    reference.day,
    23,
    59,
    59,
    999,
  );
  final windowStart = DateTime(reference.year, reference.month, reference.day)
      .subtract(Duration(days: safeDays - 1));

  return computeMuscleHeatmapInRange(
    sessions: sessions,
    exercises: exercises,
    start: windowStart,
    end: windowEnd,
  );
}

/// Computes SVG muscle heatmap levels and group summaries across all completed
/// sessions falling within `[start, end]` inclusive.
WeeklyMuscleHeatmapResult computeMuscleHeatmapInRange({
  required List<WorkoutSession> sessions,
  required List<Exercise> exercises,
  required DateTime start,
  required DateTime end,
}) {
  final exerciseById = <String, Exercise>{
    for (final ex in exercises) ex.id: ex,
  };

  final regionLoads = <String, double>{};
  var sessionsCount = 0;
  var effectiveSetsCount = 0;

  for (final session in sessions) {
    if (!session.isCompleted) continue;
    final sessionTime = (session.completedAt ?? session.startedAt).toLocal();
    if (sessionTime.isBefore(start) || sessionTime.isAfter(end)) {
      continue;
    }

    final workingSets =
        session.sets.where((set) => set.completed && !set.isWarmup).toList();
    if (workingSets.isEmpty) continue;

    sessionsCount++;
    for (final set in workingSets) {
      effectiveSetsCount++;
      final exercise = exerciseById[set.exerciseId];
      final (:primaryIds, :secondaryIds) = _resolveSetSvgRegions(
        set: set,
        exercise: exercise,
      );

      for (final id in primaryIds) {
        regionLoads[id] = (regionLoads[id] ?? 0) + 1.0;
      }
      for (final id in secondaryIds) {
        if (primaryIds.contains(id)) continue;
        regionLoads[id] = (regionLoads[id] ?? 0) + 0.5;
      }
    }
  }

  final regionLevels = <String, MuscleHeatLevel>{
    for (final id in allMuscleSvgIds)
      id: classifyMuscleHeatLevel(regionLoads[id] ?? 0),
  };

  final canonicalGroups = <MuscleGroup>[
    MuscleGroup.chest,
    MuscleGroup.back,
    MuscleGroup.shoulders,
    MuscleGroup.legs,
    MuscleGroup.biceps,
    MuscleGroup.triceps,
    MuscleGroup.core,
    MuscleGroup.calves,
  ];

  final workedSummaries = <MuscleGroupLoadSummary>[];
  final underworkedGroups = <MuscleGroup>[];

  for (final group in canonicalGroups) {
    final ids = mapMuscleGroupToSvgIds(group);
    var groupPeakLoad = 0.0;
    for (final id in ids) {
      groupPeakLoad = max(groupPeakLoad, regionLoads[id] ?? 0);
    }
    if (groupPeakLoad > 0) {
      workedSummaries.add(
        MuscleGroupLoadSummary(
          group: group,
          equivalentSets: groupPeakLoad,
          level: classifyMuscleHeatLevel(groupPeakLoad),
        ),
      );
    } else {
      underworkedGroups.add(group);
    }
  }

  workedSummaries.sort(
    (a, b) => b.equivalentSets.compareTo(a.equivalentSets),
  );

  return WeeklyMuscleHeatmapResult(
    regionLevels: regionLevels,
    regionLoads: Map.unmodifiable(regionLoads),
    topGroups: workedSummaries.take(3).toList(growable: false),
    underworkedGroups: List.unmodifiable(underworkedGroups),
    sessionsCount: sessionsCount,
    effectiveSetsCount: effectiveSetsCount,
  );
}

({Set<String> primaryIds, Set<String> secondaryIds}) _resolveSetSvgRegions({
  required WorkoutSetEntry set,
  required Exercise? exercise,
}) {
  if (exercise != null) {
    final primaryRaw = <String>[
      ...exercise.primaryMuscles,
      if (exercise.primaryMuscles.isEmpty && exercise.target.trim().isNotEmpty)
        exercise.target,
    ];
    final primaryIds = mapMuscleNamesToSvgIds(
      primaryRaw,
      fallbackGroup: exercise.muscleGroup,
    );
    final secondaryIds =
        mapMuscleNamesToSvgIds(exercise.secondaryMuscles).difference(primaryIds);
    return (primaryIds: primaryIds, secondaryIds: secondaryIds);
  }

  final inferred = _inferSvgRegionsFromName(set.exerciseName);
  return (primaryIds: inferred, secondaryIds: const <String>{});
}

/// Resolves the canonical [MuscleGroup] for an exercise/set, falling back to name
/// heuristics when the exercise record is unavailable (e.g. imported workouts).
MuscleGroup resolveExerciseMuscleGroup(WorkoutSetEntry set, Exercise? exercise) {
  if (exercise != null) {
    return exercise.muscleGroup;
  }
  final lower = set.exerciseName.toLowerCase();
  if (lower.contains('bench') ||
      lower.contains('banca') ||
      lower.contains('press pecho') ||
      lower.contains('push up') ||
      lower.contains('flexion') ||
      lower.contains('chest')) {
    return MuscleGroup.chest;
  }
  if (lower.contains('squat') ||
      lower.contains('sentadilla') ||
      lower.contains('prensa') ||
      lower.contains('leg press') ||
      lower.contains('lunge') ||
      lower.contains('zancada') ||
      lower.contains('quad') ||
      lower.contains('hamstring')) {
    return MuscleGroup.legs;
  }
  if (lower.contains('row') ||
      lower.contains('remo') ||
      lower.contains('pulldown') ||
      lower.contains('jalon') ||
      lower.contains('jalón') ||
      lower.contains('pull-up') ||
      lower.contains('dominada') ||
      lower.contains('deadlift') ||
      lower.contains('peso muerto')) {
    return MuscleGroup.back;
  }
  if (lower.contains('overhead') ||
      lower.contains('militar') ||
      lower.contains('lateral') ||
      lower.contains('hombro') ||
      lower.contains('shoulder')) {
    return MuscleGroup.shoulders;
  }
  if (lower.contains('curl') || lower.contains('bíceps') || lower.contains('biceps')) {
    return MuscleGroup.biceps;
  }
  if (lower.contains('tricep') || lower.contains('tríceps') || lower.contains('fondos')) {
    return MuscleGroup.triceps;
  }
  if (lower.contains('plank') ||
      lower.contains('plancha') ||
      lower.contains('crunch') ||
      lower.contains('core') ||
      lower.contains('abdom')) {
    return MuscleGroup.core;
  }
  if (lower.contains('calf') || lower.contains('gemelo')) {
    return MuscleGroup.calves;
  }
  return MuscleGroup.fullBody;
}

Set<String> _inferSvgRegionsFromName(String exerciseName) {
  final direct = mapSingleMuscleNameToSvgIds(exerciseName);
  if (direct.isNotEmpty) return direct;

  final lower = exerciseName.toLowerCase();
  if (lower.contains('bench') ||
      lower.contains('banca') ||
      lower.contains('press pecho') ||
      lower.contains('push up') ||
      lower.contains('flexion')) {
    return mapMuscleGroupToSvgIds(MuscleGroup.chest);
  }
  if (lower.contains('squat') ||
      lower.contains('sentadilla') ||
      lower.contains('prensa') ||
      lower.contains('leg press') ||
      lower.contains('lunge') ||
      lower.contains('zancada')) {
    return mapMuscleGroupToSvgIds(MuscleGroup.legs);
  }
  if (lower.contains('row') ||
      lower.contains('remo') ||
      lower.contains('pulldown') ||
      lower.contains('jalon') ||
      lower.contains('jalón') ||
      lower.contains('pull-up') ||
      lower.contains('dominada')) {
    return mapMuscleGroupToSvgIds(MuscleGroup.back);
  }
  if (lower.contains('deadlift') || lower.contains('peso muerto')) {
    return {
      ...mapSingleMuscleNameToSvgIds('hamstrings'),
      ...mapSingleMuscleNameToSvgIds('glutes'),
      ...mapSingleMuscleNameToSvgIds('lower back'),
    };
  }
  if (lower.contains('overhead') ||
      lower.contains('militar') ||
      lower.contains('lateral') ||
      lower.contains('hombro')) {
    return mapMuscleGroupToSvgIds(MuscleGroup.shoulders);
  }
  if (lower.contains('curl')) {
    return mapMuscleGroupToSvgIds(MuscleGroup.biceps);
  }
  if (lower.contains('tricep') || lower.contains('fondos')) {
    return mapMuscleGroupToSvgIds(MuscleGroup.triceps);
  }
  if (lower.contains('plank') ||
      lower.contains('plancha') ||
      lower.contains('crunch')) {
    return mapMuscleGroupToSvgIds(MuscleGroup.core);
  }
  if (lower.contains('calf') || lower.contains('gemelo')) {
    return mapMuscleGroupToSvgIds(MuscleGroup.calves);
  }
  return const {};
}
