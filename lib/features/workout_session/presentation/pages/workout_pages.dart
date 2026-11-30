import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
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
            child: const Text('Finalizar'),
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
              label: const Text('Finalizar entrenamiento'),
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
      final discard = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Sesión vacía'),
          content: const Text(
            'No has completado ninguna serie. No se pueden guardar entrenamientos vacíos en el historial.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Seguir entrenando'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Descartar sesión'),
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

    final completed = await ref.read(trazofitControllerProvider.notifier).finishWorkout();
    ref.read(restTimerProvider.notifier).skip();
    if (!context.mounted || completed == null) {
      return;
    }
    context.go('/workout/summary/${completed.id}');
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

class WorkoutSummaryPage extends ConsumerStatefulWidget {
  const WorkoutSummaryPage({super.key, required this.sessionId});

  final String sessionId;

  @override
  ConsumerState<WorkoutSummaryPage> createState() => _WorkoutSummaryPageState();
}

class _WorkoutSummaryPageState extends ConsumerState<WorkoutSummaryPage> {
  final _picker = ImagePicker();
  late final TextEditingController _commentController;
  String _photoPath = '';

  @override
  void initState() {
    super.initState();
    final session = ref
        .read(trazofitControllerProvider)
        .completedSessions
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
    final session = ref
        .watch(trazofitControllerProvider)
        .completedSessions
        .where((item) => item.id == widget.sessionId)
        .firstOrNull;

    if (session == null) {
      return const Scaffold(
        body: EmptyState(
          title: 'Resumen no encontrado',
          message: 'No existe este entrenamiento.',
        ),
      );
    }

    final milestone = _volumeMilestoneFor(session.totalVolume);
    final exerciseSummary = _exerciseSummary(session);

    return Scaffold(
      appBar: AppBar(title: const Text('Resumen final')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: [
            Text(
              session.routineName,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${session.startedAt.day}/${session.startedAt.month}/${session.startedAt.year} · ${formatDuration(session.elapsed)}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              height: 290,
              child: PageView(
                controller: PageController(viewportFraction: 0.9),
                padEnds: false,
                children: [
                  _SummarySlide(
                    child: _OverviewCard(session: session),
                  ),
                  _SummarySlide(
                    child: _PersonalRecordsCard(records: session.personalRecords),
                  ),
                  _SummarySlide(
                    child: _VolumeMilestoneCard(milestone: milestone, session: session),
                  ),
                  _SummarySlide(
                    child: _ExercisesDoneCard(summary: exerciseSummary),
                  ),
                  _SummarySlide(
                    child: _ShareCard(
                      photoPath: _photoPath,
                      commentController: _commentController,
                      onPickCamera: () => _pickPhoto(ImageSource.camera),
                      onPickGallery: () => _pickPhoto(ImageSource.gallery),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _saveSummary(context, session),
                icon: const Icon(Icons.check),
                label: const Text('Guardar entrenamiento'),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () => context.go(AppRoutes.history),
              child: const Text('Ir al historial'),
            ),
          ],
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

  Future<void> _saveSummary(
    BuildContext context,
    WorkoutSession session,
  ) async {
    await ref.read(trazofitControllerProvider.notifier).updateCompletedWorkoutDetails(
          sessionId: session.id,
          photoPath: _photoPath,
          comment: _commentController.text.trim(),
        );
    if (mounted) {
      context.go(AppRoutes.history);
    }
  }
}

class _SummarySlide extends StatelessWidget {
  const _SummarySlide({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.md),
      child: child,
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.session});

  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Resumen general',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: AppSpacing.lg),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: AppSpacing.sm,
                mainAxisSpacing: AppSpacing.sm,
                childAspectRatio: 1.3,
                children: [
                  MetricCard(
                    title: 'Duración',
                    value: formatDuration(session.elapsed),
                    icon: Icons.timer_outlined,
                  ),
                  MetricCard(
                    title: 'Volumen',
                    value: '${session.totalVolume.round()} kg',
                    icon: Icons.fitness_center,
                  ),
                  MetricCard(
                    title: 'Series',
                    value: '${session.completedSets}',
                    icon: Icons.check_circle_outline,
                  ),
                  MetricCard(
                    title: 'Ejercicios',
                    value: '${session.sets.map((set) => set.exerciseId).toSet().length}',
                    icon: Icons.view_list_outlined,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonalRecordsCard extends StatelessWidget {
  const _PersonalRecordsCard({required this.records});

  final List<PersonalRecord> records;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Récords personales',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: AppSpacing.md),
            if (records.isEmpty)
              Expanded(
                child: Center(
                  child: Text(
                    'Hoy no ha caído PR, pero el trabajo cuenta igual.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.separated(
                  itemBuilder: (context, index) {
                    final record = records[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.emoji_events_outlined,
                        color: AppColors.warning,
                      ),
                      title: Text(record.highlight),
                      subtitle: Text(record.exerciseName),
                      trailing: Text(
                        record.value,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    );
                  },
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemCount: records.length,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _VolumeMilestoneCard extends StatelessWidget {
  const _VolumeMilestoneCard({
    required this.milestone,
    required this.session,
  });

  final _VolumeMilestone milestone;
  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Comparación de volumen',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const Spacer(),
            Text(
              '${session.totalVolume.round()} kg',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Hoy has movido el equivalente a ${milestone.name}.',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              milestone.message,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Text(
                    milestone.emoji,
                    style: const TextStyle(fontSize: 28),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      milestone.label,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExercisesDoneCard extends StatelessWidget {
  const _ExercisesDoneCard({required this.summary});

  final List<_ExerciseSummary> summary;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ejercicios realizados',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: ListView.separated(
                itemBuilder: (context, index) {
                  final item = summary[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(item.exerciseName),
                    subtitle: Text('${item.completedSets} series completadas'),
                    trailing: Text(
                      '${item.volume.round()} kg',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  );
                },
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemCount: summary.length,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareCard extends StatelessWidget {
  const _ShareCard({
    required this.photoPath,
    required this.commentController,
    required this.onPickCamera,
    required this.onPickGallery,
  });

  final String photoPath;
  final TextEditingController commentController;
  final VoidCallback onPickCamera;
  final VoidCallback onPickGallery;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Foto y notas del entreno',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: ListView(
                children: [
                  if (photoPath.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      child: Image.file(
                        File(photoPath),
                        height: 132,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    )
                  else
                    Container(
                      height: 132,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                      alignment: Alignment.center,
                      child: const Text('Añade una foto de tu entrenamiento.'),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onPickGallery,
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Galería'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onPickCamera,
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: const Text('Cámara'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: commentController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Notas de la sesión',
                      hintText: 'Sensaciones, pesos, cambios o fatiga...',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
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

class _ExerciseSummary {
  const _ExerciseSummary({
    required this.exerciseName,
    required this.completedSets,
    required this.volume,
  });

  final String exerciseName;
  final int completedSets;
  final double volume;
}

List<_ExerciseSummary> _exerciseSummary(WorkoutSession session) {
  final grouped = <String, List<WorkoutSetEntry>>{};
  for (final set in session.sets.where((item) => item.completed)) {
    grouped.putIfAbsent(set.exerciseName, () => []).add(set);
  }
  return grouped.entries
      .map(
        (entry) => _ExerciseSummary(
          exerciseName: entry.key,
          completedSets: entry.value.length,
          volume: entry.value.fold<double>(0, (sum, item) => sum + item.volume),
        ),
      )
      .toList();
}

class _VolumeMilestone {
  const _VolumeMilestone({
    required this.label,
    required this.name,
    required this.message,
    required this.emoji,
  });

  final String label;
  final String name;
  final String message;
  final String emoji;
}

_VolumeMilestone _volumeMilestoneFor(double volume) {
  if (volume >= 100000) {
    return const _VolumeMilestone(
      label: 'Nivel leyenda',
      name: 'un avión pequeño',
      message: 'No ha sido solo un entreno: hoy has movido una barbaridad seria.',
      emoji: '✈️',
    );
  }
  if (volume >= 50000) {
    return const _VolumeMilestone(
      label: 'Sesión monstruosa',
      name: 'un yate',
      message: 'Has hecho un trabajo de mucho tonelaje. Esto ya son palabras mayores.',
      emoji: '🛥️',
    );
  }
  if (volume >= 20000) {
    return const _VolumeMilestone(
      label: 'Muy pesado',
      name: 'un helicóptero',
      message: 'Aquí ya no hablamos de una sesión normal. Hoy ha habido tajo del bueno.',
      emoji: '🚁',
    );
  }
  if (volume >= 10000) {
    return const _VolumeMilestone(
      label: 'Día potente',
      name: 'un camión',
      message: 'Sesión seria, densa y con bastante trabajo útil dentro.',
      emoji: '🚛',
    );
  }
  if (volume >= 6000) {
    return const _VolumeMilestone(
      label: 'Buen tonelaje',
      name: 'una camioneta',
      message: 'Muy buena sesión. Aquí ya se nota claramente el volumen acumulado.',
      emoji: '🚐',
    );
  }
  if (volume >= 4000) {
    return const _VolumeMilestone(
      label: 'Consistencia fuerte',
      name: 'un SUV',
      message: 'Suma muy sólida. No es espectáculo: es trabajo que construye.',
      emoji: '🚙',
    );
  }
  if (volume >= 1500) {
    return const _VolumeMilestone(
      label: 'Buen día',
      name: 'un coche pequeño',
      message: 'Sesión limpia y útil. Vas acumulando base de la buena.',
      emoji: '🚗',
    );
  }
  if (volume >= 500) {
    return const _VolumeMilestone(
      label: 'Has sumado',
      name: 'una moto',
      message: 'Cada sesión cuenta. Hoy has dejado trabajo hecho y eso importa.',
      emoji: '🏍️',
    );
  }
  return const _VolumeMilestone(
    label: 'Primeras vueltas',
    name: 'un calentamiento con intención',
    message: 'No todo va de tonelaje. Lo importante es seguir apareciendo y sumar.',
    emoji: '🔥',
  );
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
