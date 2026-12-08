import 'dart:math' as math;

import '../../../core/models/app_models.dart';

/// User training experience bands used by [RoutineGenerator] to calibrate
/// volume, exercise selection, and rest periods alongside [TrainingLevel].
enum TrainingExperience { lessThan6Months, sixTo24Months, moreThan2Years }

/// Available equipment categories selectable in the adapted routine generator.
enum RoutineEquipmentOption {
  bodyweight,
  dumbbells,
  barbell,
  machinesAndCables,
  bandsAndKettlebells,
}

/// Input parameters for generating tailored, editable user routines.
class RoutineGeneratorConfig {
  const RoutineGeneratorConfig({
    required this.daysPerWeek,
    required this.sessionMinutes,
    required this.level,
    required this.experience,
    required this.equipment,
    this.goal = FitnessGoal.recomposition,
  });

  final int daysPerWeek;
  final int sessionMinutes;
  final TrainingLevel level;
  final TrainingExperience experience;
  final Set<RoutineEquipmentOption> equipment;
  final FitnessGoal goal;
}

/// Preview and built [Routine] plus its estimated session duration in minutes.
class GeneratedRoutinePlan {
  const GeneratedRoutinePlan({
    required this.routine,
    required this.estimatedMinutes,
  });

  final Routine routine;
  final int estimatedMinutes;
}

class _SlotBlueprint {
  const _SlotBlueprint({
    required this.group,
    required this.preferredKeywords,
    required this.isCompound,
    this.fallbackGroups = const [],
  });

  final MuscleGroup group;
  final List<String> preferredKeywords;
  final bool isCompound;
  final List<MuscleGroup> fallbackGroups;
}

class _DayBlueprint {
  const _DayBlueprint({
    required this.titleEs,
    required this.titleEn,
    required this.focusEs,
    required this.focusEn,
    required this.slots,
  });

  final String titleEs;
  final String titleEn;
  final String focusEs;
  final String focusEn;
  final List<_SlotBlueprint> slots;
}

/// Generates coherent, editable [Routine] objects backed strictly by real
/// exercises from the app catalog, respecting days/week, session time,
/// level, experience, goal, and available equipment.
abstract final class RoutineGenerator {
  static List<GeneratedRoutinePlan> generate({
    required RoutineGeneratorConfig config,
    required List<Exercise> exercises,
    required String Function() generateId,
    required bool isEnglish,
    DateTime? now,
  }) {
    if (exercises.isEmpty) return const [];

    final days = config.daysPerWeek.clamp(1, 6);
    final sessionMinutes = config.sessionMinutes.clamp(25, 120);
    final selectedEquipment = config.equipment.isEmpty
        ? const {RoutineEquipmentOption.bodyweight}
        : config.equipment;

    final blueprints = _blueprintsFor(days: days, level: config.level);
    final baseWorkingSets = _baseWorkingSets(
      level: config.level,
      experience: config.experience,
      sessionMinutes: sessionMinutes,
    );
    final targetExerciseCount = _targetExercisesPerSession(
      sessionMinutes: sessionMinutes,
      level: config.level,
      daysPerWeek: days,
    );
    final (repsMin, repsMax) = _repRangeForGoal(
      goal: config.goal,
      level: config.level,
      isCompound: true,
    );
    final (accRepsMin, accRepsMax) = _repRangeForGoal(
      goal: config.goal,
      level: config.level,
      isCompound: false,
    );
    final compoundRest = _restSeconds(
      goal: config.goal,
      sessionMinutes: sessionMinutes,
      isCompound: true,
    );
    final accessoryRest = _restSeconds(
      goal: config.goal,
      sessionMinutes: sessionMinutes,
      isCompound: false,
    );

    final usedGlobally = <String>{};
    final createdAt = now ?? DateTime.now();
    final plans = <GeneratedRoutinePlan>[];

    for (final day in blueprints) {
      final usedInDay = <String>{};
      final items = <RoutineExercise>[];
      final activeSlots = day.slots.take(targetExerciseCount).toList();

      for (final slot in activeSlots) {
        final picked = _pickExerciseForSlot(
          exercises: exercises,
          slot: slot,
          selectedEquipment: selectedEquipment,
          level: config.level,
          usedInDay: usedInDay,
          usedGlobally: usedGlobally,
        );
        if (picked == null) continue;

        usedInDay.add(picked.id);
        usedGlobally.add(picked.id);

        final isFirstCompound = items.isEmpty && slot.isCompound;
        final warmupSets = (isFirstCompound ||
                (slot.isCompound && config.level != TrainingLevel.beginner)) &&
            sessionMinutes >= 45
            ? 1
            : 0;
        final workingSets = slot.isCompound
            ? baseWorkingSets
            : math.max(2, baseWorkingSets - (sessionMinutes <= 45 ? 1 : 0));

        items.add(
          RoutineExercise(
            id: generateId(),
            exerciseId: picked.id,
            order: items.length,
            warmupSets: warmupSets,
            workingSets: workingSets,
            targetReps: slot.isCompound ? repsMax : accRepsMax,
            targetRepsMin: slot.isCompound ? repsMin : accRepsMin,
            targetRepsMax: slot.isCompound ? repsMax : accRepsMax,
            restSeconds: slot.isCompound ? compoundRest : accessoryRest,
            notes: '',
          ),
        );
      }

      if (items.isEmpty) continue;
      _fitItemsIntoDurationBudget(items, maxMinutes: sessionMinutes);
      final estimatedMinutes = estimateDurationMinutes(items);
      final title = isEnglish ? day.titleEn : day.titleEs;
      final focus = isEnglish ? day.focusEn : day.focusEs;
      final notes = isEnglish
          ? '$focus · ~$estimatedMinutes min'
          : '$focus · ~$estimatedMinutes min';

      plans.add(
        GeneratedRoutinePlan(
          estimatedMinutes: estimatedMinutes,
          routine: Routine(
            id: generateId(),
            name: title,
            notes: notes,
            isTemplate: false,
            exercises: items,
            updatedAt: createdAt,
          ),
        ),
      );
    }

    return plans;
  }

