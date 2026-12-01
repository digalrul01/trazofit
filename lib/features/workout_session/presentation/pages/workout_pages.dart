import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../../shared/widgets/exercise_media_image.dart';
import '../../../home/presentation/controllers/app_controller.dart';

class StartWorkoutPage extends ConsumerStatefulWidget {
  const StartWorkoutPage({super.key, required this.routineId});

  final String routineId;

  @override
  ConsumerState<StartWorkoutPage> createState() => _StartWorkoutPageState();
}

class _StartWorkoutPageState extends ConsumerState<StartWorkoutPage> {
  bool _started = false;

  @override
  Widget build(BuildContext context) {
    if (!_started) {
      _started = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final session = await ref
            .read(trazofitControllerProvider.notifier)
            .startWorkout(widget.routineId);
        if (!context.mounted) {
          return;
        }
        if (session == null) {
          context.go(AppRoutes.routines);
        } else {
          context.go(AppRoutes.activeWorkout);
        }
      });
    }

    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

class ActiveWorkoutPage extends ConsumerStatefulWidget {
  const ActiveWorkoutPage({super.key});

  @override
  ConsumerState<ActiveWorkoutPage> createState() => _ActiveWorkoutPageState();
}

class _ActiveWorkoutPageState extends ConsumerState<ActiveWorkoutPage> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final session = state.activeSession;
    final rest = ref.watch(restTimerProvider);

    if (session == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Entrenamiento')),
        body: EmptyState(
          title: 'No hay entrenamiento activo',
          message: 'Inicia una rutina para registrar tus series.',
          action: FilledButton(
            onPressed: () => context.go(AppRoutes.routines),
            child: const Text('Ir a rutinas'),
          ),
        ),
      );
    }

    final exerciseIds = <String>[];
    for (final set in session.sets) {
      if (!exerciseIds.contains(set.exerciseId)) {
        exerciseIds.add(set.exerciseId);
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down),
          onPressed: () => context.go(AppRoutes.routines),
        ),
        title: Text(session.routineName),
        actions: [
          TextButton(
            onPressed: () => _finishWorkout(context),
            child: Text(context.tr.finishAction),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: _WorkoutHero(session: session),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                itemCount: exerciseIds.length,
                itemBuilder: (context, index) {
                  final exerciseId = exerciseIds[index];
                  final sets = session.sets
                      .where((set) => set.exerciseId == exerciseId)
                      .toList();
                  final exercise = controller.exerciseById(exerciseId);
                  if (exercise == null) {
                    return const SizedBox.shrink();
                  }
                  return _ExerciseBlock(
                    key: ValueKey(exerciseId),
                    exercise: exercise,
                    sets: sets,
                  );
                },
              ),
            ),
            if (rest.active) _RestBar(rest: rest),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _finishWorkout(context),
              icon: const Icon(Icons.check_circle_outline),
              label: Text(context.tr.finishWorkoutBtn),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _finishWorkout(BuildContext context) async {
    final session = ref.read(trazofitControllerProvider).activeSession;
    if (session == null) {
      return;
    }
    if (session.completedSets == 0) {
      final tr = context.tr;
      final discard = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(tr.emptySessionTitle),
          content: Text(tr.emptySessionMsg),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(tr.keepTraining),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(tr.discardSession),
            ),
          ],
        ),
      );
      if (discard == true) {
        await ref.read(trazofitControllerProvider.notifier).discardWorkout();
        ref.read(restTimerProvider.notifier).skip();
        if (context.mounted) {
          context.go(AppRoutes.routines);
        }
      }
      return;
    }

    ref.read(restTimerProvider.notifier).skip();
    if (!context.mounted) {
      return;
    }
    context.push('/workout/summary/active');
  }
}

