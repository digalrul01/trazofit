import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/workout_session/domain/workout_celebration_logic.dart';
import '../models/app_models.dart';
import '../widgets/muscle_map_widget.dart';
import '../workout/muscle_heatmap_logic.dart';

/// Metric selector for the monthly report's yearly bar chart (`E`–`D`).
enum MonthlyReportTrendMetric {
  workouts,
  duration,
  volume,
}

/// Aggregated metrics for a single calendar month inside a yearly trend series.
class MonthlyTrendPoint {
  const MonthlyTrendPoint({
    required this.month,
    required this.workoutsCount,
    required this.durationMinutes,
    required this.volumeKg,
    required this.effectiveSetsCount,
  });

  final DateTime month;
  final int workoutsCount;
  final int durationMinutes;
  final double volumeKg;
  final int effectiveSetsCount;

  double valueFor(MonthlyReportTrendMetric metric) => switch (metric) {
        MonthlyReportTrendMetric.workouts => workoutsCount.toDouble(),
        MonthlyReportTrendMetric.duration => durationMinutes.toDouble(),
        MonthlyReportTrendMetric.volume => volumeKg,
      };
}

/// Ranked exercise summary for a month based on session frequency and volume.
class MonthlyTopExercise {
  const MonthlyTopExercise({
    required this.exerciseId,
    required this.exerciseName,
    required this.sessionsCount,
    required this.effectiveSetsCount,
    required this.volumeKg,
  });

  final String exerciseId;
  final String exerciseName;
  final int sessionsCount;
  final int effectiveSetsCount;
  final double volumeKg;
}

/// Effective set breakdown for a single canonical [MuscleGroup] during the month.
class MonthlyMuscleSetShare {
  const MonthlyMuscleSetShare({
    required this.group,
    required this.effectiveSetsCount,
    required this.share,
  });

  final MuscleGroup group;
  final int effectiveSetsCount;
  final double share;
}

/// Personal record achieved during a session inside the reported month.
class MonthlyPrEntry {
  const MonthlyPrEntry({
    required this.record,
    required this.achievedAt,
    required this.routineName,
  });

  final PersonalRecord record;
  final DateTime achievedAt;
  final String routineName;
}

/// Nutrition and body weight metrics aggregated over a calendar month.
class MonthlyNutritionBodySummary {
  const MonthlyNutritionBodySummary({
    required this.nutritionDaysCount,
    this.avgDailyCalories,
    this.caloriesDelta,
    this.avgDailyProteinG,
    this.proteinDeltaG,
    required this.weightEntriesCount,
    this.startWeightKg,
    this.endWeightKg,
    this.avgWeightKg,
    this.weightDeltaKg,
  });

  final int nutritionDaysCount;
  final double? avgDailyCalories;
  final double? caloriesDelta;
  final double? avgDailyProteinG;
  final double? proteinDeltaG;
  final int weightEntriesCount;
  final double? startWeightKg;
  final double? endWeightKg;
  final double? avgWeightKg;
  final double? weightDeltaKg;

  bool get hasNutrition => nutritionDaysCount > 0;
  bool get hasWeight => weightEntriesCount > 0;
}

/// Complete Hevy-style monthly summary combining training, PRs, muscle map,
/// nutrition, and body weight for a selected calendar month.
class MonthlyReportData {
  const MonthlyReportData({
    required this.month,
    required this.monthKey,
    required this.workoutsCount,
    required this.workoutsDelta,
    required this.totalDuration,
    required this.durationDelta,
    required this.totalVolumeKg,
    required this.volumeDeltaKg,
    required this.effectiveSetsCount,
    required this.effectiveSetsDelta,
    required this.yearlySeries,
    required this.daysInMonth,
    required this.firstWeekdayOffset,
    required this.trainedDays,
    required this.longestStreakDays,
    required this.personalRecords,
    required this.topExercises,
    required this.muscleBreakdown,
    required this.muscleHeatmapLevels,
    required this.nutritionAndWeight,
  });

  final DateTime month;
  final String monthKey;
  final int workoutsCount;
  final int workoutsDelta;
  final Duration totalDuration;
  final Duration durationDelta;
  final double totalVolumeKg;
  final double volumeDeltaKg;
  final int effectiveSetsCount;
  final int effectiveSetsDelta;
  final List<MonthlyTrendPoint> yearlySeries;
  final int daysInMonth;
  final int firstWeekdayOffset; // 1 = Monday .. 7 = Sunday
  final Set<int> trainedDays;
  final int longestStreakDays;
  final List<MonthlyPrEntry> personalRecords;
  final List<MonthlyTopExercise> topExercises;
  final List<MonthlyMuscleSetShare> muscleBreakdown;
  final Map<String, MuscleHeatLevel> muscleHeatmapLevels;
  final MonthlyNutritionBodySummary nutritionAndWeight;