  /// Estimates session duration in minutes from warmups, working sets, rests,
  /// and transition time between exercises.
  static int estimateDurationMinutes(List<RoutineExercise> items) {
    if (items.isEmpty) return 0;
    var totalSeconds = 0;
    for (final item in items) {
      totalSeconds += 90; // setup & transition
      totalSeconds += item.warmupSets * 75;
      if (item.workingSets > 0) {
        totalSeconds += item.workingSets * 45;
        totalSeconds += math.max(0, item.workingSets - 1) * item.restSeconds;
      }
    }
    return math.max(15, (totalSeconds / 60.0).round());
  }

  /// Checks whether [exercise] is compatible with any option in [selected].
  static bool matchesEquipment(
    Exercise exercise,
    Set<RoutineEquipmentOption> selected,
  ) {
    final normalized = exercise.equipment.toLowerCase().trim();
    if (normalized.isEmpty) {
      return selected.contains(RoutineEquipmentOption.bodyweight);
    }

    if (_isAnyToken(normalized, const [
      'body weight',
      'peso corporal',
      'weighted',
      'con lastre',
      'assisted',
      'asistencia',
      'wheel roller',
      'rueda abdominal',
      'roller',
      'rodillo',
    ])) {
      return selected.contains(RoutineEquipmentOption.bodyweight);
    }

    if (_isAnyToken(normalized, const ['dumbbell', 'mancuerna'])) {
      return selected.contains(RoutineEquipmentOption.dumbbells);
    }

    if (_isAnyToken(normalized, const [
      'barbell',
      'barra',
      'ez barbell',
      'olympic barbell',
      'trap bar',
    ])) {
      return selected.contains(RoutineEquipmentOption.barbell);
    }

    if (_isAnyToken(normalized, const [
      'cable',
      'polea',
      'machine',
      'máquina',
      'smith',
      'sled',
      'trineo',
      'rope',
      'cuerda',
      'ergometer',
      'ergómetro',
      'bike',
      'bicicleta',
      'elliptical',
      'stepmill',
      'skierg',
    ])) {
      return selected.contains(RoutineEquipmentOption.machinesAndCables);
    }

    if (_isAnyToken(normalized, const [
      'band',
      'banda',
      'kettlebell',
      'medicine ball',
      'balón',
      'bosu',
      'stability ball',
      'fitball',
      'hammer',
      'martillo',
      'tire',
      'neumático',
    ])) {
      return selected.contains(RoutineEquipmentOption.bandsAndKettlebells);
    }

    return selected.contains(RoutineEquipmentOption.machinesAndCables);
  }

