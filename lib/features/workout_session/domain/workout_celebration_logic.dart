import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/formatting/app_number_format.dart';
import '../../../core/models/app_models.dart';
import '../../exercises/domain/exercise_records.dart';

/// Fun real-world weight equivalence descriptor for total lifted workout volume.
class VolumeEquivalence {
  const VolumeEquivalence({
    required this.icon,
    required this.labelEs,
    required this.labelEn,
  });

  final IconData icon;
  final String labelEs;
  final String labelEn;

  String label({required bool isEnglish}) => isEnglish ? labelEn : labelEs;
}

/// Returns a fun real-world comparison for [totalVolumeKg].
VolumeEquivalence volumeEquivalenceFor(double totalVolumeKg) {
  if (totalVolumeKg < 500) {
    return const VolumeEquivalence(
      icon: Icons.piano_rounded,
      labelEs: 'un piano de cola',
      labelEn: 'a grand piano',
    );
  }
  if (totalVolumeKg < 1000) {
    return const VolumeEquivalence(
      icon: Icons.two_wheeler_rounded,
      labelEs: 'una moto de gran cilindrada',
      labelEn: 'a heavy touring motorcycle',
    );
  }
  if (totalVolumeKg <= 2500) {
    return const VolumeEquivalence(
      icon: Icons.directions_car_rounded,
      labelEs: 'un coche compacto',
      labelEn: 'a compact car',
    );
  }
  if (totalVolumeKg <= 5000) {
    return const VolumeEquivalence(
      icon: Icons.local_shipping_rounded,
      labelEs: 'una camioneta pickup',
      labelEn: 'a pickup truck',
    );
  }
  if (totalVolumeKg <= 10000) {
    return const VolumeEquivalence(
      icon: Icons.pets_rounded,
      labelEs: 'un elefante africano',
      labelEn: 'an African elephant',
    );
  }
  return const VolumeEquivalence(
    icon: Icons.directions_bus_rounded,
    labelEs: 'un autobús urbano',
    labelEn: 'a city bus',
  );
}

/// Computes deterministic per-session PRs (max 1 PR per category & exercise,
/// strictly excluding warmup sets) compared against [previousSessions].
///
/// Categories:
/// - `weight`: highest working weight (`kg`)
/// - `estimated_1rm`: highest Epley estimated 1RM (`kg`)
/// - `volume`: highest single working set volume (`kg * reps`)
List<PersonalRecord> calculateSessionPersonalRecords(
  WorkoutSession session,
  List<WorkoutSession> previousSessions,
) {
  final workingSets = session.sets
      .where((set) => set.completed && !set.isWarmup && set.reps > 0)
      .toList();
  if (workingSets.isEmpty) {
    return const [];
  }

  // Group working sets by exercise preserving order.
  final grouped = <String, List<WorkoutSetEntry>>{};
  final orderedKeys = <String>[];
  for (final set in workingSets) {
    final key = set.exerciseId.isNotEmpty ? set.exerciseId : set.exerciseName;
    if (!grouped.containsKey(key)) {
      orderedKeys.add(key);
      grouped[key] = [];
    }
    grouped[key]!.add(set);
  }

  final records = <PersonalRecord>[];
  for (final exerciseKey in orderedKeys) {
    final sets = grouped[exerciseKey]!;
    final previousSets = previousSessions
        .where((prev) => prev.id != session.id)
        .expand((prev) => prev.sets)
        .where(
          (item) =>
              item.completed &&
              !item.isWarmup &&
              item.reps > 0 &&
              (item.exerciseId.isNotEmpty
                      ? item.exerciseId
                      : item.exerciseName) ==
                  exerciseKey,
        )
        .toList();

    var prevBestWeight = 0.0;
    var prevBest1Rm = 0.0;
    var prevBestSetVolume = 0.0;
    for (final prev in previousSets) {
      prevBestWeight = max(prevBestWeight, prev.weightKg);
      prevBest1Rm =
          max(prevBest1Rm, estimateOneRepMaxEpley(prev.weightKg, prev.reps));
      prevBestSetVolume = max(prevBestSetVolume, prev.volume);
    }

    WorkoutSetEntry? bestWeightSet;
    WorkoutSetEntry? best1RmSet;
    var best1RmValue = 0.0;
    WorkoutSetEntry? bestVolumeSet;

    for (final set in sets) {
      if (set.weightKg > 0) {
        if (bestWeightSet == null ||
            set.weightKg > bestWeightSet.weightKg ||
            (set.weightKg == bestWeightSet.weightKg &&
                set.reps > bestWeightSet.reps)) {
          bestWeightSet = set;
        }
      }
      final est1Rm = estimateOneRepMaxEpley(set.weightKg, set.reps);
      if (est1Rm > best1RmValue) {
        best1RmValue = est1Rm;
        best1RmSet = set;
      }
      if (set.weightKg > 0 && set.volume > 0) {
        if (bestVolumeSet == null || set.volume > bestVolumeSet.volume) {
          bestVolumeSet = set;
        }
      }
    }

    final displayName = sets.first.exerciseName;
    final exerciseId = sets.first.exerciseId;

    if (bestWeightSet != null && bestWeightSet.weightKg > prevBestWeight) {
      records.add(
        PersonalRecord(
          exerciseId: exerciseId,
          exerciseName: displayName,
          type: 'weight',
          value:
              '${_fmtKg(bestWeightSet.weightKg)} kg × ${bestWeightSet.reps}',
          highlight: 'Mayor peso',
        ),
      );
    }

    if (best1RmSet != null && best1RmValue > prevBest1Rm + 0.05) {
      records.add(
        PersonalRecord(
          exerciseId: exerciseId,
          exerciseName: displayName,
          type: 'estimated_1rm',
          value: '${_fmtKg(best1RmValue)} kg',
          highlight: 'Mejor 1RM estimado',
        ),
      );
    }

    if (bestVolumeSet != null && bestVolumeSet.volume > prevBestSetVolume) {
      records.add(
        PersonalRecord(
          exerciseId: exerciseId,
          exerciseName: displayName,
          type: 'volume',
          value: '${bestVolumeSet.volume.round()} kg',
          highlight: 'Mejor volumen de serie',
        ),
      );
    }
  }

  return records;
}