  bool get hasAnyActivity =>
      workoutsCount > 0 ||
      nutritionAndWeight.hasNutrition ||
      nutritionAndWeight.hasWeight;
}

/// Canonical `YYYY-MM` identifier for a calendar month.
String monthReportKey(DateTime month) {
  final m = month.month.toString().padLeft(2, '0');
  return '${month.year}-$m';
}

/// Returns the default month for a monthly report: the last closed calendar month.
DateTime defaultMonthlyReportMonth({DateTime? now}) {
  final ref = (now ?? DateTime.now()).toLocal();
  return DateTime(ref.year, ref.month - 1, 1);
}

/// Compares two calendar months strictly by `(year, month)` descending so newer
/// years and later months within each year always appear first.
int compareReportMonthsDesc(DateTime a, DateTime b) {
  final yearCmp = b.year.compareTo(a.year);
  if (yearCmp != 0) return yearCmp;
  return b.month.compareTo(a.month);
}

/// Lists all selectable calendar months sorted strictly by `(year, month)`
/// descending, always including the current month, default previous closed
/// month, and any months with user logs.
List<DateTime> availableMonthlyReportMonths({
  required List<WorkoutSession> completedSessions,
  List<FoodLogEntry> foodLogs = const [],
  List<BodyMetric> bodyMetrics = const [],
  DateTime? now,
}) {
  final ref = (now ?? DateTime.now()).toLocal();
  final months = <String, DateTime>{};

  void addMonth(DateTime d) {
    final normalized = DateTime(d.year, d.month, 1);
    months[monthReportKey(normalized)] = normalized;
  }

  addMonth(DateTime(ref.year, ref.month, 1));
  addMonth(defaultMonthlyReportMonth(now: ref));

  for (final session in completedSessions) {
    if (!session.isCompleted) continue;
    addMonth((session.completedAt ?? session.startedAt).toLocal());
  }
  for (final log in foodLogs) {
    addMonth(log.loggedAt.toLocal());
  }
  for (final metric in bodyMetrics) {
    final parsed = DateTime.tryParse(metric.day);
    if (parsed != null) {
      addMonth(parsed.toLocal());
    }
  }

  final sorted = months.values.toList()..sort(compareReportMonthsDesc);
  return sorted;
}