  static bool _isAnyToken(String value, List<String> tokens) {
    return tokens.any(value.contains);
  }

  static void _fitItemsIntoDurationBudget(
    List<RoutineExercise> items, {
    required int maxMinutes,
  }) {
    var safety = 0;
    while (estimateDurationMinutes(items) > maxMinutes + 4 && safety < 24) {
      safety++;
      var reduced = false;
      for (var i = items.length - 1; i >= 0; i--) {
        if (items[i].workingSets > 2) {
          items[i] = items[i].copyWith(workingSets: items[i].workingSets - 1);
          reduced = true;
          break;
        }
      }
      if (!reduced) {
        if (items.length > 3) {
          items.removeLast();
        } else {
          break;
        }
      }
    }
  }

  static int _targetExercisesPerSession({
    required int sessionMinutes,
    required TrainingLevel level,
    required int daysPerWeek,
  }) {
    final base = switch (sessionMinutes) {
      <= 35 => 4,
      <= 50 => 5,
      <= 65 => 6,
      <= 80 => 7,
      _ => 8,
    };
    if (daysPerWeek == 2 && sessionMinutes >= 55) {
      return math.min(6, base);
    }
    if (level == TrainingLevel.beginner && sessionMinutes <= 60) {
      return math.min(5, base);
    }
    return base;
  }

  static int _baseWorkingSets({
    required TrainingLevel level,
    required TrainingExperience experience,
    required int sessionMinutes,
  }) {
    var sets = switch (level) {
      TrainingLevel.beginner => 3,
      TrainingLevel.intermediate => 3,
      TrainingLevel.advanced => 4,
    };
    if (experience == TrainingExperience.moreThan2Years &&
        sessionMinutes >= 60 &&
        sets < 4) {
      sets = 4;
    }
    if (experience == TrainingExperience.lessThan6Months &&
        sessionMinutes <= 45) {
      sets = 2;
    }
    if (sessionMinutes <= 35) {
      sets = 2;
    }
    return sets.clamp(2, 5);
  }

  static (int, int) _repRangeForGoal({
    required FitnessGoal goal,
    required TrainingLevel level,
    required bool isCompound,
  }) {
    if (isCompound) {
      return switch (goal) {
        FitnessGoal.bulk =>
          level == TrainingLevel.advanced ? (6, 8) : (6, 10),
        FitnessGoal.fatLoss || FitnessGoal.bikini => (8, 12),
        FitnessGoal.maintenance || FitnessGoal.recomposition => (8, 10),
      };
    }
    return switch (goal) {
      FitnessGoal.bulk => (10, 12),
      FitnessGoal.fatLoss || FitnessGoal.bikini => (12, 15),
      FitnessGoal.maintenance || FitnessGoal.recomposition => (10, 14),
    };
  }

  static int _restSeconds({
    required FitnessGoal goal,
    required int sessionMinutes,
    required bool isCompound,
  }) {
    if (sessionMinutes <= 40) {
      return isCompound ? 90 : 60;
    }
    if (isCompound) {
      return goal == FitnessGoal.bulk ? 120 : 90;
    }
    return 60;
  }

