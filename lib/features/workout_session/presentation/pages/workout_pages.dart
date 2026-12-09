import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/app_number_format.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../core/workout/muscle_heatmap_logic.dart';
import '../../../../core/widgets/muscle_map_widget.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../../shared/widgets/exercise_media_image.dart';
import '../../../home/presentation/controllers/app_controller.dart';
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

    if (session == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Entrenamiento')),
        body: EmptyState(
          title: 'No hay entrenamiento activo',
          message: 'Inicia una rutina para registrar tus series.',
          action: FilledButton(
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.routines);
              }
            },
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

    final muscleDistribution = _workoutMuscleDistribution(session, controller);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const ValueKey('minimize_workout_button'),
          tooltip: context.tr.minimizeWorkoutAction,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          onPressed: () => context.go(AppRoutes.routines),
        ),
        title: Text(
          session.routineName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            key: const ValueKey('rest_settings_button'),
            tooltip: context.tr.restSettingsTitle,
            icon: const Icon(Icons.timer_outlined),
            onPressed: () =>
                _showWorkoutRestSettingsSheet(context, ref, session),
          ),
          TextButton(
            key: const ValueKey('finish_workout_button'),
            onPressed: () => _finishWorkout(context, ref),
            child: Text(context.tr.finishWorkoutAction),
          ),
        ],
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
              child: _WorkoutOverview(
                session: session,
                muscleDistribution: muscleDistribution,
                onShowMuscles: () =>
                    _showWorkoutMuscleDistribution(context, muscleDistribution),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.lg,
                ),
                itemCount: exerciseIds.length + 1,
                itemBuilder: (context, index) {
                  if (index == exerciseIds.length) {
                    return _WorkoutExerciseFooter(
                      onAddExercise: () =>
                          _showAddWorkoutExerciseSheet(context, ref),
                      onDiscard: () =>
                          _confirmDiscardActiveWorkout(context, ref),
                    );
                  }
                  final exerciseId = exerciseIds[index];
                  final sets = session.sets
                      .where((set) => set.exerciseId == exerciseId)
                      .toList();
                  final exercise = controller.resolveExercise(
                    exerciseId,
                    fallbackName: sets.firstOrNull?.exerciseName,
                  );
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
          ],
        ),
      ),
      bottomNavigationBar: const _ActiveWorkoutRestBar(),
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
              key: const ValueKey('confirm_discard_empty_session_button'),
              style: FilledButton.styleFrom(
                backgroundColor: AppDecorations.destructiveFill(ctx),
                foregroundColor: Colors.white,
              ),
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

  Future<void> _showAddWorkoutExerciseSheet(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final state = ref.read(trazofitControllerProvider);
    final session = state.activeSession;
    if (session == null) return;
    final language =
        state.profile?.exerciseLanguage.code ?? state.deviceLanguage.code;
    await _showWorkoutExercisePicker(
      context,
      exercises: state.exercises,
      language: language,
      title: context.tr.addExerciseToWorkout,
      excludedExerciseIds: session.sets.map((set) => set.exerciseId).toSet(),
      onSelected: (exercise) => ref
          .read(trazofitControllerProvider.notifier)
          .addWorkoutExercise(exercise),
    );
  }
}

class _WorkoutExerciseFooter extends StatelessWidget {
  const _WorkoutExerciseFooter({
    required this.onAddExercise,
    required this.onDiscard,
  });

  final VoidCallback onAddExercise;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Column(
        children: [
          OutlinedButton.icon(
            key: const ValueKey('add_workout_exercise_button'),
            onPressed: onAddExercise,
            icon: const Icon(Icons.add_rounded),
            label: Text(tr.addExerciseToWorkout),
          ),
          TextButton.icon(
            key: const ValueKey('discard_workout_action'),
            onPressed: onDiscard,
            style: TextButton.styleFrom(
              foregroundColor: AppDecorations.destructiveInk(context),
            ),
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: Text(tr.discardWorkoutBtn),
          ),
        ],
      ),
    );
  }
}

