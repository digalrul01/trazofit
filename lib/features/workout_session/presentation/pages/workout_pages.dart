import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/app_number_format.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../../shared/widgets/exercise_media_image.dart';
import '../../../exercises/presentation/pages/exercises_pages.dart';
import '../../../home/presentation/controllers/app_controller.dart';
import '../../domain/exercise_progression.dart';
import '../../domain/workout_celebration_logic.dart';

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

    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class ActiveWorkoutPage extends ConsumerWidget {
  const ActiveWorkoutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          onPressed: () => context.go(AppRoutes.routines),
        ),
        title: Text(
          session.routineName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: _WorkoutHero(session: session),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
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
      bottomNavigationBar: Container(
        key: const ValueKey('finish_workout_bar'),
        decoration: BoxDecoration(
          color: AppDecorations.tokens(context).background,
          border: Border(
            top: BorderSide(
              color: AppDecorations.tokens(context).border,
              width: 1.0,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const ValueKey('finish_workout_button'),
                onPressed: () => _finishWorkout(context, ref),
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: Text(context.tr.finishWorkoutBtn),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _finishWorkout(BuildContext context, WidgetRef ref) async {
    final session = ref.read(trazofitControllerProvider).activeSession;
    if (session == null) {
      return;
    }
    final tr = context.tr;
    if (session.completedSets == 0) {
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

    final confirmFinish = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr.finishWorkoutConfirmTitle),
        content: Text(tr.finishWorkoutConfirmMsg),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(tr.continueTrainingAction),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(tr.finishAction),
          ),
        ],
      ),
    );
    if (confirmFinish != true) {
      return;
    }

    ref.read(restTimerProvider.notifier).skip();
    if (!context.mounted) {
      return;
    }
    context.push('/workout/summary/active');
  }
}

class _WorkoutHero extends StatefulWidget {
  const _WorkoutHero({required this.session});

  final WorkoutSession session;

  @override
  State<_WorkoutHero> createState() => _WorkoutHeroState();
}

class _WorkoutHeroState extends State<_WorkoutHero> {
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
    final session = widget.session;
    final isDark = AppDecorations.isDark(context);
    final theme = Theme.of(context);
    final tr = context.tr;
    final titleColor = isDark ? AppColors.darkTextPrimary : AppColors.ink;
    final subtitleColor = theme.colorScheme.onSurfaceVariant;