  static Exercise? _pickExerciseForSlot({
    required List<Exercise> exercises,
    required _SlotBlueprint slot,
    required Set<RoutineEquipmentOption> selectedEquipment,
    required TrainingLevel level,
    required Set<String> usedInDay,
    required Set<String> usedGlobally,
  }) {
    final unusedDay = exercises.where((e) => !usedInDay.contains(e.id)).toList();
    if (unusedDay.isEmpty) return null;

    final equipmentPool = unusedDay
        .where((e) => matchesEquipment(e, selectedEquipment))
        .toList();
    final pool = equipmentPool.isNotEmpty
        ? equipmentPool
        : unusedDay
            .where(
              (e) =>
                  matchesEquipment(e, const {RoutineEquipmentOption.bodyweight}),
            )
            .toList();
    final candidates = pool.isNotEmpty ? pool : unusedDay;

    Exercise? best;
    var bestScore = -999999;
    for (final ex in candidates) {
      var score = 0;

      if (ex.muscleGroup == slot.group) {
        score += 240;
      } else if (slot.fallbackGroups.contains(ex.muscleGroup)) {
        score += 130;
      }

      final haystack =
          '${ex.name} ${ex.nameForLanguage('es')} ${ex.target} ${ex.primaryMuscles.join(' ')}'
              .toLowerCase();
      for (var i = 0; i < slot.preferredKeywords.length; i++) {
        final kw = slot.preferredKeywords[i];
        if (haystack.contains(kw)) {
          score += 90 - (i * 4);
        }
      }

      if (ex.type == ExerciseType.cardio || ex.type == ExerciseType.mobility) {
        score -= 120;
      }

      final diff = ex.difficulty.toLowerCase();
      if (level == TrainingLevel.beginner && diff.contains('avanzado')) {
        score -= 50;
      } else if (level == TrainingLevel.advanced && diff.contains('avanzado')) {
        score += 20;
      }

      if (!usedGlobally.contains(ex.id)) {
        score += 45;
      }

      if (score > bestScore) {
        bestScore = score;
        best = ex;
      }
    }
    return best;
  }