Future<void> _showWorkoutExercisePicker(
  BuildContext context, {
  required List<Exercise> exercises,
  required String language,
  required String title,
  required Set<String> excludedExerciseIds,
  required Future<void> Function(Exercise exercise) onSelected,
}) async {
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
            .where((term) => term.isNotEmpty)
            .toList();
        final matches = exercises
            .where((exercise) {
              if (excludedExerciseIds.contains(exercise.id)) return false;
              if (terms.isEmpty) return true;
              final searchable = [
                ...exercise.searchTermsForLanguage(language),
                exercise.muscleGroup.label,
                exercise.equipment,
                ...exercise.primaryMuscles,
                ...exercise.secondaryMuscles,
              ].join(' ').toLowerCase();
              return terms.every(searchable.contains);
            })
            .take(80)
            .toList();

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.md,
            ),
            child: SizedBox(
              height: MediaQuery.sizeOf(ctx).height * 0.72,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    key: const ValueKey('workout_exercise_search'),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      labelText: ctx.tr.searchExerciseAction,
                    ),
                    onChanged: (value) =>
                        setSheetState(() => query = value.trim()),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Expanded(
                    child: ListView.builder(
                      itemCount: matches.length,
                      itemBuilder: (_, index) {
                        final exercise = matches[index];
                        return ListTile(
                          key: ValueKey('workout_exercise_${exercise.id}'),
                          leading: _ExerciseThumb(exercise: exercise),
                          title: Text(exercise.nameForLanguage(language)),
                          subtitle: Text(
                            '${exercise.muscleGroup.label} · ${exercise.equipment}',
                          ),
                          onTap: () async {
                            await onSelected(exercise);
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

Future<void> _showWorkoutRestSettingsSheet(
  BuildContext context,
  WidgetRef ref,
  WorkoutSession session,
) async {
  var selected = session.sets.firstOrNull?.restSeconds ?? 90;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) => SafeArea(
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
              Text(
                ctx.tr.restSettingsTitle,
                style: Theme.of(
                  ctx,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(ctx.tr.restSettingsDescription),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: Text(
                  _formatRest(selected),
                  style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.sm,
                children: [
                  for (final preset in const [60, 90, 120, 150, 180])
                    ChoiceChip(
                      label: Text(_formatRest(preset)),
                      selected: selected == preset,
                      onSelected: (_) => setSheetState(() => selected = preset),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: selected >= 15
                        ? () => setSheetState(() => selected -= 15)
                        : null,
                    child: const Text('-15s'),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  OutlinedButton(
                    onPressed: selected < 600
                        ? () => setSheetState(() => selected += 15)
                        : null,
                    child: const Text('+15s'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: () async {
                  final controller = ref.read(
                    trazofitControllerProvider.notifier,
                  );
                  for (final exerciseId
                      in session.sets.map((set) => set.exerciseId).toSet()) {
                    await controller.updateWorkoutExerciseRest(
                      exerciseId,
                      selected,
                    );
                  }
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: Text(ctx.tr.doneAction),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<bool> _showDiscardWorkoutDialog(
  BuildContext context, {
  required Key confirmButtonKey,
}) async {
  final tr = context.tr;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final tokens = AppDecorations.tokens(ctx);
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      final softSurface = isDark
          ? AppColors.darkSurfaceElevated
          : AppColors.lightSurface;
      return AlertDialog(
        backgroundColor: tokens.background,
        title: Text(
          tr.discardWorkoutConfirmTitle,
          textAlign: TextAlign.center,
          style: Theme.of(
            ctx,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr.discardWorkoutConfirmMsg,
              textAlign: TextAlign.center,
              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                key: confirmButtonKey,
                style: TextButton.styleFrom(
                  backgroundColor: softSurface,
                  foregroundColor: AppDecorations.destructiveInk(ctx),
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(tr.discardWorkoutShortBtn),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                key: const ValueKey('cancel_discard_workout_button'),
                style: TextButton.styleFrom(
                  backgroundColor: softSurface,
                  foregroundColor: tokens.textPrimary,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(tr.cancel),
              ),
            ),
          ],
        ),
      );
    },
  );
  return confirmed == true;
}

Future<void> _confirmDiscardActiveWorkout(
  BuildContext context,
  WidgetRef ref,
) async {
  final confirmed = await _showDiscardWorkoutDialog(
    context,
    confirmButtonKey: const ValueKey('confirm_discard_active_workout_button'),
  );
  if (confirmed) {
    await ref.read(trazofitControllerProvider.notifier).discardWorkout();
    ref.read(restTimerProvider.notifier).skip();
    if (context.mounted) context.go(AppRoutes.routines);
  }
}

class _WorkoutMuscleLoad {
  const _WorkoutMuscleLoad(this.name, this.equivalentSets);

  final String name;
  final double equivalentSets;
}

class _WorkoutMuscleDistribution {
  const _WorkoutMuscleDistribution({
    required this.regionLevels,
    required this.muscles,
  });

  final Map<String, MuscleHeatLevel> regionLevels;
  final List<_WorkoutMuscleLoad> muscles;
}

_WorkoutMuscleDistribution _workoutMuscleDistribution(
  WorkoutSession session,
  TrazofitController controller,
) {
  final regionLoads = <String, double>{};
  final muscleLoads = <String, double>{};
  final muscleNames = <String, String>{};

  void addMuscle(String rawName, double amount) {
    final name = rawName.trim();
    if (name.isEmpty) return;
    final key = name.toLowerCase();
    muscleNames.putIfAbsent(key, () => name);
    muscleLoads[key] = (muscleLoads[key] ?? 0) + amount;
  }

  for (final set in session.sets.where((item) => item.completed)) {
    final exercise = controller.exerciseById(set.exerciseId);
    final (:primaryIds, :secondaryIds) = resolveSetSvgRegions(
      set: set,
      exercise: exercise,
    );
    final primaryNames = exercise != null
        ? (exercise.primaryMuscles.isNotEmpty
              ? exercise.primaryMuscles
              : [
                  exercise.target.trim().isNotEmpty
                      ? exercise.target
                      : exercise.muscleGroup.label,
                ])
        : [resolveExerciseMuscleGroup(set, null).label];
    final secondaryNames = exercise == null
        ? const <String>[]
        : exercise.secondaryMuscles
              .where(
                (name) => !primaryNames.any(
                  (primary) => primary.toLowerCase() == name.toLowerCase(),
                ),
              )
              .toList();

    for (final name in primaryNames) {
      addMuscle(name, 1);
    }
    for (final name in secondaryNames) {
      addMuscle(name, 0.5);
    }
    for (final id in primaryIds) {
      regionLoads[id] = (regionLoads[id] ?? 0) + 1;
    }
    for (final id in secondaryIds) {
      regionLoads[id] = (regionLoads[id] ?? 0) + 0.5;
    }
  }

  final regionLevels = {
    for (final id in allMuscleSvgIds)
      id: classifyMuscleHeatLevel(regionLoads[id] ?? 0),
  };
  final muscles =
      [
        for (final entry in muscleLoads.entries)
          _WorkoutMuscleLoad(muscleNames[entry.key]!, entry.value),
      ]..sort((a, b) {
        final byLoad = b.equivalentSets.compareTo(a.equivalentSets);
        return byLoad != 0 ? byLoad : a.name.compareTo(b.name);
      });

  return _WorkoutMuscleDistribution(
    regionLevels: regionLevels,
    muscles: muscles,
  );
}

Future<void> _showWorkoutMuscleDistribution(
  BuildContext context,
  _WorkoutMuscleDistribution distribution,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) =>
        _WorkoutMuscleDistributionSheet(distribution: distribution),
  );
}

class _WorkoutMuscleDistributionSheet extends StatelessWidget {
  const _WorkoutMuscleDistributionSheet({required this.distribution});

  final _WorkoutMuscleDistribution distribution;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final maxLoad = distribution.muscles.fold<double>(
      0,
      (maximum, item) => max(maximum, item.equivalentSets),
    );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.82,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr.muscleDistributionTitle,
                key: const ValueKey('muscle_distribution_sheet'),
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: AppSpacing.sm),
              MuscleMapWidget(
                heatmapLevels: distribution.regionLevels,
                height: 160,
                showLegend: true,
                showViewLabels: true,
              ),
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: distribution.muscles.isEmpty
                    ? Center(child: Text(tr.muscleDistributionEmpty))
                    : ListView.separated(
                        itemCount: distribution.muscles.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (ctx, index) {
                          final item = distribution.muscles[index];
                          final group = MuscleGroup.values
                              .where((value) => value.name == item.name)
                              .firstOrNull;
                          final label = group == null
                              ? item.name
                              : tr.muscleGroupLocalized(group);
                          return Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Expanded(
                                flex: 4,
                                child: LinearProgressIndicator(
                                  value: maxLoad == 0
                                      ? 0
                                      : item.equivalentSets / maxLoad,
                                  color: AppColors.dataLime,
                                  backgroundColor: AppDecorations.progressTrack(
                                    ctx,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              SizedBox(
                                width: 38,
                                child: Text(
                                  formatCompactLocaleNumber(
                                    item.equivalentSets,
                                    decimals: 1,
                                    isEnglish: tr.isEnglish,
                                  ),
                                  textAlign: TextAlign.end,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkoutOverview extends StatefulWidget {
  const _WorkoutOverview({
    required this.session,
    required this.muscleDistribution,
    required this.onShowMuscles,
  });

  final WorkoutSession session;
  final _WorkoutMuscleDistribution muscleDistribution;
  final VoidCallback onShowMuscles;

  @override
  State<_WorkoutOverview> createState() => _WorkoutOverviewState();
}

class _WorkoutOverviewState extends State<_WorkoutOverview> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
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
    final tr = context.tr;
    final theme = Theme.of(context);
    final secondary = theme.colorScheme.onSurfaceVariant;

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: LinearProgressIndicator(
            key: const ValueKey('workout_progress'),
            minHeight: 3,
            value: session.progress,
            backgroundColor: AppDecorations.progressTrack(context),
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _WorkoutMetric(
                label: tr.duration,
                value: formatDuration(session.elapsed),
              ),
            ),
            Expanded(
              child: _WorkoutMetric(
                label: tr.volume,
                value:
                    '${formatGroupedInt(session.totalVolume.round(), isEnglish: tr.isEnglish)} kg',
              ),
            ),
            Expanded(
              child: _WorkoutMetric(
                label: tr.sets,
                value: '${session.completedSets}/${session.totalSets}',
                valueKey: const ValueKey('workout_completed_sets'),
              ),
            ),
            InkWell(
              key: const ValueKey('mini_muscle_map_button'),
              onTap: widget.onShowMuscles,
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 68,
                height: 64,
                child: MuscleMapWidget(
                  heatmapLevels: widget.muscleDistribution.regionLevels,
                  height: 58,
                  showLegend: false,
                  showViewLabels: false,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Semantics(
          label: tr.muscleDistributionTitle,
          child: Text(
            tr.muscleDistributionTitle,
            style: theme.textTheme.labelSmall?.copyWith(
              color: secondary,
              fontSize: 9,
            ),
          ),
        ),
      ],
    );
  }
}

class _WorkoutMetric extends StatelessWidget {
  const _WorkoutMetric({
    required this.label,
    required this.value,
    this.valueKey,
  });

  final String label;
  final String value;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          key: valueKey,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

enum _WorkoutExerciseAction {
  repRange,
  rest,
  warmup,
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
    final targetRepRange =
        (effectiveMinReps != null && effectiveMaxReps != null)
        ? WorkoutRepRange(min: effectiveMinReps, max: effectiveMaxReps)
        : null;
    final canRemoveSet = sets.length > 1;
    final weightedIds = state.activeSession?.weightedExerciseIds ?? const [];
    final hasBallastEnabled =
        !exercise.isBodyweight ||
        weightedIds.contains(exercise.id) ||
        sets.any((s) => s.weightKg > 0);
    final isBodyweightOnly = exercise.isBodyweight && !hasBallastEnabled;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: ValueKey(
                      'workout_exercise_animation_tap_${exercise.id}',
                    ),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _showExerciseAnimationSheet(
                      context,
                      exercise: exercise,
                      language: language,
                    ),
                    child: Tooltip(
                      message: tr.viewExerciseAnimationTooltip,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            _ExerciseThumb(exercise: exercise),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                exercise.nameForLanguage(language),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              PopupMenuButton<_WorkoutExerciseAction>(
                key: ValueKey('exercise_menu_${exercise.id}'),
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
                    case _WorkoutExerciseAction.rest:
                      await _showEditRestSheet(context, ref, first.restSeconds);
                    case _WorkoutExerciseAction.warmup:
                      await controller.addWorkoutSet(
                        exerciseId: exercise.id,
                        isWarmup: true,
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
                    child: Text(tr.editRepRangeAction),
                  ),
                  PopupMenuItem(
                    value: _WorkoutExerciseAction.rest,
                    child: Text(tr.changeRestTitle),
                  ),
                  PopupMenuItem(
                    value: _WorkoutExerciseAction.warmup,
                    child: Text(tr.addWarmupSetAction),
                  ),
                  if (exercise.isBodyweight)
                    PopupMenuItem(
                      value: _WorkoutExerciseAction.weightedBallast,
                      child: Text(
                        isBodyweightOnly
                            ? tr.addBallastAction
                            : tr.useBodyweightOnlyAction,
                      ),
                    ),
                  PopupMenuItem(
                    value: _WorkoutExerciseAction.reorder,
                    child: Text(tr.reorderExercisesAction),
                  ),
                  PopupMenuItem(
                    value: _WorkoutExerciseAction.replace,
                    child: Text(tr.replaceExerciseAction),
                  ),
                  PopupMenuItem(
                    value: _WorkoutExerciseAction.remove,
                    child: Text(
                      tr.removeExerciseAction,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 32,
                  child: Text(
                    tr.setColumnLabel,
                    maxLines: 1,
                    softWrap: false,
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(fontSize: 9),
                  ),
                ),
                const SizedBox(width: 4),
                SizedBox(
                  width: 58,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.center,
                    child: Text(
                      tr.previousColumnLabel,
                      maxLines: 1,
                      softWrap: false,
                      style: Theme.of(
                        context,
                      ).textTheme.labelSmall?.copyWith(fontSize: 9),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Expanded(
                  flex: 3,
                  child: Text('KG', style: TextStyle(fontSize: 11)),
                ),
                const Expanded(
                  flex: 3,
                  child: Text('REPS', style: TextStyle(fontSize: 11)),
                ),
                const SizedBox(width: 54),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          ...sets.map(
            (set) => _SetRow(
              key: ValueKey(set.id),
              set: set,
              canRemove: canRemoveSet,
              originalIndex: state.activeSession!.sets.indexWhere(
                (item) => item.id == set.id,
              ),
              targetRepRange: targetRepRange,
              isBodyweightOnly: isBodyweightOnly,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => controller.addWorkoutSet(
                exerciseId: exercise.id,
                isWarmup: false,
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(tr.addSetAction),
            ),
          ),
          const Divider(height: AppSpacing.lg),
        ],
      ),
    );
  }

  Future<void> _showExerciseAnimationSheet(
    BuildContext context, {
    required Exercise exercise,
    required String language,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final tr = ctx.tr;
        final primaryMuscles = exercise.primaryMuscles
            .where((m) => m.trim().isNotEmpty)
            .toList();
        final instructions = exercise.instructionsForLanguage(language);

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            exercise.nameForLanguage(language),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            exercise.equipment.trim().isNotEmpty
                                ? '${tr.exerciseAnimationLabel} · ${exercise.equipment}'
                                : tr.exerciseAnimationLabel,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('close_exercise_animation_sheet'),
                      tooltip: tr.closeAction,
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  height: 230,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppDecorations.tokens(ctx).border,
                    ),
                  ),
                  child: ExerciseMediaImage(
                    key: ValueKey('exercise_animation_media_${exercise.id}'),
                    exercise: exercise,
                    width: double.infinity,
                    height: 230,
                    fit: BoxFit.contain,
                    showAnimation: true,
                    borderRadius: 15,
                  ),
                ),
                if (primaryMuscles.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: primaryMuscles
                        .map(
                          (muscle) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: AppDecorations.limePill(
                              ctx,
                              radius: 10,
                            ),
                            child: Text(
                              muscle,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppDecorations.onLime(ctx),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
                if (instructions.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  ...instructions.take(4).map(
                        (step) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '• ',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  step,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                ],
              ],
            ),
          ),
        );
      },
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
                      onReorderItem: (oldIndex, newIndex) {
                        setSheetState(() {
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
    final exercises = ref.read(trazofitControllerProvider).exercises;
    await _showWorkoutExercisePicker(
      context,
      exercises: exercises,
      language: language,
      title: context.tr.replaceExerciseAction,
      excludedExerciseIds: {exercise.id},
      onSelected: (candidate) => ref
          .read(trazofitControllerProvider.notifier)
          .replaceWorkoutExercise(
            oldExerciseId: exercise.id,
            newExercise: candidate,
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
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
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
    required this.originalIndex,
    this.targetRepRange,
    this.isBodyweightOnly = false,
  });

  final WorkoutSetEntry set;
  final bool canRemove;
  final int originalIndex;
  final WorkoutRepRange? targetRepRange;
  final bool isBodyweightOnly;

  @override
  ConsumerState<_SetRow> createState() => _SetRowState();
}

class _SetRowState extends ConsumerState<_SetRow> {
  static const double _deleteRevealWidth = 132.0;

  late final TextEditingController _weightController;
  late final TextEditingController _repsController;
  final FocusNode _weightFocusNode = FocusNode();
  final FocusNode _repsFocusNode = FocusNode();
  bool _isCompletingSet = false;
  double _dragOffset = 0.0;
  bool _isDragging = false;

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
    if (!widget.canRemove && _dragOffset != 0.0) {
      _dragOffset = 0.0;
      _isDragging = false;
    } else if (oldWidget.set.id != widget.set.id) {
      _dragOffset = 0.0;
      _isDragging = false;
    }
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

  Future<void> _deleteSet(WorkoutSetEntry set) async {
    if (!widget.canRemove) return;
    if (mounted) {
      setState(() {
        _isDragging = false;
        _dragOffset = 0.0;
      });
    }
    final tr = context.tr;
    final controller = ref.read(trazofitControllerProvider.notifier);
    final messenger = ScaffoldMessenger.maybeOf(context);
    await controller.removeWorkoutSet(set.id);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(tr.seriesDeleted),
          action: SnackBarAction(
            label: tr.undoAction,
            onPressed: () => unawaited(
              controller.restoreWorkoutSet(
                set,
                originalIndex: widget.originalIndex,
              ),
            ),
          ),
        ),
      );
  }

  void _showCompletionRejected() {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(context.tr.completeSetFailedError)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final t = AppDecorations.tokens(context);
    final set = widget.set;
    final rowColor = set.completed
        ? AppColors.dataLime.withValues(alpha: 0.12)
        : Colors.transparent;

    final controller = ref.read(trazofitControllerProvider.notifier);
    final previous = controller.getPreviousExerciseSet(
      set.exerciseId,
      set.setNumber,
    );
    final previousWeight = previous == null || widget.isBodyweightOnly
        ? null
        : formatCompactLocaleNumber(
            previous.weightKg,
            decimals: 1,
            isEnglish: context.tr.isEnglish,
          );
    final previousReps = previous?.reps.toString();
    final previousLabel = previous == null
        ? '—'
        : widget.isBodyweightOnly && previous.weightKg <= 0
        ? '${context.tr.bodyweightBadge}×${previous.reps}'
        : '${previousWeight ?? '—'}×${previous.reps}';
    final targetRange = !set.isWarmup ? widget.targetRepRange : null;
    final hintLabel = targetRange?.label;
    final repsHintFontSize = hintLabel != null && hintLabel.length > 3
        ? 12.5
        : 15.0;

    return KeyedSubtree(
      key: ValueKey('dismiss_set_${set.id}'),
      child: ClipRect(
        child: Stack(
          children: [
            if (widget.canRemove && _dragOffset < -2)
              Positioned.fill(
                child: Container(
                  margin: const EdgeInsets.only(bottom: 2),
                  color: AppDecorations.destructiveFill(context),
                  alignment: Alignment.centerRight,
                  child: Semantics(
                    button: true,
                    label: context.tr.deleteSetAction,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: ValueKey('delete_set_action_${set.id}'),
                        onTap: () => _deleteSet(set),
                        child: Container(
                          width: _deleteRevealWidth,
                          height: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                          ),
                          alignment: Alignment.center,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.delete_outline_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  context.tr.deleteSetAction,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(end: _dragOffset),
              duration: _isDragging
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              builder: (context, offset, child) {
                return Transform.translate(
                  offset: Offset(offset, 0),
                  child: child,
                );
              },
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: widget.canRemove
                    ? (_) => setState(() => _isDragging = true)
                    : null,
                onHorizontalDragUpdate: widget.canRemove
                    ? (details) {
                        setState(() {
                          _dragOffset = (_dragOffset + details.delta.dx).clamp(
                            -_deleteRevealWidth,
                            0.0,
                          );
                        });
                      }
                    : null,
                onHorizontalDragEnd: widget.canRemove
                    ? (details) {
                        final velocity = details.primaryVelocity ?? 0;
                        final shouldOpen =
                            velocity < -250 ||
                            _dragOffset <= -(_deleteRevealWidth * 0.35);
                        setState(() {
                          _isDragging = false;
                          _dragOffset = shouldOpen ? -_deleteRevealWidth : 0.0;
                        });
                      }
                    : null,
                onHorizontalDragCancel: widget.canRemove
                    ? () => setState(() {
                        _isDragging = false;
                        _dragOffset =
                            _dragOffset <= -(_deleteRevealWidth * 0.35)
                            ? -_deleteRevealWidth
                            : 0.0;
                      })
                    : null,
                onTap: _dragOffset < -2
                    ? () => setState(() {
                        _isDragging = false;
                        _dragOffset = 0.0;
                      })
                    : null,
                child: ColoredBox(
                  color: t.background,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.only(bottom: 2),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(color: rowColor),
                    child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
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
                const SizedBox(width: 4),
                SizedBox(
                  width: 58,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.center,
                    child: Text(
                      previousLabel,
                      maxLines: 1,
                      softWrap: false,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 9,
                        color: theme.colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.65,
                        ),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                if (widget.isBodyweightOnly)
                  SizedBox(
                    key: ValueKey('bodyweight_badge_${set.id}'),
                    width: 44,
                    height: 44,
                    child: Center(
                      child: Text(
                        context.tr.bodyweightBadge,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: theme.colorScheme.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  )
                else
                  Expanded(
                    flex: 3,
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
                        hintText: previousWeight,
                        hintStyle: TextStyle(
                          color: theme.colorScheme.onSurfaceVariant.withValues(
                            alpha: 0.55,
                          ),
                          fontWeight: FontWeight.w500,
                        ),
                        fillColor: isDark ? t.surface : t.background,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                      ),
                      onChanged: (value) => ref
                          .read(trazofitControllerProvider.notifier)
                          .updateWorkoutSet(
                            setId: set.id,
                            weightKg:
                                double.tryParse(value.replaceAll(',', '.')) ??
                                0,
                          ),
                    ),
                  ),
                const SizedBox(width: 4),
                Expanded(
                  flex: 3,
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
                      hintText: hintLabel ?? previousReps,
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
                        SnackBar(
                          content: Text(context.tr.enterValidWeightError),
                        ),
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
                                  label: tr.useTargetRepsAction(
                                    targetRange.max,
                                  ),
                                  onPressed: () async {
                                    FocusManager.instance.primaryFocus
                                        ?.unfocus();
                                    final rest = await ref
                                        .read(
                                          trazofitControllerProvider.notifier,
                                        )
                                        .completeWorkoutSet(
                                          currentSet.id,
                                          parsedWeight,
                                          targetRange.max,
                                        );
                                    if (rest == null) {
                                      _showCompletionRejected();
                                      return;
                                    }
                                    if (mounted) {
                                      _repsController.text =
                                          '${targetRange.max}';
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
                      final rest = wasCompleted
                          ? await ref
                                .read(trazofitControllerProvider.notifier)
                                .toggleSetCompleted(currentSet.id)
                          : await ref
                                .read(trazofitControllerProvider.notifier)
                                .completeWorkoutSet(
                                  currentSet.id,
                                  parsedWeight,
                                  parsedReps,
                                );
                      if (!wasCompleted && rest == null) {
                        _showCompletionRejected();
                        return;
                      }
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
              ],
            ),
          ],
        ),
      ),
    ),
  ),
  ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSetOptionsSheet(
    BuildContext context,
    WidgetRef ref,
    WorkoutSetEntry set,
  ) async {
    final tr = context.tr;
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
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}

class _ActiveWorkoutRestBar extends ConsumerWidget {
  const _ActiveWorkoutRestBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rest = ref.watch(restTimerProvider);
    if (!rest.active) {
      return const SizedBox.shrink();
    }
    return _RestBar(rest: rest);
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
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: AppDecorations.tokens(context).border),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            children: [
              TextButton(
                key: const ValueKey('rest_minus_15'),
                onPressed: () => controller.addSeconds(-15),
                child: const Text('-15 s'),
              ),
              Expanded(
                child: Text(
                  rest.label,
                  key: const ValueKey('rest_timer_value'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              TextButton(
                key: const ValueKey('rest_plus_15'),
                onPressed: () => controller.addSeconds(15),
                child: const Text('+15 s'),
              ),
              TextButton(
                key: const ValueKey('rest_skip'),
                onPressed: controller.skip,
                child: Text(context.tr.skipRestAction),
              ),
            ],
          ),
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
      .where(
        (item) =>
            item.completed &&
            (item.reps > 0 || item.durationSeconds > 0 || item.distanceKm > 0),
      )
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
  if (reps <= 0 && item.bestSet.durationSeconds > 0) {
    final durLabel = formatSummaryDuration(
      Duration(seconds: item.bestSet.durationSeconds),
    );
    return item.completedSets > 1
        ? '${item.completedSets}×$durLabel'
        : durLabel;
  }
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

class _WorkoutSummaryRecord {
  const _WorkoutSummaryRecord({
    required this.exerciseName,
    required this.metric,
    required this.value,
  });

  final String exerciseName;
  final String metric;
  final String value;
}

List<_WorkoutSummaryRecord> _buildWorkoutSummaryRecords({
  required WorkoutSession session,
  required List<WorkoutSession> sessions,
  required List<PersonalRecord> records,
  required AppTranslations tr,
}) {
  final targetTime = session.completedAt ?? session.startedAt;
  final previousSessions = sessions.where((other) {
    if (other.id == session.id) return false;
    final otherTime = other.completedAt ?? other.startedAt;
    return otherTime.isBefore(targetTime) ||
        (otherTime.isAtSameMomentAs(targetTime) &&
            other.startedAt.isBefore(session.startedAt));
  });
  final workingSets = session.sets
      .where((set) => set.completed && !set.isWarmup && set.reps > 0)
      .toList();
  final groupedSets = <String, List<WorkoutSetEntry>>{};
  for (final set in workingSets) {
    final key = set.exerciseId.isNotEmpty ? set.exerciseId : set.exerciseName;
    groupedSets.putIfAbsent(key, () => []).add(set);
  }

  final rows = <_WorkoutSummaryRecord>[];
  for (final entry in groupedSets.entries) {
    final exerciseName = entry.value.first.exerciseName;
    final hasPreviousHistory = previousSessions.any(
      (previous) => previous.sets.any(
        (set) =>
            set.completed &&
            !set.isWarmup &&
            set.reps > 0 &&
            (set.exerciseId.isNotEmpty ? set.exerciseId : set.exerciseName) ==
                entry.key,
      ),
    );
    if (!hasPreviousHistory) {
      final bestSet = entry.value.reduce((best, current) {
        return current.volume > best.volume ? current : best;
      });
      rows.add(
        _WorkoutSummaryRecord(
          exerciseName: exerciseName,
          metric: tr.firstTimeLabel,
          value: bestSet.weightKg > 0
              ? '${formatCompactLocaleNumber(bestSet.weightKg, decimals: 1, isEnglish: tr.isEnglish)} kg × ${bestSet.reps}'
              : tr.repRangeChipLabel('${bestSet.reps}'),
        ),
      );
      continue;
    }

    for (final record in records.where((item) {
      return (item.exerciseId.isNotEmpty
              ? item.exerciseId
              : item.exerciseName) ==
          entry.key;
    })) {
      rows.add(
        _WorkoutSummaryRecord(
          exerciseName: exerciseName,
          metric: tr.recordMetricLabel(record.type),
          value: record.value,
        ),
      );
    }
  }
  return rows;
}

class WorkoutSummaryPage extends ConsumerStatefulWidget {
  const WorkoutSummaryPage({super.key, required this.sessionId});

  final String sessionId;

  @override
  ConsumerState<WorkoutSummaryPage> createState() => _WorkoutSummaryPageState();
}

class _WorkoutSummaryPageState extends ConsumerState<WorkoutSummaryPage> {
  final GlobalKey _shareCardKey = GlobalKey();
  final _picker = ImagePicker();
  late final TextEditingController _titleController;
  late final TextEditingController _commentController;
  late final DateTime _frozenEndAt;
  String _photoPath = '';
  bool _isSaving = false;
  bool _isSharing = false;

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
    final muscleDistribution = _workoutMuscleDistribution(session, controller);
    final summaryRecords = _buildWorkoutSummaryRecords(
      session: session,
      sessions: state.completedSessions,
      records: sessionPrs,
      tr: tr,
    );
    final streakSessions = _isPendingSave
        ? [
            ...state.completedSessions,
            session.copyWith(completedAt: _frozenEndAt),
          ]
        : state.completedSessions;
    final streakWeeks = calculateWeeklyWorkoutStreak(streakSessions);
    final cardBorder = isDark
        ? AppColors.darkBorder
        : AppColors.ink.withValues(alpha: 0.14);
    final onLimeColor = AppDecorations.onLime(context);
    final localStarted = session.startedAt.toLocal();
    final dateText =
        '${localStarted.day.toString().padLeft(2, '0')}/${localStarted.month.toString().padLeft(2, '0')}/${localStarted.year}';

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
            RepaintBoundary(
              key: _shareCardKey,
              child: Column(
                children: [
                  // Compact summary content is also the single share image.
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
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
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
                              suffixIcon: const Icon(
                                Icons.edit_outlined,
                                size: 18,
                              ),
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
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    '${tr.weeklyStreakTitle}: $streakWeeks ${tr.consecutiveWeeksLabel(streakWeeks)}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: AppDecorations.primaryCard(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr.muscleMapTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        MuscleMapWidget(
                          heatmapLevels: muscleDistribution.regionLevels,
                          height: 118,
                          showLegend: false,
                          showViewLabels: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppDecorations.primaryCard(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr.recordsLabel,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        if (summaryRecords.isEmpty)
                          Text(
                            tr.noRecordsLabel,
                            style: TextStyle(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          )
                        else
                          ...summaryRecords.asMap().entries.map((entry) {
                            final index = entry.key;
                            final record = entry.value;
                            return Column(
                              children: [
                                if (index > 0)
                                  Divider(color: cardBorder, height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 5,
                                      child: Text(
                                        record.exerciseName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 4,
                                      child: Text(
                                        record.metric,
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Expanded(
                                      flex: 4,
                                      child: Text(
                                        record.value,
                                        textAlign: TextAlign.end,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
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
                ],
              ),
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
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isSharing
                          ? null
                          : () => _shareSummaryImage(session.routineName),
                      icon: _isSharing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.image_outlined, size: 18),
                      label: Text(tr.shareImageBtn),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _copySummaryText(
                        session: session,
                        elapsed: elapsed,
                        metrics: metrics,
                        records: summaryRecords,
                        streakWeeks: streakWeeks,
                        tr: tr,
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: Text(tr.copyTextBtn),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('summary_save_workout_button'),
                  onPressed: _isSaving ? null : () => _saveSummary(session),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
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
                const SizedBox(height: 12),
                TextButton.icon(
                  key: const ValueKey('summary_discard_workout_button'),
                  onPressed: _isSaving
                      ? null
                      : () => _confirmDiscardWorkout(context),
                  icon: const Icon(Icons.delete_outline_rounded, size: 17),
                  label: Text(tr.discardWorkoutBtn),
                  style: TextButton.styleFrom(
                    foregroundColor: AppDecorations.destructiveInk(context),
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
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
    final confirmed = await _showDiscardWorkoutDialog(
      context,
      confirmButtonKey: const ValueKey('confirm_discard_summary_workout_button'),
    );
    if (confirmed) {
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

  Future<void> _shareSummaryImage(String sessionTitle) async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    final tr = context.tr;
    try {
      final boundary =
          _shareCardKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Workout summary image is not rendered.');
      }
      final image = await boundary.toImage(pixelRatio: 2.5);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data == null) {
        throw StateError('Failed to encode workout summary image.');
      }
      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}/trazofit_workout_${widget.sessionId}_summary.png',
      );
      await file.writeAsBytes(data.buffer.asUint8List());
      await Share.shareXFiles([
        XFile(file.path),
      ], text: '$sessionTitle — TRAZOFIT');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${tr.shareImageError} ($error)')));
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  Future<void> _copySummaryText({
    required WorkoutSession session,
    required Duration elapsed,
    required WorkoutSummaryMetrics metrics,
    required List<_WorkoutSummaryRecord> records,
    required int streakWeeks,
    required AppTranslations tr,
  }) async {
    final text = StringBuffer()
      ..writeln('${session.routineName} — TRAZOFIT')
      ..writeln(
        '${formatSummaryDuration(elapsed)} · ${formatSummaryVolume(metrics.totalVolumeKg, isEnglish: tr.isEnglish)} · ${metrics.completedSetsCount} ${tr.setsUnit}',
      )
      ..writeln(
        '${tr.weeklyStreakTitle}: $streakWeeks ${tr.consecutiveWeeksLabel(streakWeeks)}',
      )
      ..writeln('${tr.recordsLabel}:');
    if (records.isEmpty) {
      text.writeln(tr.noRecordsLabel);
    } else {
      for (final record in records) {
        text.writeln(
          '• ${record.exerciseName} — ${record.metric} — ${record.value}',
        );
      }
    }
    await Clipboard.setData(ClipboardData(text: text.toString().trim()));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(tr.workoutSummaryCopied)));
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
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(context.tr.workoutSavedNotice)),
            );
          }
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