/// Computes deterministic PRs for [session] against all chronologically earlier
/// sessions inside [allSessions]. Used consistently in History, Summary, and Celebration.
List<PersonalRecord> sessionPersonalRecordsFor(
  WorkoutSession session,
  List<WorkoutSession> allSessions,
) {
  final targetTime = session.completedAt ?? session.startedAt;
  final previous = allSessions.where((other) {
    if (other.id == session.id) return false;
    final otherTime = other.completedAt ?? other.startedAt;
    if (otherTime.isBefore(targetTime)) return true;
    if (otherTime.isAtSameMomentAs(targetTime)) {
      return other.startedAt.isBefore(session.startedAt);
    }
    return false;
  }).toList();

  return calculateSessionPersonalRecords(session, previous);
}

/// Recomputes deterministic PR lists across a list of completed sessions and
/// returns them ordered newest-first.
List<WorkoutSession> recomputeAllSessionPersonalRecords(
  List<WorkoutSession> sessions,
) {
  if (sessions.isEmpty) return const [];
  final chronological = [...sessions]..sort((a, b) {
      final aTime = a.completedAt ?? a.startedAt;
      final bTime = b.completedAt ?? b.startedAt;
      final cmp = aTime.compareTo(bTime);
      return cmp != 0 ? cmp : a.startedAt.compareTo(b.startedAt);
    });

  final accumulated = <WorkoutSession>[];
  for (final session in chronological) {
    final prs = calculateSessionPersonalRecords(session, accumulated);
    accumulated.add(session.copyWith(personalRecords: prs));
  }
  return accumulated.reversed.toList();
}

/// Counts consecutive ISO calendar weeks (Monday–Sunday) with >= 1 workout.
int calculateWeeklyWorkoutStreak(
  List<WorkoutSession> sessions, {
  DateTime? referenceDate,
}) {
  if (sessions.isEmpty) return 0;

  DateTime weekMonday(DateTime dt) {
    final local = dt.toLocal();
    final day = DateTime.utc(local.year, local.month, local.day);
    return day.subtract(Duration(days: day.weekday - 1));
  }

  final trainedWeeks = <DateTime>{};
  for (final session in sessions) {
    trainedWeeks.add(weekMonday(session.completedAt ?? session.startedAt));
  }

  final currentWeek = weekMonday(referenceDate ?? DateTime.now());
  DateTime cursor;
  if (trainedWeeks.contains(currentWeek)) {
    cursor = currentWeek;
  } else {
    final lastWeek = currentWeek.subtract(const Duration(days: 7));
    if (trainedWeeks.contains(lastWeek)) {
      cursor = lastWeek;
    } else {
      return 0;
    }
  }

  var streak = 0;
  while (trainedWeeks.contains(cursor)) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 7));
  }
  return streak;
}

String _fmtKg(double value, {bool isEnglish = false}) {
  return formatCompactLocaleNumber(
    value,
    decimals: 1,
    isEnglish: isEnglish,
  );
}