/// Computes all training, PR, calendar, muscle map, nutrition, and body weight
/// insights for [targetMonth], comparing headline metrics against the prior month.
MonthlyReportData calculateMonthlyReport({
  required DateTime targetMonth,
  required List<WorkoutSession> completedSessions,
  required List<Exercise> exercises,
  List<FoodLogEntry> foodLogs = const [],
  List<BodyMetric> bodyMetrics = const [],
  String languageCode = 'es',
}) {
  final month = DateTime(targetMonth.year, targetMonth.month, 1);
  final prevMonth = DateTime(month.year, month.month - 1, 1);
  final monthEnd = DateTime(month.year, month.month + 1, 0, 23, 59, 59, 999);
  final prevEnd = DateTime(prevMonth.year, prevMonth.month + 1, 0, 23, 59, 59, 999);

  final allCompleted = completedSessions.where((s) => s.isCompleted).toList()
    ..sort((a, b) => a.startedAt.compareTo(b.startedAt));

  final currentSessions = _sessionsInRange(allCompleted, month, monthEnd);
  final prevSessions = _sessionsInRange(allCompleted, prevMonth, prevEnd);

  final currentTotals = _aggregateSessionTotals(currentSessions);
  final prevTotals = _aggregateSessionTotals(prevSessions);

  final exerciseById = <String, Exercise>{
    for (final ex in exercises) ex.id: ex,
  };

  // Build Jan..Dec series for target year
  final yearlySeries = List<MonthlyTrendPoint>.generate(12, (idx) {
    final mStart = DateTime(month.year, idx + 1, 1);
    final mEnd = DateTime(month.year, idx + 2, 0, 23, 59, 59, 999);
    final mSessions = _sessionsInRange(allCompleted, mStart, mEnd);
    final totals = _aggregateSessionTotals(mSessions);
    return MonthlyTrendPoint(
      month: mStart,
      workoutsCount: mSessions.length,
      durationMinutes: totals.duration.inMinutes,
      volumeKg: totals.volumeKg,
      effectiveSetsCount: totals.effectiveSetsCount,
    );
  });

  // Calendar trained days & longest consecutive trained-day streak inside month
  final daysInMonth = monthEnd.day;
  final trainedDays = <int>{};
  for (final session in currentSessions) {
    final dt = (session.completedAt ?? session.startedAt).toLocal();
    if (dt.year == month.year && dt.month == month.month) {
      trainedDays.add(dt.day);
    }
  }
  var longestStreak = 0;
  var currentStreak = 0;
  for (var day = 1; day <= daysInMonth; day++) {
    if (trainedDays.contains(day)) {
      currentStreak++;
      longestStreak = max(longestStreak, currentStreak);
    } else {
      currentStreak = 0;
    }
  }

  // PRs achieved chronologically inside target month compared to strictly prior sessions
  final prEntries = <MonthlyPrEntry>[];
  for (final session in currentSessions) {
    final priorSessions = allCompleted
        .where((other) =>
            other.id != session.id && !other.startedAt.isAfter(session.startedAt))
        .toList();
    final prs = session.personalRecords.isNotEmpty
        ? session.personalRecords
        : calculateSessionPersonalRecords(session, priorSessions);
    final achievedAt = (session.completedAt ?? session.startedAt).toLocal();
    for (final pr in prs) {
      prEntries.add(
        MonthlyPrEntry(
          record: pr,
          achievedAt: achievedAt,
          routineName: session.routineName,
        ),
      );
    }
  }
  prEntries.sort((a, b) => b.achievedAt.compareTo(a.achievedAt));

  // Top exercises + muscle group effective sets
  final exerciseStats = <String, _ExerciseAccum>{};
  final muscleSetCounts = <MuscleGroup, int>{};

  for (final session in currentSessions) {
    final seenInSession = <String>{};
    for (final set in session.sets) {
      if (!set.completed || set.reps <= 0) continue;
      final key = set.exerciseId.isNotEmpty ? set.exerciseId : set.exerciseName;
      final ex = exerciseById[set.exerciseId];
      final resolvedName = ex?.nameForLanguage(languageCode) ?? set.exerciseName;

      final acc = exerciseStats.putIfAbsent(
        key,
        () => _ExerciseAccum(exerciseId: key, exerciseName: resolvedName),
      );
      if (seenInSession.add(key)) {
        acc.sessionsCount++;
      }
      // Total tonnage includes warmups; effective-set counts do not.
      acc.volumeKg += set.volume;
      if (set.isWarmup) continue;
      acc.effectiveSetsCount++;

      final group = resolveExerciseMuscleGroup(set, ex);
      muscleSetCounts[group] = (muscleSetCounts[group] ?? 0) + 1;
    }
  }

  final topExercises = exerciseStats.values
      .map(
        (acc) => MonthlyTopExercise(
          exerciseId: acc.exerciseId,
          exerciseName: acc.exerciseName,
          sessionsCount: acc.sessionsCount,
          effectiveSetsCount: acc.effectiveSetsCount,
          volumeKg: acc.volumeKg,
        ),
      )
      .toList()
    ..sort((a, b) {
      final bySessions = b.sessionsCount.compareTo(a.sessionsCount);
      if (bySessions != 0) return bySessions;
      return b.volumeKg.compareTo(a.volumeKg);
    });

  final totalMuscleSets =
      muscleSetCounts.values.fold<int>(0, (sum, count) => sum + count);
  final muscleBreakdown = muscleSetCounts.entries
      .map(
        (entry) => MonthlyMuscleSetShare(
          group: entry.key,
          effectiveSetsCount: entry.value,
          share: totalMuscleSets == 0 ? 0 : entry.value / totalMuscleSets,
        ),
      )
      .toList()
    ..sort((a, b) => b.effectiveSetsCount.compareTo(a.effectiveSetsCount));

  final heatmap = computeMuscleHeatmapInRange(
    sessions: allCompleted,
    exercises: exercises,
    start: month,
    end: monthEnd,
  );

  final nutritionAndWeight = _computeNutritionAndBodyWeight(
    targetMonth: month,
    targetEnd: monthEnd,
    prevMonth: prevMonth,
    prevEnd: prevEnd,
    foodLogs: foodLogs,
    bodyMetrics: bodyMetrics,
  );

  return MonthlyReportData(
    month: month,
    monthKey: monthReportKey(month),
    workoutsCount: currentSessions.length,
    workoutsDelta: currentSessions.length - prevSessions.length,
    totalDuration: currentTotals.duration,
    durationDelta: currentTotals.duration - prevTotals.duration,
    totalVolumeKg: currentTotals.volumeKg,
    volumeDeltaKg: currentTotals.volumeKg - prevTotals.volumeKg,
    effectiveSetsCount: currentTotals.effectiveSetsCount,
    effectiveSetsDelta:
        currentTotals.effectiveSetsCount - prevTotals.effectiveSetsCount,
    yearlySeries: yearlySeries,
    daysInMonth: daysInMonth,
    firstWeekdayOffset: month.weekday,
    trainedDays: trainedDays,
    longestStreakDays: longestStreak,
    personalRecords: prEntries,
    topExercises: topExercises,
    muscleBreakdown: muscleBreakdown,
    muscleHeatmapLevels: heatmap.regionLevels,
    nutritionAndWeight: nutritionAndWeight,
  );
}