  static List<_DayBlueprint> _blueprintsFor({
    required int days,
    required TrainingLevel level,
  }) {
    const fullBodyA = _DayBlueprint(
      titleEs: 'Full Body A',
      titleEn: 'Full Body A',
      focusEs: 'Cuerpo completo · Empuje + Pierna',
      focusEn: 'Full body · Push + Squat focus',
      slots: [
        _SlotBlueprint(
          group: MuscleGroup.legs,
          preferredKeywords: ['squat', 'sentadilla', 'leg press', 'prensa', 'lunge'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.chest,
          preferredKeywords: ['bench press', 'press de banca', 'chest press', 'push-up', 'flexion'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.back,
          preferredKeywords: ['bent over row', 'row', 'remo'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.shoulders,
          preferredKeywords: ['shoulder press', 'overhead press', 'press militar', 'lateral raise'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.biceps,
          fallbackGroups: [MuscleGroup.arms],
          preferredKeywords: ['curl', 'biceps'],
          isCompound: false,
        ),
        _SlotBlueprint(
          group: MuscleGroup.core,
          preferredKeywords: ['plank', 'plancha', 'crunch', 'leg raise', 'ab'],
          isCompound: false,
        ),
      ],
    );

    const fullBodyB = _DayBlueprint(
      titleEs: 'Full Body B',
      titleEn: 'Full Body B',
      focusEs: 'Cuerpo completo · Bisagra + Tirón',
      focusEn: 'Full body · Hinge + Pull focus',
      slots: [
        _SlotBlueprint(
          group: MuscleGroup.legs,
          preferredKeywords: ['romanian deadlift', 'deadlift', 'peso muerto', 'hip thrust', 'leg curl'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.back,
          preferredKeywords: ['pulldown', 'pull-up', 'dominada', 'jalón', 'chin-up'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.chest,
          preferredKeywords: ['incline', 'inclinado', 'fly', 'apertura', 'dip', 'fondo'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.legs,
          fallbackGroups: [MuscleGroup.calves],
          preferredKeywords: ['split squat', 'lunge', 'zancada', 'leg extension', 'calf raise'],
          isCompound: false,
        ),
        _SlotBlueprint(
          group: MuscleGroup.triceps,
          fallbackGroups: [MuscleGroup.arms],
          preferredKeywords: ['triceps', 'pushdown', 'extension', 'extensión'],
          isCompound: false,
        ),
        _SlotBlueprint(
          group: MuscleGroup.shoulders,
          preferredKeywords: ['lateral raise', 'elevaciones', 'rear delt', 'face pull'],
          isCompound: false,
        ),
      ],
    );

    const fullBodyC = _DayBlueprint(
      titleEs: 'Full Body C',
      titleEn: 'Full Body C',
      focusEs: 'Cuerpo completo · Equilibrio y control',
      focusEn: 'Full body · Balance & hypertrophy',
      slots: [
        _SlotBlueprint(
          group: MuscleGroup.legs,
          preferredKeywords: ['lunge', 'zancada', 'leg press', 'bulgarian', 'step-up'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.shoulders,
          preferredKeywords: ['overhead press', 'arnold', 'shoulder press'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.back,
          preferredKeywords: ['seated row', 'cable row', 'one arm row', 'remo'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.chest,
          preferredKeywords: ['dumbbell press', 'fly', 'apertura', 'push-up'],
          isCompound: false,
        ),
        _SlotBlueprint(
          group: MuscleGroup.calves,
          fallbackGroups: [MuscleGroup.legs],
          preferredKeywords: ['calf', 'gemelo'],
          isCompound: false,
        ),
        _SlotBlueprint(
          group: MuscleGroup.core,
          preferredKeywords: ['crunch', 'twist', 'plank', 'plancha'],
          isCompound: false,
        ),
      ],
    );

    const upperA = _DayBlueprint(
      titleEs: 'Torso A',
      titleEn: 'Upper A',
      focusEs: 'Pecho, espalda, hombro y brazos',
      focusEn: 'Chest, back, shoulders & arms',
      slots: [
        _SlotBlueprint(
          group: MuscleGroup.chest,
          preferredKeywords: ['bench press', 'press de banca', 'chest press', 'push-up'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.back,
          preferredKeywords: ['bent over row', 'row', 'remo'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.shoulders,
          preferredKeywords: ['overhead press', 'shoulder press', 'press militar'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.back,
          preferredKeywords: ['pulldown', 'pull-up', 'dominada', 'jalón'],
          isCompound: false,
        ),
        _SlotBlueprint(
          group: MuscleGroup.biceps,
          fallbackGroups: [MuscleGroup.arms],
          preferredKeywords: ['curl', 'biceps'],
          isCompound: false,
        ),
        _SlotBlueprint(
          group: MuscleGroup.triceps,
          fallbackGroups: [MuscleGroup.arms],
          preferredKeywords: ['triceps', 'pushdown', 'extension'],
          isCompound: false,
        ),
      ],
    );

    const lowerA = _DayBlueprint(
      titleEs: 'Pierna A',
      titleEn: 'Lower A',
      focusEs: 'Cuádriceps, femoral, glúteo y gemelo',
      focusEn: 'Quads, hamstrings, glutes & calves',
      slots: [
        _SlotBlueprint(
          group: MuscleGroup.legs,
          preferredKeywords: ['squat', 'sentadilla', 'leg press'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.legs,
          preferredKeywords: ['romanian deadlift', 'peso muerto rumano', 'leg curl'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.legs,
          preferredKeywords: ['lunge', 'zancada', 'split squat', 'leg extension'],
          isCompound: false,
        ),
        _SlotBlueprint(
          group: MuscleGroup.calves,
          fallbackGroups: [MuscleGroup.legs],
          preferredKeywords: ['calf raise', 'gemelo'],
          isCompound: false,
        ),
        _SlotBlueprint(
          group: MuscleGroup.core,
          preferredKeywords: ['plank', 'plancha', 'leg raise', 'crunch'],
          isCompound: false,
        ),
      ],
    );

    const push = _DayBlueprint(
      titleEs: 'Empuje',
      titleEn: 'Push',
      focusEs: 'Pecho, hombro y tríceps',
      focusEn: 'Chest, shoulders & triceps',
      slots: [
        _SlotBlueprint(
          group: MuscleGroup.chest,
          preferredKeywords: ['bench press', 'press de banca', 'push-up'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.chest,
          preferredKeywords: ['incline', 'inclinado', 'fly'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.shoulders,
          preferredKeywords: ['shoulder press', 'overhead press', 'press militar'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.shoulders,
          preferredKeywords: ['lateral raise', 'elevaciones laterales'],
          isCompound: false,
        ),
        _SlotBlueprint(
          group: MuscleGroup.triceps,
          fallbackGroups: [MuscleGroup.arms],
          preferredKeywords: ['triceps', 'pushdown', 'extension'],
          isCompound: false,
        ),
        _SlotBlueprint(
          group: MuscleGroup.core,
          preferredKeywords: ['crunch', 'plank', 'plancha'],
          isCompound: false,
        ),
      ],
    );

    const pull = _DayBlueprint(
      titleEs: 'Tirón',
      titleEn: 'Pull',
      focusEs: 'Espalda, deltoides posterior y bíceps',
      focusEn: 'Back, rear delts & biceps',
      slots: [
        _SlotBlueprint(
          group: MuscleGroup.back,
          preferredKeywords: ['bent over row', 'row', 'remo'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.back,
          preferredKeywords: ['pulldown', 'pull-up', 'dominada', 'jalón'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.back,
          preferredKeywords: ['seated row', 'cable row', 'shrug'],
          isCompound: false,
        ),
        _SlotBlueprint(
          group: MuscleGroup.shoulders,
          preferredKeywords: ['rear', 'face pull', 'reverse fly'],
          isCompound: false,
        ),
        _SlotBlueprint(
          group: MuscleGroup.biceps,
          fallbackGroups: [MuscleGroup.arms],
          preferredKeywords: ['curl', 'biceps'],
          isCompound: false,
        ),
        _SlotBlueprint(
          group: MuscleGroup.core,
          preferredKeywords: ['leg raise', 'plank', 'crunch'],
          isCompound: false,
        ),
      ],
    );

    const upperB = _DayBlueprint(
      titleEs: 'Torso B',
      titleEn: 'Upper B',
      focusEs: 'Tirón vertical, pecho inclinado y brazos',
      focusEn: 'Vertical pull, upper chest & arms',
      slots: [
        _SlotBlueprint(
          group: MuscleGroup.back,
          preferredKeywords: ['pulldown', 'pull-up', 'dominada', 'jalón'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.chest,
          preferredKeywords: ['incline', 'inclinado', 'dumbbell press', 'fly'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.back,
          preferredKeywords: ['seated row', 'cable row', 'one arm row', 'remo'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.shoulders,
          preferredKeywords: ['lateral raise', 'elevaciones', 'rear delt'],
          isCompound: false,
        ),
        _SlotBlueprint(
          group: MuscleGroup.triceps,
          fallbackGroups: [MuscleGroup.arms],
          preferredKeywords: ['triceps', 'extension', 'pushdown'],
          isCompound: false,
        ),
        _SlotBlueprint(
          group: MuscleGroup.biceps,
          fallbackGroups: [MuscleGroup.arms],
          preferredKeywords: ['curl', 'biceps'],
          isCompound: false,
        ),
      ],
    );

    const lowerB = _DayBlueprint(
      titleEs: 'Pierna B',
      titleEn: 'Lower B',
      focusEs: 'Cadena posterior, zancadas y gemelo',
      focusEn: 'Posterior chain, unilateral legs & calves',
      slots: [
        _SlotBlueprint(
          group: MuscleGroup.legs,
          preferredKeywords: ['deadlift', 'peso muerto', 'hip thrust'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.legs,
          preferredKeywords: ['lunge', 'split squat', 'zancada'],
          isCompound: true,
        ),
        _SlotBlueprint(
          group: MuscleGroup.legs,
          preferredKeywords: ['leg curl', 'leg extension'],
          isCompound: false,
        ),
        _SlotBlueprint(
          group: MuscleGroup.calves,
          fallbackGroups: [MuscleGroup.legs],
          preferredKeywords: ['calf', 'gemelo'],
          isCompound: false,
        ),
        _SlotBlueprint(
          group: MuscleGroup.core,
          preferredKeywords: ['plank', 'crunch', 'twist'],
          isCompound: false,
        ),
      ],
    );

    return switch (days) {
      1 => [fullBodyA],
      2 => [fullBodyA, fullBodyB],
      3 =>
        level == TrainingLevel.beginner
            ? [fullBodyA, fullBodyB, fullBodyC]
            : [push, pull, lowerA],
      4 => [upperA, lowerA, upperB, lowerB],
      5 => [upperA, lowerA, push, pull, lowerB],
      _ => [
          push,
          pull,
          lowerA,
          _DayBlueprint(
            titleEs: 'Empuje B',
            titleEn: 'Push B',
            focusEs: 'Hombro, pecho inclinado y tríceps',
            focusEn: 'Shoulders, upper chest & triceps',
            slots: push.slots,
          ),
          _DayBlueprint(
            titleEs: 'Tirón B',
            titleEn: 'Pull B',
            focusEs: 'Amplitud dorsal, remos y bíceps',
            focusEn: 'Lat width, rows & biceps',
            slots: pull.slots,
          ),
          lowerB,
        ],
    };
  }
}