    return Container(
      key: const ValueKey('workout_compact_hero'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 10,
      ),
      decoration: AppDecorations.primaryCard(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                Icons.fitness_center_rounded,
                size: 30,
                color: subtitleColor,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr.activeWorkoutTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: titleColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${formatDuration(session.elapsed)} · ${formatGroupedInt(session.totalVolume.round(), isEnglish: tr.isEnglish)} kg',
                      style: TextStyle(
                        color: subtitleColor,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _WorkoutHeroStat(
                  label: session.totalWorkingSets > 0
                      ? tr.effectiveSetsHeroLabel
                      : (tr.isEnglish ? 'Progress' : 'Progreso'),
                  value: session.totalWorkingSets > 0
                      ? '${session.completedWorkingSets}/${session.totalWorkingSets}'
                      : '${session.completedSets}/${session.totalSets}',
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _WorkoutHeroStat(
                  label: tr.isEnglish ? 'Exercises' : 'Ejercicios',
                  value:
                      '${session.sets.map((set) => set.exerciseId).toSet().length}',
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _WorkoutHeroStat(
                  label: session.totalWarmupSets > 0
                      ? tr.warmupShortHeroLabel
                      : tr.doneSetsHeroLabel,
                  value: session.totalWarmupSets > 0
                      ? '${session.completedWarmupSets}/${session.totalWarmupSets}'
                      : '${session.completedWorkingSets}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              minHeight: 5,
              value: session.effectiveProgress,
              backgroundColor: AppDecorations.progressTrack(context),
              color: AppDecorations.accentInk(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkoutHeroStat extends StatelessWidget {
  const _WorkoutHeroStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final isDark = AppDecorations.isDark(context);
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      decoration: AppDecorations.subtleBox(
        context,
        color: isDark
            ? AppColors.darkSurfaceElevated
            : AppColors.lightBackground,
        radius: 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              color: isDark ? AppColors.darkTextPrimary : AppColors.ink,
              fontWeight: FontWeight.w800,
              fontSize: 14,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

enum _WorkoutExerciseAction {
  repRange,
  weightedBallast,
  reorder,
  replace,
  remove,
}

class _ExerciseBlock extends ConsumerWidget {
  const _ExerciseBlock({super.key, required this.exercise, required this.sets});

  final Exercise exercise;
  final List<WorkoutSetEntry> sets;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final first = sets.first;
    final tr = context.tr;
    final state = ref.watch(trazofitControllerProvider);
    final language =
        state.profile?.exerciseLanguage.code ?? state.deviceLanguage.code;
    final controller = ref.read(trazofitControllerProvider.notifier);
    final routine = controller.routineById(
      state.activeSession?.routineId ?? '',
    );
    final routineExercise = routine?.exercises
        .where((item) => item.exerciseId == exercise.id)
        .firstOrNull;
    final sessionRange = state.activeSession?.exerciseRepRanges[exercise.id];
    final effectiveMinReps =
        sessionRange?.min ?? routineExercise?.targetRepsMin;
    final effectiveMaxReps =
        sessionRange?.max ?? routineExercise?.targetRepsMax;
    final lastHint = buildExerciseLastSessionHint(
      exercise: exercise,
      completedSessions: state.completedSessions,
      excludeSessionId: state.activeSession?.id,
      targetRepsMax: effectiveMaxReps,
    );
    final targetRepRange =
        (effectiveMinReps != null && effectiveMaxReps != null)
        ? WorkoutRepRange(min: effectiveMinReps, max: effectiveMaxReps)
        : null;
    final repRangeLabel = targetRepRange != null
        ? tr.repRangeChipLabel(targetRepRange.label)
        : tr.setRepRangeHint;
    final canRemoveSet = sets.length > 1;
    final weightedIds = state.activeSession?.weightedExerciseIds ?? const [];
    final hasBallastEnabled =
        !exercise.isBodyweight ||
        weightedIds.contains(exercise.id) ||
        sets.any((s) => s.weightKg > 0);
    final isBodyweightOnly = exercise.isBodyweight && !hasBallastEnabled;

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
                      const SizedBox(height: 2),
                      Text(
                        exercise.muscleGroup.label,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: tr.viewExerciseInfoTooltip,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ExerciseDetailPage(exerciseId: exercise.id),
                      ),
                    );
                  },
                  icon: const Icon(Icons.info_outline),
                ),
                PopupMenuButton<_WorkoutExerciseAction>(
                  icon: const Icon(Icons.more_vert),
                  onSelected: (action) async {
                    switch (action) {
                      case _WorkoutExerciseAction.repRange:
                        await _showEditRepRangeSheet(
                          context,
                          ref,
                          initialMin: effectiveMinReps ?? 8,
                          initialMax: effectiveMaxReps ?? 12,
                        );
                      case _WorkoutExerciseAction.weightedBallast:
                        await controller.setWorkoutExerciseWeighted(
                          exerciseId: exercise.id,
                          weighted: isBodyweightOnly,
                        );
                      case _WorkoutExerciseAction.reorder:
                        await _showReorderExercisesSheet(context, ref);
                      case _WorkoutExerciseAction.replace:
                        await _showReplaceExerciseSheet(
                          context,
                          ref,
                          language: language,
                        );
                      case _WorkoutExerciseAction.remove:
                        await _confirmRemoveExercise(context, ref, language);
                    }
                  },
                  itemBuilder: (ctx) => [
                    PopupMenuItem(
                      value: _WorkoutExerciseAction.repRange,
                      child: Row(
                        children: [
                          const Icon(Icons.repeat_rounded, size: 18),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              tr.editRepRangeAction,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (exercise.isBodyweight)
                      PopupMenuItem(
                        value: _WorkoutExerciseAction.weightedBallast,
                        child: Row(
                          children: [
                            const Icon(Icons.fitness_center_rounded, size: 18),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                isBodyweightOnly
                                    ? tr.addBallastAction
                                    : tr.useBodyweightOnlyAction,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    PopupMenuItem(
                      value: _WorkoutExerciseAction.reorder,
                      child: Row(
                        children: [
                          const Icon(Icons.swap_vert_rounded, size: 18),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              tr.reorderExercisesAction,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: _WorkoutExerciseAction.replace,
                      child: Row(
                        children: [
                          const Icon(Icons.swap_horiz_rounded, size: 18),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              tr.replaceExerciseAction,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: _WorkoutExerciseAction.remove,
                      child: Row(
                        children: [
                          const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppColors.error,
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              tr.removeExerciseAction,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () =>
                      _showEditRestSheet(context, ref, first.restSeconds),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: AppDecorations.subtleBox(
                      context,
                      color: AppDecorations.progressTrack(context),
                      radius: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          size: 13,
                          color: AppDecorations.accentInk(context),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '${tr.restTime} ${_formatRest(first.restSeconds)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _showEditRepRangeSheet(
                    context,
                    ref,
                    initialMin: effectiveMinReps ?? 8,
                    initialMax: effectiveMaxReps ?? 12,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: AppDecorations.subtleBox(
                      context,
                      color: AppDecorations.progressTrack(context),
                      radius: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.repeat_rounded,
                          size: 13,
                          color: AppDecorations.accentInk(context),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            repRangeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Theme.of(context).colorScheme.onSurface,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (lastHint != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 2,
                  vertical: AppSpacing.sm,
                ),
                decoration: AppDecorations.subtleBox(
                  context,
                  color: AppDecorations.progressTrack(context),
                  radius: 12,
                ),
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      tr.lastTimeReference(
                        _formatKgLabel(
                          lastHint.referenceWeightKg,
                          isEnglish: tr.isEnglish,
                        ),
                        lastHint.referenceReps,
                      ),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (lastHint.suggestion != null)
                      _ProgressionHintChip(suggestion: lastHint.suggestion!),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 36,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'SET',
                        maxLines: 1,
                        softWrap: false,
                        style: Theme.of(
                          context,
                        ).textTheme.labelSmall?.copyWith(letterSpacing: 0.4),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (isBodyweightOnly)
                    SizedBox(
                      width: 48,
                      child: Text(
                        tr.bodyweightBadge,
                        style: Theme.of(
                          context,
                        ).textTheme.labelSmall?.copyWith(letterSpacing: 0.4),
                      ),
                    )
                  else
                    Expanded(
                      flex: 5,
                      child: Text(
                        'KG',
                        style: Theme.of(
                          context,
                        ).textTheme.labelSmall?.copyWith(letterSpacing: 0.4),
                      ),
                    ),
                  const SizedBox(width: 6),
                  Expanded(
                    flex: isBodyweightOnly ? 1 : 6,
                    child: Text(
                      'REPS',
                      style: Theme.of(
                        context,
                      ).textTheme.labelSmall?.copyWith(letterSpacing: 0.4),
                    ),
                  ),
                  const SizedBox(width: 90),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ...sets.map(
              (set) => _SetRow(
                key: ValueKey(set.id),
                set: set,
                canRemove: canRemoveSet,
                targetRepRange: targetRepRange,
                isBodyweightOnly: isBodyweightOnly,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  flex: 10,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () => ref
                        .read(trazofitControllerProvider.notifier)
                        .addWorkoutSet(
                          exerciseId: exercise.id,
                          isWarmup: false,
                        ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.add_rounded, size: 17),
                          const SizedBox(width: 4),
                          Text(tr.addSetAction, maxLines: 1, softWrap: false),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 11,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () => ref
                        .read(trazofitControllerProvider.notifier)
                        .addWorkoutSet(exerciseId: exercise.id, isWarmup: true),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.whatshot_outlined, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            tr.addWarmupSetAction,
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditRestSheet(
    BuildContext context,
    WidgetRef ref,
    int initialSeconds,
  ) async {
    var selected = initialSeconds;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final tr = ctx.tr;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr.changeRestTitle,
                        style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        _formatRest(selected),
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: AppDecorations.accentInk(ctx),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final preset in const [
                        (60, '60s'),
                        (90, '90s'),
                        (120, '2m'),
                        (150, '2m 30s'),
                        (180, '3m'),
                      ])
                        ChoiceChip(
                          showCheckmark: false,
                          label: Text(preset.$2),
                          selected: selected == preset.$1,
                          onSelected: (_) =>
                              setSheetState(() => selected = preset.$1),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton(
                        onPressed: selected >= 15
                            ? () => setSheetState(
                                () => selected = max(0, selected - 15),
                              )
                            : null,
                        child: const Text('-15s'),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      OutlinedButton(
                        onPressed: selected <= 585
                            ? () => setSheetState(
                                () => selected = min(600, selected + 15),
                              )
                            : null,
                        child: const Text('+15s'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(
                    onPressed: () async {
                      await ref
                          .read(trazofitControllerProvider.notifier)
                          .updateWorkoutExerciseRest(exercise.id, selected);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: Text(tr.doneAction),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showEditRepRangeSheet(
    BuildContext context,
    WidgetRef ref, {
    required int initialMin,
    required int initialMax,
  }) async {
    var minReps = initialMin.clamp(1, 50);
    var maxReps = max(minReps, initialMax.clamp(1, 50));
    var isRange = minReps != maxReps;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final tr = ctx.tr;
          final displayLabel = isRange && minReps != maxReps
              ? '$minReps–$maxReps'
              : '$maxReps';

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr.repRangeSheetTitle,
                        style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '$displayLabel reps',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: AppDecorations.accentInk(ctx),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          showCheckmark: false,
                          label: Center(child: Text(tr.rangeRepsLabel)),
                          selected: isRange,
                          onSelected: (_) => setSheetState(() {
                            isRange = true;
                            if (minReps == maxReps) {
                              minReps = max(1, maxReps - 2);
                            }
                          }),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: ChoiceChip(
                          showCheckmark: false,
                          label: Center(child: Text(tr.fixedRepsLabel)),
                          selected: !isRange,
                          onSelected: (_) => setSheetState(() {
                            isRange = false;
                            minReps = maxReps;
                          }),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final preset in const [
                        (5, 8, '5–8'),
                        (8, 12, '8–12'),
                        (10, 15, '10–15'),
                      ])
                        ChoiceChip(
                          showCheckmark: false,
                          label: Text(preset.$3),
                          selected:
                              isRange &&
                              minReps == preset.$1 &&
                              maxReps == preset.$2,
                          onSelected: (_) => setSheetState(() {
                            isRange = true;
                            minReps = preset.$1;
                            maxReps = preset.$2;
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (isRange)
                    Row(
                      children: [
                        Expanded(
                          child: _RepStepperBox(
                            label: tr.minRepsLabel,
                            value: minReps,
                            onDecrement: minReps > 1
                                ? () => setSheetState(() => minReps--)
                                : null,
                            onIncrement: minReps < 50
                                ? () => setSheetState(() {
                                    minReps++;
                                    if (maxReps < minReps) maxReps = minReps;
                                  })
                                : null,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _RepStepperBox(
                            label: tr.maxRepsLabel,
                            value: maxReps,
                            onDecrement: maxReps > minReps
                                ? () => setSheetState(() => maxReps--)
                                : null,
                            onIncrement: maxReps < 50
                                ? () => setSheetState(() => maxReps++)
                                : null,
                          ),
                        ),
                      ],
                    )
                  else
                    _RepStepperBox(
                      label: tr.fixedRepsLabel,
                      value: maxReps,
                      onDecrement: maxReps > 1
                          ? () => setSheetState(() {
                              maxReps--;
                              minReps = maxReps;
                            })
                          : null,
                      onIncrement: maxReps < 50
                          ? () => setSheetState(() {
                              maxReps++;
                              minReps = maxReps;
                            })
                          : null,
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(
                    onPressed: () async {
                      await ref
                          .read(trazofitControllerProvider.notifier)
                          .updateWorkoutExerciseRepRange(
                            exerciseId: exercise.id,
                            minReps: isRange ? minReps : maxReps,
                            maxReps: maxReps,
                          );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: Text(tr.doneAction),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showReorderExercisesSheet(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final session = ref.read(trazofitControllerProvider).activeSession;
    if (session == null) return;
    final controller = ref.read(trazofitControllerProvider.notifier);
    final language =
        ref.read(trazofitControllerProvider).profile?.exerciseLanguage.code ??
        ref.read(trazofitControllerProvider).deviceLanguage.code;

    final orderedIds = <String>[];
    for (final s in session.sets) {
      if (!orderedIds.contains(s.exerciseId)) {
        orderedIds.add(s.exerciseId);
      }
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final tr = ctx.tr;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    tr.reorderExercisesAction,
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 360),
                    child: ReorderableListView.builder(
                      shrinkWrap: true,
                      itemCount: orderedIds.length,
                      onReorder: (oldIndex, newIndex) {
                        setSheetState(() {
                          if (newIndex > oldIndex) newIndex--;
                          final moved = orderedIds.removeAt(oldIndex);
                          orderedIds.insert(newIndex, moved);
                        });
                      },
                      itemBuilder: (itemCtx, idx) {
                        final id = orderedIds[idx];
                        final ex = controller.exerciseById(id);
                        final title =
                            ex?.nameForLanguage(language) ??
                            session.sets
                                .firstWhere((s) => s.exerciseId == id)
                                .exerciseName;
                        return ListTile(
                          key: ValueKey('reorder_$id'),
                          leading: const Icon(Icons.drag_handle_rounded),
                          title: Text(
                            title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton(
                    onPressed: () async {
                      await controller.reorderWorkoutExercises(orderedIds);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: Text(tr.doneAction),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showReplaceExerciseSheet(
    BuildContext context,
    WidgetRef ref, {
    required String language,
  }) async {
    final allExercises = ref.read(trazofitControllerProvider).exercises;
    var query = '';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final terms = query
              .toLowerCase()
              .split(RegExp(r'\s+'))
              .where((t) => t.isNotEmpty)
              .toList();
          final matches = allExercises
              .where((e) {
                if (e.id == exercise.id) return false;
                if (terms.isEmpty) return true;
                final hay = [
                  ...e.searchTermsForLanguage(language),
                  e.muscleGroup.label,
                  e.equipment,
                ].join(' ').toLowerCase();
                return terms.every(hay.contains);
              })
              .take(40)
              .toList();

          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.lg,
              ),
              child: SizedBox(
                height: 460,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      ctx.tr.replaceExerciseAction,
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        labelText: 'Buscar ejercicio',
                      ),
                      onChanged: (val) => setSheetState(() => query = val),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Expanded(
                      child: ListView.builder(
                        itemCount: matches.length,
                        itemBuilder: (_, index) {
                          final candidate = matches[index];
                          return ListTile(
                            leading: _ExerciseThumb(exercise: candidate),
                            title: Text(candidate.nameForLanguage(language)),
                            subtitle: Text(
                              '${candidate.muscleGroup.label} · ${candidate.equipment}',
                            ),
                            onTap: () async {
                              await ref
                                  .read(trazofitControllerProvider.notifier)
                                  .replaceWorkoutExercise(
                                    oldExerciseId: exercise.id,
                                    newExercise: candidate,
                                  );
                              if (ctx.mounted) Navigator.of(ctx).pop();
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmRemoveExercise(
    BuildContext context,
    WidgetRef ref,
    String language,
  ) async {
    final tr = context.tr;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr.removeExerciseConfirmTitle),
        content: Text(
          tr.removeExerciseConfirmBody(exercise.nameForLanguage(language)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(tr.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.primary,
              foregroundColor: Theme.of(ctx).colorScheme.onPrimary,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(tr.removeExerciseAction),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(trazofitControllerProvider.notifier)
          .removeWorkoutExercise(exercise.id);
    }
  }
}

class _SetRow extends ConsumerStatefulWidget {
  const _SetRow({
    super.key,
    required this.set,
    required this.canRemove,
    this.targetRepRange,
    this.isBodyweightOnly = false,
  });

  final WorkoutSetEntry set;
  final bool canRemove;
  final WorkoutRepRange? targetRepRange;
  final bool isBodyweightOnly;

  @override
  ConsumerState<_SetRow> createState() => _SetRowState();
}

class _SetRowState extends ConsumerState<_SetRow> {
  late final TextEditingController _weightController;
  late final TextEditingController _repsController;
  final FocusNode _weightFocusNode = FocusNode();
  final FocusNode _repsFocusNode = FocusNode();
  bool _isCompletingSet = false;

  @override
  void initState() {
    super.initState();
    final isEn = ref.read(appTranslationsProvider).isEnglish;
    _weightController = TextEditingController(
      text: widget.set.weightKg == 0
          ? ''
          : formatLocaleDecimal(
              widget.set.weightKg,
              decimals: 1,
              isEnglish: isEn,
            ),
    );
    _repsController = TextEditingController(
      text: widget.set.reps == 0 ? '' : '${widget.set.reps}',
    );
  }

  @override
  void didUpdateWidget(covariant _SetRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_weightFocusNode.hasFocus &&
        oldWidget.set.weightKg != widget.set.weightKg) {
      final parsed =
          double.tryParse(_weightController.text.replaceAll(',', '.')) ?? 0;
      if ((parsed - widget.set.weightKg).abs() > 0.001) {
        final isEn = ref.read(appTranslationsProvider).isEnglish;
        _weightController.text = widget.set.weightKg == 0
            ? ''
            : formatLocaleDecimal(
                widget.set.weightKg,
                decimals: 1,
                isEnglish: isEn,
              );
      }
    }
    if (!_repsFocusNode.hasFocus && oldWidget.set.reps != widget.set.reps) {
      final parsed = int.tryParse(_repsController.text) ?? 0;
      if (parsed != widget.set.reps) {
        _repsController.text = widget.set.reps == 0 ? '' : '${widget.set.reps}';
      }
    }
  }

  @override
  void dispose() {
    _weightFocusNode.dispose();
    _repsFocusNode.dispose();
    _weightController.dispose();
    _repsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final t = AppDecorations.tokens(context);
    final set = widget.set;
    final rowColor = set.completed
        ? AppColors.dataLime.withValues(alpha: isDark ? 0.14 : 0.18)
        : (isDark ? t.surfaceElevated : t.background);
    final borderColor = set.completed
        ? AppColors.dataLime.withValues(alpha: isDark ? 0.48 : 0.85)
        : t.border;

    final controller = ref.read(trazofitControllerProvider.notifier);
    final previous = controller.getPreviousExerciseSet(
      set.exerciseId,
      set.setNumber,
    );

    String? previousText;
    Widget? progressionBadge;

    if (previous != null) {
      final isEn = context.tr.isEnglish;
      if (widget.isBodyweightOnly && previous.weightKg <= 0) {
        previousText =
            'Anterior: ${context.tr.bodyweightBadge} × ${previous.reps}';
      } else {
        final prevWeightStr = formatCompactLocaleNumber(
          previous.weightKg,
          decimals: 1,
          isEnglish: isEn,
        );
        previousText = 'Anterior: $prevWeightStr kg × ${previous.reps}';
      }

      final currentWeight = set.weightKg;
      final currentReps = set.reps;
      final currentVolume = currentWeight * currentReps;
      final prevVolume = previous.volume;

      if ((currentWeight > 0 || widget.isBodyweightOnly) && currentReps > 0) {
        if (currentWeight > previous.weightKg) {
          final diff = currentWeight - previous.weightKg;
          final diffStr = formatCompactLocaleNumber(
            diff,
            decimals: 1,
            isEnglish: isEn,
          );
          progressionBadge = _ProgressionBadge(label: '▲ +$diffStr kg');
        } else if (currentWeight == previous.weightKg &&
            currentReps > previous.reps) {
          final diff = currentReps - previous.reps;
          progressionBadge = _ProgressionBadge(label: '▲ +$diff reps');
        } else if (currentVolume > prevVolume) {
          progressionBadge = const _ProgressionBadge(label: '▲ +Volumen');
        }
      }
    }

    final targetRange = !set.isWarmup ? widget.targetRepRange : null;
    final hintLabel = targetRange?.label;
    final repsHintFontSize = hintLabel != null && hintLabel.length > 3
        ? 12.5
        : 15.0;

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
              child: Wrap(
                spacing: AppSpacing.xs,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    previousText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  ?progressionBadge,
                ],
              ),
            ),
          Row(
            children: [
              SizedBox(
                width: 32,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _showSetOptionsSheet(context, ref, set),
                  child: Container(
                    height: 40,
                    alignment: Alignment.center,
                    decoration: set.isWarmup
                        ? AppDecorations.subtleBox(
                            context,
                            color: AppColors.warning.withValues(alpha: 0.16),
                            radius: 10,
                          )
                        : AppDecorations.subtleBox(
                            context,
                            color: AppDecorations.progressTrack(context),
                            radius: 10,
                          ),
                    child: Text(
                      set.isWarmup
                          ? '${context.tr.warmupBadge}${set.setNumber}'
                          : '${set.setNumber}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: set.isWarmup
                            ? AppDecorations.accentInk(context)
                            : theme.colorScheme.onSurface,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              if (widget.isBodyweightOnly)
                Container(
                  key: ValueKey('bodyweight_badge_${set.id}'),
                  width: 48,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: AppDecorations.subtleBox(
                    context,
                    color: AppDecorations.progressTrack(context),
                    radius: 12,
                  ),
                  child: Text(
                    context.tr.bodyweightBadge,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: theme.colorScheme.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                )
              else
                Expanded(
                  flex: 5,
                  child: TextField(
                    controller: _weightController,
                    focusNode: _weightFocusNode,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      fillColor: isDark ? t.surface : t.background,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 11,
                      ),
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
              const SizedBox(width: 6),
              Expanded(
                flex: widget.isBodyweightOnly ? 1 : 6,
                child: TextField(
                  controller: _repsController,
                  focusNode: _repsFocusNode,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: hintLabel,
                    hintMaxLines: 1,
                    fillColor: isDark ? t.surface : t.background,
                    floatingLabelBehavior: targetRange != null
                        ? FloatingLabelBehavior.always
                        : null,
                    hintStyle: TextStyle(
                      fontSize: repsHintFontSize,
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 11,
                    ),
                  ),
                  onChanged: (value) => ref
                      .read(trazofitControllerProvider.notifier)
                      .updateWorkoutSet(
                        setId: set.id,
                        reps: int.tryParse(value) ?? 0,
                      ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                key: ValueKey('toggle_set_${set.id}'),
                style: IconButton.styleFrom(
                  tapTargetSize: MaterialTapTargetSize.padded,
                  minimumSize: const Size(48, 48),
                  maximumSize: const Size(48, 48),
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: set.completed
                          ? AppColors.dataLime.withValues(alpha: 0.35)
                          : t.border,
                      width: 1.0,
                    ),
                  ),
                  backgroundColor: set.completed
                      ? AppColors.dataLime
                      : t.surface,
                  foregroundColor: set.completed
                      ? AppColors.ink
                      : t.textSecondary,
                ),
                onPressed: () async {
                  if (_isCompletingSet) return;
                  final currentSet = widget.set;
                  final parsedWeight =
                      double.tryParse(
                        _weightController.text.trim().replaceAll(',', '.'),
                      ) ??
                      0;
                  if (!currentSet.completed &&
                      !widget.isBodyweightOnly &&
                      parsedWeight <= 0) {
                    _weightFocusNode.requestFocus();
                    unawaited(HapticFeedback.heavyImpact());
                    final messenger = ScaffoldMessenger.maybeOf(context);
                    messenger?.hideCurrentSnackBar();
                    messenger?.showSnackBar(
                      SnackBar(content: Text(context.tr.enterValidWeightError)),
                    );
                    return;
                  }
                  final parsedReps =
                      int.tryParse(_repsController.text.trim()) ?? 0;
                  if (!currentSet.completed && parsedReps <= 0) {
                    _repsFocusNode.requestFocus();
                    unawaited(HapticFeedback.heavyImpact());
                    final tr = context.tr;
                    final messenger = ScaffoldMessenger.maybeOf(context);
                    messenger?.hideCurrentSnackBar();
                    messenger?.showSnackBar(
                      SnackBar(
                        content: Text(
                          targetRange != null
                              ? tr.enterValidRepsWithTargetError(
                                  targetRange.label,
                                )
                              : tr.enterValidRepsError,
                        ),
                        action: targetRange != null && targetRange.max > 0
                            ? SnackBarAction(
                                label: tr.useTargetRepsAction(targetRange.max),
                                onPressed: () async {
                                  await ref
                                      .read(trazofitControllerProvider.notifier)
                                      .updateWorkoutSet(
                                        setId: currentSet.id,
                                        reps: targetRange.max,
                                      );
                                  final rest = await ref
                                      .read(trazofitControllerProvider.notifier)
                                      .toggleSetCompleted(currentSet.id);
                                  if (rest != null && mounted) {
                                    ref
                                        .read(restTimerProvider.notifier)
                                        .start(rest);
                                  }
                                },
                              )
                            : null,
                      ),
                    );
                    return;
                  }
                  _isCompletingSet = true;
                  try {
                    FocusManager.instance.primaryFocus?.unfocus();
                    unawaited(HapticFeedback.selectionClick());
                    final wasCompleted = currentSet.completed;
                    final rest = await ref
                        .read(trazofitControllerProvider.notifier)
                        .toggleSetCompleted(currentSet.id);
                    if (!wasCompleted && rest != null && mounted) {
                      ref.read(restTimerProvider.notifier).start(rest);
                    }
                  } finally {
                    _isCompletingSet = false;
                  }
                },
                icon: Icon(
                  set.completed ? Icons.check : Icons.check_circle_outline,
                  size: 20,
                  color: set.completed ? AppColors.ink : t.textSecondary,
                ),
              ),
              const SizedBox(width: 2),
              IconButton(
                key: ValueKey('delete_set_${set.id}'),
                tooltip: widget.canRemove
                    ? context.tr.deleteSetAction
                    : context.tr.cannotDeleteLastSetHint,
                style: IconButton.styleFrom(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  minimumSize: const Size(36, 48),
                  maximumSize: const Size(36, 48),
                  padding: EdgeInsets.zero,
                ),
                constraints: const BoxConstraints(minWidth: 36, minHeight: 48),
                padding: EdgeInsets.zero,
                iconSize: 18,
                color: widget.canRemove
                    ? theme.colorScheme.onSurfaceVariant
                    : theme.colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.35,
                      ),
                onPressed: widget.canRemove
                    ? () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        unawaited(HapticFeedback.selectionClick());
                        unawaited(
                          ref
                              .read(trazofitControllerProvider.notifier)
                              .removeWorkoutSet(set.id),
                        );
                      }
                    : null,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showSetOptionsSheet(
    BuildContext context,
    WidgetRef ref,
    WorkoutSetEntry set,
  ) async {
    final tr = context.tr;
    final canRemove = widget.canRemove;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.whatshot_outlined),
              title: Text(
                set.isWarmup ? tr.switchToNormalSet : tr.markAsWarmupSet,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              onTap: () async {
                Navigator.of(ctx).pop();
                await ref
                    .read(trazofitControllerProvider.notifier)
                    .toggleSetWarmup(set.id);
              },
            ),
            ListTile(
              enabled: canRemove,
              leading: Icon(
                Icons.delete_outline_rounded,
                color: canRemove
                    ? AppColors.error
                    : Theme.of(ctx).colorScheme.onSurfaceVariant,
              ),
              title: Text(
                tr.deleteSetAction,
                style: TextStyle(
                  color: canRemove
                      ? AppColors.error
                      : Theme.of(ctx).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: canRemove ? null : Text(tr.cannotDeleteLastSetHint),
              onTap: canRemove
                  ? () async {
                      Navigator.of(ctx).pop();
                      await ref
                          .read(trazofitControllerProvider.notifier)
                          .removeWorkoutSet(set.id);
                    }
                  : null,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}

class _ProgressionBadge extends StatelessWidget {
  const _ProgressionBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final foreground = AppDecorations.accentInk(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: foreground.withValues(alpha: isDark ? 0.14 : 0.09),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: foreground.withValues(alpha: 0.22)),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: foreground,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _RestBar extends ConsumerStatefulWidget {
  const _RestBar({required this.rest});

  final RestTimerState rest;

  @override
  ConsumerState<_RestBar> createState() => _RestBarState();
}

class _RestBarState extends ConsumerState<_RestBar>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(restTimerProvider.notifier).syncWithClock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final rest = widget.rest;
    final controller = ref.read(restTimerProvider.notifier);
    final isDark = AppDecorations.isDark(context);
    final theme = Theme.of(context);
    final fgColor = isDark ? Colors.white : AppColors.ink;

    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: AppDecorations.primaryCard(
        context,
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        radius: 16,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(Icons.timer_outlined, size: 30, color: fgColor),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        rest.label,
                        style: TextStyle(
                          color: fgColor,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          minHeight: 6,
                          value: rest.progress,
                          backgroundColor: AppDecorations.progressTrack(
                            context,
                          ),
                          color: AppDecorations.accentInk(context),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: rest.running
                      ? controller.pause
                      : controller.resume,
                  color: fgColor,
                  icon: Icon(rest.running ? Icons.pause : Icons.play_arrow),
                ),
                IconButton(
                  onPressed: controller.reset,
                  color: fgColor,
                  icon: const Icon(Icons.replay),
                ),
                IconButton(
                  onPressed: controller.skip,
                  color: fgColor,
                  icon: const Icon(Icons.skip_next),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      backgroundColor: isDark
                          ? AppColors.darkSurfaceElevated
                          : AppColors.lightBackground,
                      foregroundColor: fgColor,
                    ),
                    onPressed: () => controller.addSeconds(-10),
                    child: Text(
                      '-10s',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: fgColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      backgroundColor: isDark
                          ? AppColors.darkSurfaceElevated
                          : AppColors.lightBackground,
                      foregroundColor: fgColor,
                    ),
                    onPressed: () => controller.addSeconds(10),
                    child: Text(
                      '+10s',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: fgColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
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
  final completedSets = session.sets
      .where((item) => item.completed && item.reps > 0)
      .toList();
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
    final workingWithReps = sets
        .where((s) => !s.isWarmup && s.reps > 0)
        .toList();
    final withReps = sets.where((s) => s.reps > 0).toList();
    final candidateSets = workingWithReps.isNotEmpty
        ? workingWithReps
        : (withReps.isNotEmpty ? withReps : sets);
    final bestSet = candidateSets.reduce((best, current) {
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
  return '${formatGroupedInt(volumeKg.round(), isEnglish: isEnglish)} kg';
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

String formatExerciseBestSet(
  ExerciseBreakdownItem item, {
  bool isEnglish = false,
}) {
  final reps = item.bestSet.reps;
  final weight = item.bestSet.weightKg;
  if (weight <= 0) {
    return '${item.completedSets}×$reps';
  }
  final weightStr = formatCompactLocaleNumber(
    weight,
    decimals: 1,
    isEnglish: isEnglish,
  );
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
  late final TextEditingController _titleController;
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
    _titleController = TextEditingController(text: session?.routineName ?? '');
    _commentController = TextEditingController(text: session?.comment ?? '');
    _photoPath = session?.photoPath ?? '';
  }

  @override
  void dispose() {
    _titleController.dispose();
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
    final sessionPrs = _isPendingSave
        ? calculateSessionPersonalRecords(session, state.completedSessions)
        : sessionPersonalRecordsFor(session, state.completedSessions);
    final cardBorder = isDark
        ? AppColors.darkBorder
        : AppColors.ink.withValues(alpha: 0.14);
    final onLimeColor = AppDecorations.onLime(context);
    final dateText =
        '${session.startedAt.day.toString().padLeft(2, '0')}/${session.startedAt.month.toString().padLeft(2, '0')}/${session.startedAt.year}';

    return Scaffold(
      appBar: AppBar(title: Text(tr.workoutSummaryTitle)),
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
              decoration: AppDecorations.primaryCard(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: AppDecorations.limePill(
                          context,
                          radius: 999,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.emoji_events_rounded,
                              size: 15,
                              color: onLimeColor,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              tr.workoutCompletedBadge,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: onLimeColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: AppDecorations.subtleBox(
                          context,
                          radius: 999,
                        ),
                        child: Text(
                          '${sessionPrs.length} PR',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_isPendingSave)
                    TextField(
                      controller: _titleController,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: theme.colorScheme.onSurface,
                      ),
                      decoration: InputDecoration(
                        labelText: tr.workoutTitleFieldLabel,
                        suffixIcon: const Icon(Icons.edit_outlined, size: 18),
                      ),
                    )
                  else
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
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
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
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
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
                    icon: Icon(
                      Icons.fitness_center_rounded,
                      size: 16,
                      color: AppDecorations.accentInk(context),
                    ),
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryKeyMetricCard(
                    label: tr.completedSetsLabel,
                    value: '${metrics.completedSetsCount} ${tr.setsUnit}',
                    icon: Icon(
                      Icons.check_circle_outline_rounded,
                      size: 16,
                      color: AppDecorations.tokens(context).fat,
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
                      color: AppColors.water,
                    ),
                    isDark: isDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // 3. Desglose rápido por ejercicio
            Container(
              decoration: AppDecorations.primaryCard(context),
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
                    final localizedName =
                        controller
                            .exerciseById(item.exerciseId)
                            ?.nameForLanguage(language) ??
                        item.exerciseName;
                    final bestSetLabel = formatExerciseBestSet(
                      item,
                      isEnglish: tr.isEnglish,
                    );
                    return Column(
                      children: [
                        if (idx > 0) Divider(color: cardBorder, height: 16),
                        Row(
                          children: [
                            Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.darkSurfaceElevated
                                    : AppColors.lightSurface,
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
                              decoration: AppDecorations.limePill(
                                context,
                                radius: 999,
                              ),
                              child: Text(
                                bestSetLabel,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: onLimeColor,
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
              decoration: AppDecorations.primaryCard(context),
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
                          icon: const Icon(
                            Icons.photo_library_outlined,
                            size: 18,
                          ),
                          label: Text(tr.galleryLabel),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickPhoto(ImageSource.camera),
                          icon: const Icon(
                            Icons.photo_camera_outlined,
                            size: 18,
                          ),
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : () => _saveSummary(session),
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
              if (_isPendingSave) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isSaving
                        ? null
                        : () => _confirmDiscardWorkout(context),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: Text(tr.discardWorkoutBtn),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.primary,
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDiscardWorkout(BuildContext context) async {
    final tr = context.tr;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr.discardWorkoutConfirmTitle),
        content: Text(tr.discardWorkoutConfirmMsg),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(tr.keepTraining),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.primary,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(tr.discardWorkoutBtn),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(trazofitControllerProvider.notifier).discardWorkout();
      ref.read(restTimerProvider.notifier).skip();
      if (context.mounted) {
        context.go(AppRoutes.routines);
      }
    }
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
    final extension = picked.path.contains('.')
        ? picked.path.split('.').last
        : 'jpg';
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
        final editedTitle = _titleController.text.trim();
        final savedSession = await controller.finishWorkout(
          routineName: editedTitle.isEmpty ? session.routineName : editedTitle,
          photoPath: _photoPath,
          comment: _commentController.text.trim(),
        );
        ref.read(restTimerProvider.notifier).skip();
        if (mounted) {
          if (savedSession != null) {
            context.go(
              '${AppRoutes.workoutCelebration}/${savedSession.id}',
              extra: savedSession,
            );
          } else {
            context.go(AppRoutes.history);
          }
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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: AppDecorations.primaryCard(context, radius: 16),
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
  const _ExerciseThumb({required this.exercise});

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    return ExerciseMediaImage(
      exercise: exercise,
      width: 52,
      height: 52,
      borderRadius: 16,
    );
  }
}

class _RepStepperBox extends StatelessWidget {
  const _RepStepperBox({
    required this.label,
    required this.value,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String label;
  final int value;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: AppDecorations.subtleBox(
        context,
        color: AppDecorations.progressTrack(context),
        radius: 12,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '$value',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onDecrement,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onIncrement,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgressionHintChip extends StatelessWidget {
  const _ProgressionHintChip({required this.suggestion});

  final ExerciseProgressionSuggestion suggestion;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final label = switch (suggestion.kind) {
      ProgressionSuggestionKind.increaseWeight =>
        tr.progressionSuggestionWeight(
          _formatKgLabel(suggestion.weightIncrementKg, isEnglish: tr.isEnglish),
        ),
      ProgressionSuggestionKind.increaseReps => tr.progressionSuggestionReps(
        suggestion.repIncrement,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: AppDecorations.iconTile(context, radius: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.trending_up_rounded,
            size: 13,
            color: AppDecorations.accentGreenInk(context),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              color: AppDecorations.accentGreenInk(context),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

String _formatKgLabel(double value, {bool isEnglish = false}) {
  return formatCompactLocaleNumber(value, decimals: 1, isEnglish: isEnglish);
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