class _WorkoutHero extends StatelessWidget {
  const _WorkoutHero({required this.session});

  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.textPrimary,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.12),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const PepeMark(size: 58, asset: 'assets/images/Pepe_flex.png'),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Entrenamiento activo',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatDuration(session.elapsed)} · ${session.totalVolume.round()} kg',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _WorkoutHeroStat(
                  label: 'Progreso',
                  value: '${session.completedSets}/${session.totalSets}',
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _WorkoutHeroStat(
                  label: 'Ejercicios',
                  value: '${session.sets.map((set) => set.exerciseId).toSet().length}',
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _WorkoutHeroStat(
                  label: 'Series',
                  value: '${session.completedSets}',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: session.progress,
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkoutHeroStat extends StatelessWidget {
  const _WorkoutHeroStat({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseBlock extends ConsumerWidget {
  const _ExerciseBlock({
    super.key,
    required this.exercise,
    required this.sets,
  });

  final Exercise exercise;
  final List<WorkoutSetEntry> sets;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final first = sets.first;
    final language = ref.watch(trazofitControllerProvider).profile?.exerciseLanguage.code ??
        'es';
    final last = ref
        .read(trazofitControllerProvider.notifier)
        .lastCompletedSetForExercise(exercise.id);

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _ExerciseThumb(exercise: exercise),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exercise.nameForLanguage(language),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${exercise.muscleGroup.label} · Descanso ${_formatRest(first.restSeconds)}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Ver técnica',
                  onPressed: () => _showExerciseDetails(context, language),
                  icon: const Icon(Icons.info_outline),
                ),
              ],
            ),
            if (last != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Último rendimiento: ${last.weightKg.toStringAsFixed(1)} kg x ${last.reps}',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  SizedBox(width: 34, child: Text('SET')),
                  Expanded(child: Text('KG')),
                  SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text('REPS')),
                  SizedBox(width: 54),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ...sets.map((set) => _SetRow(key: ValueKey(set.id), set: set)),
          ],
        ),
      ),
    );
  }

  Future<void> _showExerciseDetails(
    BuildContext context,
    String language,
  ) async {
    final instructions = exercise.instructionsForLanguage(language);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            child: ListView(
              shrinkWrap: true,
              children: [
                Row(
                  children: [
                    _ExerciseThumb(exercise: exercise, size: 64),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            exercise.nameForLanguage(language),
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            exercise.description,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                _DetailSection(
                  title: 'Músculos principales',
                  bullets: exercise.primaryMuscles,
                ),
                _DetailSection(
                  title: 'Músculos secundarios',
                  bullets: exercise.secondaryMuscles,
                ),
                _DetailSection(
                  title: 'Técnica básica',
                  bullets: instructions,
                ),
                _DetailSection(
                  title: 'Errores comunes',
                  bullets: exercise.commonMistakes,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SetRow extends ConsumerStatefulWidget {
  const _SetRow({super.key, required this.set});

  final WorkoutSetEntry set;

  @override
  ConsumerState<_SetRow> createState() => _SetRowState();
}

class _SetRowState extends ConsumerState<_SetRow> {
  late final TextEditingController _weightController;
  late final TextEditingController _repsController;

  @override
  void initState() {
    super.initState();
    _weightController = TextEditingController(
      text: widget.set.weightKg == 0 ? '' : widget.set.weightKg.toStringAsFixed(1),
    );
    _repsController = TextEditingController(
      text: widget.set.reps == 0 ? '' : '${widget.set.reps}',
    );
  }

  @override
  void didUpdateWidget(covariant _SetRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.set.weightKg != widget.set.weightKg &&
        !_weightController.selection.isValid) {
      _weightController.text =
          widget.set.weightKg == 0 ? '' : widget.set.weightKg.toStringAsFixed(1);
    }
    if (oldWidget.set.reps != widget.set.reps && !_repsController.selection.isValid) {
      _repsController.text = widget.set.reps == 0 ? '' : '${widget.set.reps}';
    }
  }

  @override
  void dispose() {
    _weightController.dispose();
    _repsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final set = widget.set;
    final rowColor = set.completed
        ? AppColors.success.withValues(alpha: 0.10)
        : AppColors.surface;
    final borderColor = set.completed
        ? AppColors.success.withValues(alpha: 0.26)
        : AppColors.border;

    final controller = ref.read(trazofitControllerProvider.notifier);
    final previous =
        controller.getPreviousExerciseSet(set.exerciseId, set.setNumber);

    String? previousText;
    Widget? progressionBadge;

    if (previous != null) {
      final prevWeightStr =
          previous.weightKg.truncateToDouble() == previous.weightKg
              ? previous.weightKg.toStringAsFixed(0)
              : previous.weightKg.toStringAsFixed(1);
      previousText = 'Anterior: $prevWeightStr kg × ${previous.reps}';

      final currentWeight = set.weightKg;
      final currentReps = set.reps;
      final currentVolume = currentWeight * currentReps;
      final prevVolume = previous.volume;

      if (currentWeight > 0 && currentReps > 0) {
        if (currentWeight > previous.weightKg) {
          final diff = currentWeight - previous.weightKg;
          final diffStr = diff.truncateToDouble() == diff
              ? diff.toStringAsFixed(0)
              : diff.toStringAsFixed(1);
          progressionBadge = _ProgressionBadge(
            label: '▲ +$diffStr kg',
            color: AppColors.success,
          );
        } else if (currentWeight == previous.weightKg &&
            currentReps > previous.reps) {
          final diff = currentReps - previous.reps;
          progressionBadge = _ProgressionBadge(
            label: '▲ +$diff reps',
            color: AppColors.success,
          );
        } else if (currentVolume > prevVolume) {
          progressionBadge = const _ProgressionBadge(
            label: '▲ +Volumen',
            color: AppColors.success,
          );
        }
      }
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: rowColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (previousText != null)
            Padding(
              padding: const EdgeInsets.only(left: 34, bottom: 4),
              child: Row(
                children: [
                  Text(
                    previousText,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (progressionBadge != null) ...[
                    const SizedBox(width: AppSpacing.xs),
                    progressionBadge,
                  ],
                ],
              ),
            ),
          Row(
            children: [
              SizedBox(
                width: 34,
                child: Text(
                  set.isWarmup ? 'C${set.setNumber}' : '${set.setNumber}',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: set.completed
                        ? AppColors.success
                        : AppColors.textPrimary,
                  ),
                ),
              ),
              Expanded(
                child: TextField(
                  controller: _weightController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'kg',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  onChanged: (value) => ref
                      .read(trazofitControllerProvider.notifier)
                      .updateWorkoutSet(
                        setId: set.id,
                        weightKg:
                            double.tryParse(value.replaceAll(',', '.')) ?? 0,
                      ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TextField(
                  controller: _repsController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'reps',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  onChanged: (value) => ref
                      .read(trazofitControllerProvider.notifier)
                      .updateWorkoutSet(
                        setId: set.id,
                        reps: int.tryParse(value) ?? 0,
                      ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor:
                      set.completed ? AppColors.success : AppColors.primary,
                ),
                onPressed: () async {
                  await HapticFeedback.selectionClick();
                  final rest = await ref
                      .read(trazofitControllerProvider.notifier)
                      .toggleSetCompleted(set.id);
                  if (rest != null) {
                    ref.read(restTimerProvider.notifier).start(rest);
                  }
                },
                icon: Icon(
                  set.completed ? Icons.check : Icons.check_circle_outline,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgressionBadge extends StatelessWidget {
  const _ProgressionBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _RestBar extends ConsumerWidget {
  const _RestBar({required this.rest});

  final RestTimerState rest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(restTimerProvider.notifier);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: const BoxDecoration(color: AppColors.textPrimary),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            const PepeMark(size: 42),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    rest.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  LinearProgressIndicator(
                    value: rest.progress,
                    backgroundColor: Colors.white.withValues(alpha: 0.12),
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: rest.running ? controller.pause : controller.resume,
              color: Colors.white,
              icon: Icon(rest.running ? Icons.pause : Icons.play_arrow),
            ),
            IconButton(
              onPressed: controller.reset,
              color: Colors.white,
              icon: const Icon(Icons.replay),
            ),
            IconButton(
              onPressed: controller.skip,
              color: Colors.white,
              icon: const Icon(Icons.skip_next),
            ),
          ],
        ),
      ),
    );
  }
}

class WorkoutSummaryMetrics {
  const WorkoutSummaryMetrics({
    required this.totalVolumeKg,
    required this.completedSetsCount,
    required this.exercisesCount,
    required this.exercises,
  });

  final double totalVolumeKg;
  final int completedSetsCount;
  final int exercisesCount;
  final List<ExerciseBreakdownItem> exercises;
}

class ExerciseBreakdownItem {
  const ExerciseBreakdownItem({
    required this.exerciseId,
    required this.exerciseName,
    required this.completedSets,
    required this.totalVolumeKg,
    required this.bestSet,
  });

  final String exerciseId;
  final String exerciseName;
  final int completedSets;
  final double totalVolumeKg;
  final WorkoutSetEntry bestSet;
}

/// Calcula volumen total, series completadas, ejercicios y mejor serie por ejercicio.
WorkoutSummaryMetrics computeWorkoutSummaryMetrics(WorkoutSession session) {
  final completedSets = session.sets.where((item) => item.completed).toList();
  final totalVolume = completedSets.fold<double>(
    0,
    (sum, item) => sum + item.volume,
  );

  final grouped = <String, List<WorkoutSetEntry>>{};
  final orderedKeys = <String>[];
  for (final set in completedSets) {
    final key = set.exerciseId.isNotEmpty ? set.exerciseId : set.exerciseName;
    if (!grouped.containsKey(key)) {
      orderedKeys.add(key);
      grouped[key] = [];
    }
    grouped[key]!.add(set);
  }

  final items = orderedKeys.map((key) {
    final sets = grouped[key]!;
    final bestSet = sets.reduce((best, current) {
      if (current.weightKg > best.weightKg) return current;
      if (current.weightKg == best.weightKg && current.reps > best.reps) {
        return current;
      }
      return best;
    });
    final exerciseVolume = sets.fold<double>(0, (sum, s) => sum + s.volume);
    return ExerciseBreakdownItem(
      exerciseId: sets.first.exerciseId,
      exerciseName: sets.first.exerciseName,
      completedSets: sets.length,
      totalVolumeKg: exerciseVolume,
      bestSet: bestSet,
    );
  }).toList();

  return WorkoutSummaryMetrics(
    totalVolumeKg: totalVolume,
    completedSetsCount: completedSets.length,
    exercisesCount: items.length,
    exercises: items,
  );
}

String formatSummaryVolume(double volumeKg, {bool isEnglish = false}) {
  final rounded = volumeKg.round();
  final str = rounded.toString();
  final sep = isEnglish ? ',' : '.';
  final buffer = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    final posFromRight = str.length - i;
    if (i > 0 && posFromRight % 3 == 0) {
      buffer.write(sep);
    }
    buffer.write(str[i]);
  }
  return '${buffer.toString()} kg';
}

String formatSummaryDuration(Duration duration) {
  if (duration.inSeconds < 60) {
    return '< 1 min';
  }
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  if (hours == 0) {
    return '$minutes min';
  }
  if (minutes == 0) {
    return '$hours h';
  }
  return '$hours h $minutes min';
}

String formatExerciseBestSet(ExerciseBreakdownItem item) {
  final reps = item.bestSet.reps;
  final weight = item.bestSet.weightKg;
  if (weight <= 0) {
    return '${item.completedSets}×$reps';
  }
  final weightStr = weight == weight.roundToDouble()
      ? '${weight.round()}'
      : weight.toStringAsFixed(1);
  return '${item.completedSets}×$reps ($weightStr kg)';
}

class WorkoutSummaryPage extends ConsumerStatefulWidget {
  const WorkoutSummaryPage({super.key, required this.sessionId});

  final String sessionId;

  @override
  ConsumerState<WorkoutSummaryPage> createState() => _WorkoutSummaryPageState();
}

class _WorkoutSummaryPageState extends ConsumerState<WorkoutSummaryPage> {
  final _picker = ImagePicker();
  late final TextEditingController _commentController;
  late final DateTime _frozenEndAt;
  String _photoPath = '';
  bool _isSaving = false;

  bool get _isPendingSave => widget.sessionId == 'active';

  @override
  void initState() {
    super.initState();
    _frozenEndAt = DateTime.now();
    final state = ref.read(trazofitControllerProvider);
    final session = _isPendingSave
        ? state.activeSession
        : state.completedSessions
            .where((item) => item.id == widget.sessionId)
            .firstOrNull;
    _commentController = TextEditingController(text: session?.comment ?? '');
    _photoPath = session?.photoPath ?? '';
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final tr = context.tr;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final language = state.profile?.exerciseLanguage.code ?? 'es';

    final session = _isPendingSave
        ? state.activeSession
        : state.completedSessions
            .where((item) => item.id == widget.sessionId)
            .firstOrNull;

    if (session == null) {
      return Scaffold(
        appBar: AppBar(title: Text(tr.workoutSummaryTitle)),
        body: EmptyState(
          title: tr.workoutNotFoundTitle,
          message: tr.workoutNotFoundMsg,
        ),
      );
    }

    final elapsed = session.completedAt != null
        ? session.completedAt!.difference(session.startedAt)
        : _frozenEndAt.difference(session.startedAt);
    final metrics = computeWorkoutSummaryMetrics(session);
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final cardBorder = isDark ? AppColors.darkBorder : const Color(0xFFE2E8F0);
    final accentColor = isDark ? AppColors.primary : AppColors.primaryDark;
    final dateText =
        '${session.startedAt.day.toString().padLeft(2, '0')}/${session.startedAt.month.toString().padLeft(2, '0')}/${session.startedAt.year}';

    return Scaffold(
      appBar: AppBar(
        title: Text(tr.workoutSummaryTitle),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: [
            // 1. Cabecera celebratoria limpia
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: isDark ? 0.3 : 0.45),
                  width: 1,
                ),
                boxShadow: isDark
                    ? []
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: isDark ? 0.16 : 0.22),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.emoji_events_rounded,
                          size: 15,
                          color: accentColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          tr.workoutCompletedBadge,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: accentColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    session.routineName,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 14,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            dateText,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [FontFeature.tabularFigures()],
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            size: 15,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            formatSummaryDuration(elapsed),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [FontFeature.tabularFigures()],
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // 2. Bloque de métricas clave (3 tarjetas compactas en Row)
            Row(
              children: [
                Expanded(
                  child: _SummaryKeyMetricCard(
                    label: tr.totalVolumeLabel,
                    value: formatSummaryVolume(
                      metrics.totalVolumeKg,
                      isEnglish: tr.isEnglish,
                    ),
                    icon: const Icon(
                      Icons.fitness_center_rounded,
                      size: 16,
                      color: Color(0xFFF97316),
                    ),
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryKeyMetricCard(
                    label: tr.completedSetsLabel,
                    value: '${metrics.completedSetsCount} ${tr.setsUnit}',
                    icon: const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 16,
                      color: Color(0xFF22C55E),
                    ),
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryKeyMetricCard(
                    label: tr.exercisesCountLabel,
                    value: '${metrics.exercisesCount} ${tr.exUnit}',
                    icon: const Icon(
                      Icons.view_list_rounded,
                      size: 16,
                      color: Color(0xFF38BDF8),
                    ),
                    isDark: isDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // 3. Desglose rápido por ejercicio
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cardBorder, width: 1),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr.exercisesBreakdown,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...metrics.exercises.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final item = entry.value;
                    final localizedName = controller
                            .exerciseById(item.exerciseId)
                            ?.nameForLanguage(language) ??
                        item.exerciseName;
                    final bestSetLabel = formatExerciseBestSet(item);
                    return Column(
                      children: [
                        if (idx > 0)
                          Divider(
                            color: cardBorder,
                            height: 16,
                          ),
                        Row(
                          children: [
                            Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.darkSurfaceElevated
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${idx + 1}',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                localizedName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(
                                  alpha: isDark ? 0.14 : 0.2,
                                ),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                bestSetLabel,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: accentColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // 4. Foto y notas opcionales
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cardBorder, width: 1),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr.notesAndPhoto,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_photoPath.isNotEmpty) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(
                        File(_photoPath),
                        height: 140,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickPhoto(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined, size: 18),
                          label: Text(tr.galleryLabel),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickPhoto(ImageSource.camera),
                          icon: const Icon(Icons.photo_camera_outlined, size: 18),
                          label: Text(tr.cameraLabel),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _commentController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: tr.sessionNotesLabel,
                      hintText: tr.sessionNotesHint,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _isSaving
                  ? null
                  : () => _saveSummary(session),
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(
                _isPendingSave ? tr.saveAndFinish : tr.saveChanges,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 88,
      maxWidth: 1600,
    );
    if (picked == null) {
      return;
    }
    final directory = await getApplicationDocumentsDirectory();
    final extension = picked.path.contains('.') ? picked.path.split('.').last : 'jpg';
    final target = File(
      '${directory.path}/workout_${DateTime.now().millisecondsSinceEpoch}.$extension',
    );
    await File(picked.path).copy(target.path);
    if (!mounted) {
      return;
    }
    setState(() => _photoPath = target.path);
  }

  Future<void> _saveSummary(WorkoutSession session) async {
    setState(() => _isSaving = true);
    try {
      final controller = ref.read(trazofitControllerProvider.notifier);
      if (_isPendingSave) {
        await controller.finishWorkout(
          photoPath: _photoPath,
          comment: _commentController.text.trim(),
        );
        ref.read(restTimerProvider.notifier).skip();
        if (mounted) {
          context.go(AppRoutes.history);
        }
      } else {
        await controller.updateCompletedWorkoutDetails(
          sessionId: session.id,
          photoPath: _photoPath,
          comment: _commentController.text.trim(),
        );
        if (mounted) {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(AppRoutes.history);
          }
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
}

class _SummaryKeyMetricCard extends StatelessWidget {
  const _SummaryKeyMetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.isDark,
  });

  final String label;
  final String value;
  final Widget icon;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final cardBorder = isDark ? AppColors.darkBorder : const Color(0xFFE2E8F0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          icon,
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseThumb extends StatelessWidget {
  const _ExerciseThumb({
    required this.exercise,
    this.size = 52,
  });

  final Exercise exercise;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExerciseMediaImage(
      exercise: exercise,
      width: size,
      height: size,
      borderRadius: 16,
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({
    required this.title,
    required this.bullets,
  });

  final String title;
  final List<String> bullets;

  @override
  Widget build(BuildContext context) {
    if (bullets.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          ...bullets.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• '),
                  Expanded(child: Text(item)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatRest(int seconds) {
  if (seconds < 90) {
    return '${seconds}s';
  }
  final minutes = seconds ~/ 60;
  final restSeconds = seconds % 60;
  if (restSeconds == 0) {
    return '$minutes min';
  }
  return '$minutes min ${restSeconds}s';
}