/// Resolves whether a non-dismissed monthly report should be surfaced on Home.
///
/// Prefers the latest closed month when it has training/nutrition/weight logs;
/// falls back to the current active month if the closed month is empty so new
/// users with active logs still get a timely summary until dismissed.
MonthlyReportData? resolveHomeMonthlyReportPopup({
  required List<WorkoutSession> completedSessions,
  required List<Exercise> exercises,
  List<FoodLogEntry> foodLogs = const [],
  List<BodyMetric> bodyMetrics = const [],
  Set<String> dismissedMonthKeys = const {},
  DateTime? now,
  String languageCode = 'es',
}) {
  final ref = (now ?? DateTime.now()).toLocal();
  final candidates = [
    defaultMonthlyReportMonth(now: ref),
    DateTime(ref.year, ref.month, 1),
  ];

  for (final candidate in candidates) {
    final key = monthReportKey(candidate);
    if (dismissedMonthKeys.contains(key)) {
      continue;
    }
    final report = calculateMonthlyReport(
      targetMonth: candidate,
      completedSessions: completedSessions,
      exercises: exercises,
      foodLogs: foodLogs,
      bodyMetrics: bodyMetrics,
      languageCode: languageCode,
    );
    if (report.hasAnyActivity) {
      return report;
    }
  }
  return null;
}

List<WorkoutSession> _sessionsInRange(
  List<WorkoutSession> sessions,
  DateTime start,
  DateTime end,
) {
  return sessions.where((session) {
    if (!session.isCompleted) return false;
    final dt = (session.completedAt ?? session.startedAt).toLocal();
    return !dt.isBefore(start) && !dt.isAfter(end);
  }).toList();
}

({Duration duration, double volumeKg, int effectiveSetsCount})
    _aggregateSessionTotals(List<WorkoutSession> sessions) {
  var totalSeconds = 0;
  var volumeKg = 0.0;
  var effectiveSets = 0;
  for (final s in sessions) {
    final secs = s.elapsed.inSeconds;
    if (secs > 0) {
      totalSeconds += secs;
    }
    for (final set in s.sets) {
      if (!set.completed) continue;
      volumeKg += set.volume;
      if (set.isWarmup || set.reps <= 0) continue;
      effectiveSets++;
    }
  }
  return (
    duration: Duration(seconds: totalSeconds),
    volumeKg: volumeKg,
    effectiveSetsCount: effectiveSets,
  );
}

MonthlyNutritionBodySummary _computeNutritionAndBodyWeight({
  required DateTime targetMonth,
  required DateTime targetEnd,
  required DateTime prevMonth,
  required DateTime prevEnd,
  required List<FoodLogEntry> foodLogs,
  required List<BodyMetric> bodyMetrics,
}) {
  final currentNutrition = _dailyNutritionAverages(foodLogs, targetMonth, targetEnd);
  final prevNutrition = _dailyNutritionAverages(foodLogs, prevMonth, prevEnd);

  final List<BodyMetric> currentWeights = bodyMetrics.where((m) {
    if (m.weightKg <= 0) return false;
    final parsed = DateTime.tryParse(m.day);
    if (parsed == null) return false;
    final local = DateTime(parsed.year, parsed.month, parsed.day);
    return !local.isBefore(targetMonth) && !local.isAfter(targetEnd);
  }).toList();
  currentWeights.sort((a, b) => a.day.compareTo(b.day));

  double? startWeight;
  double? endWeight;
  double? avgWeight;
  double? weightDelta;
  if (currentWeights.isNotEmpty) {
    final firstW = currentWeights.first.weightKg;
    final lastW = currentWeights.last.weightKg;
    startWeight = firstW;
    endWeight = lastW;
    final sum = currentWeights.fold<double>(0, (acc, m) => acc + m.weightKg);
    avgWeight = sum / currentWeights.length;
    if (currentWeights.length >= 2) {
      weightDelta = lastW - firstW;
    } else {
      // Compare single month measurement against latest prior measurement if available
      final List<BodyMetric> earlier = bodyMetrics.where((m) {
        if (m.weightKg <= 0) return false;
        final parsed = DateTime.tryParse(m.day);
        return parsed != null && parsed.isBefore(targetMonth);
      }).toList();
      earlier.sort((a, b) => b.day.compareTo(a.day));
      if (earlier.isNotEmpty) {
        startWeight = earlier.first.weightKg;
        weightDelta = lastW - earlier.first.weightKg;
      }
    }
  }

  return MonthlyNutritionBodySummary(
    nutritionDaysCount: currentNutrition.daysCount,
    avgDailyCalories: currentNutrition.avgCalories,
    caloriesDelta: (currentNutrition.avgCalories != null &&
            prevNutrition.avgCalories != null)
        ? currentNutrition.avgCalories! - prevNutrition.avgCalories!
        : null,
    avgDailyProteinG: currentNutrition.avgProteinG,
    proteinDeltaG: (currentNutrition.avgProteinG != null &&
            prevNutrition.avgProteinG != null)
        ? currentNutrition.avgProteinG! - prevNutrition.avgProteinG!
        : null,
    weightEntriesCount: currentWeights.length,
    startWeightKg: startWeight,
    endWeightKg: endWeight,
    avgWeightKg: avgWeight,
    weightDeltaKg: weightDelta,
  );
}

({int daysCount, double? avgCalories, double? avgProteinG})
    _dailyNutritionAverages(
  List<FoodLogEntry> foodLogs,
  DateTime start,
  DateTime end,
) {
  final perDayCal = <String, double>{};
  final perDayProt = <String, double>{};
  for (final entry in foodLogs) {
    final dt = entry.loggedAt.toLocal();
    if (dt.isBefore(start) || dt.isAfter(end)) continue;
    perDayCal[entry.day] = (perDayCal[entry.day] ?? 0) + entry.calories;
    perDayProt[entry.day] = (perDayProt[entry.day] ?? 0) + entry.proteinG;
  }
  final days = perDayCal.length;
  if (days == 0) {
    return (daysCount: 0, avgCalories: null, avgProteinG: null);
  }
  final totalCal = perDayCal.values.fold<double>(0, (s, v) => s + v);
  final totalProt = perDayProt.values.fold<double>(0, (s, v) => s + v);
  return (
    daysCount: days,
    avgCalories: totalCal / days,
    avgProteinG: totalProt / days,
  );
}

class _ExerciseAccum {
  _ExerciseAccum({
    required this.exerciseId,
    required this.exerciseName,
  });

  final String exerciseId;
  final String exerciseName;
  int sessionsCount = 0;
  int effectiveSetsCount = 0;
  double volumeKg = 0;
}

/// Persists dismissed monthly report Home popup keys (`YYYY-MM`) locally.
class DismissedMonthlyReportsNotifier extends StateNotifier<Set<String>> {
  DismissedMonthlyReportsNotifier({
    Set<String> initial = const {},
    bool loadFromPrefs = true,
  }) : super(Set<String>.from(initial)) {
    if (loadFromPrefs) {
      Future<void>.microtask(_load);
    }
  }

  static const _prefsKey = 'trazofit_dismissed_monthly_reports_v1';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_prefsKey);
      if (saved != null && mounted) {
        state = {...state, ...saved};
      }
    } catch (_) {}
  }

  Future<void> dismiss(String monthKey) async {
    final next = {...state, monthKey};
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefsKey, next.toList());
    } catch (_) {}
  }
}

final dismissedMonthlyReportsProvider =
    StateNotifierProvider<DismissedMonthlyReportsNotifier, Set<String>>((ref) {
  return DismissedMonthlyReportsNotifier();
});
