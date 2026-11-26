import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../../shared/widgets/exercise_media_image.dart';
import '../../../home/presentation/controllers/app_controller.dart';

class RoutinesPage extends ConsumerStatefulWidget {
  const RoutinesPage({super.key});

  @override
  ConsumerState<RoutinesPage> createState() => _RoutinesPageState();
}

class _RoutinesPageState extends ConsumerState<RoutinesPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
    final tr = ref.watch(appTranslationsProvider);
    final routines = state.routines;
    final filtered = routines.where((routine) {
      final query = _query.trim().toLowerCase();
      if (query.isEmpty) return true;
      return '${routine.name} ${routine.notes}'.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(tr.routinesTitle),
        actions: [
          IconButton(
            tooltip: tr.newRoutine,
            onPressed: () => context.push(AppRoutes.newRoutine),
            icon: const Icon(Icons.add),
          ),
        ],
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
            _PremiumSearchField(
              controller: _search,
              hintText: tr.searchRoutineHint,
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (!state.bootstrapped)
              const _RoutineSkeletonList()
            else if (routines.isEmpty)
              EmptyState(
                title: tr.noRoutinesTitle,
                message: tr.noRoutinesMsg,
                action: FilledButton(
                  onPressed: () => context.push(AppRoutes.newRoutine),
                  child: Text(tr.createRoutine),
                ),
              )
            else if (filtered.isEmpty)
              EmptyState(
                title: tr.noResultsTitle,
                message: tr.noResultsMsg,
              )
            else
              ...filtered.map(
                (routine) => _RoutineListCard(routine: routine),
              ),
          ],
        ),
      ),
    );
  }
}

class _RoutineListCard extends StatelessWidget {
  const _RoutineListCard({required this.routine});

  final Routine routine;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: _premiumCardDecoration(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: () => context.push('/routines/${routine.id}'),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    routine.isTemplate ? Icons.auto_awesome : Icons.list_alt,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        routine.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.tr.isEnglish
                            ? '${routine.exercises.length} exercises · ${routine.totalSets} sets'
                            : '${routine.exercises.length} ejercicios · ${routine.totalSets} series',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RoutineDetailPage extends ConsumerWidget {
  const RoutineDetailPage({super.key, required this.routineId});

  final String routineId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(appTranslationsProvider);
    final language = ref.watch(trazofitControllerProvider).profile?.exerciseLanguage.code ?? 'es';
    final controller = ref.watch(trazofitControllerProvider.notifier);
    final routine = controller.routineById(routineId);
    if (routine == null) {
      return Scaffold(
        appBar: AppBar(
          leading: _BackArrow(fallback: AppRoutes.routines),
          title: Text(tr.isEnglish ? 'Routine' : 'Rutina'),
        ),
        body: EmptyState(
          title: tr.isEnglish ? 'Routine not found' : 'Rutina no encontrada',
          message: tr.isEnglish ? 'This routine no longer exists.' : 'Esta rutina ya no existe.',
        ),
      );
    }

    final items = [...routine.exercises]
      ..sort((a, b) => a.order.compareTo(b.order));

    return Scaffold(
      appBar: AppBar(
        leading: _BackArrow(fallback: AppRoutes.routines),
        title: Text(tr.isEnglish ? 'Routine' : 'Rutina'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: tr.edit,
            onPressed: () => context.push('/routines/${routine.id}/edit'),
            icon: const Icon(Icons.edit_outlined),
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              await HapticFeedback.selectionClick();
              if (value == 'duplicate') {
                await controller.duplicateRoutine(routine.id);
                if (context.mounted) context.pop();
              }
              if (value == 'delete') {
                await controller.deleteRoutine(routine.id);
                if (context.mounted) context.go(AppRoutes.routines);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'duplicate', child: Text(tr.duplicate)),
              PopupMenuItem(value: 'delete', child: Text(tr.delete)),
            ],
          ),
        ],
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
            Text(
              routine.name,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            if (routine.notes.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(routine.notes, style: Theme.of(context).textTheme.bodyLarge),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: () async {
                await HapticFeedback.mediumImpact();
                final session = await controller.startWorkout(routine.id);
                if (context.mounted && session != null) {
                  context.push(AppRoutes.activeWorkout);
                }
              },
              icon: const Icon(Icons.play_arrow),
              label: Text(tr.isEnglish ? 'Start workout' : 'Empezar entrenamiento'),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppSectionHeader(
              title: tr.isEnglish ? 'Exercises' : 'Ejercicios',
              subtitle: tr.isEnglish
                  ? '${items.length} blocks · ${routine.totalSets} sets'
                  : '${items.length} bloques · ${routine.totalSets} series',
            ),
            const SizedBox(height: AppSpacing.md),
            ...items.map((item) {
              final exercise = controller.exerciseById(item.exerciseId);
              if (exercise == null) {
                return const SizedBox.shrink();
              }
              final last = controller.lastCompletedSetForExercise(exercise.id);
              final pr = controller.personalRecordForExercise(exercise.id);
              return _RoutineExerciseCard(
                item: item,
                exercise: exercise,
                last: last,
                pr: pr,
                language: language,
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _RoutineExerciseCard extends StatelessWidget {
  const _RoutineExerciseCard({
    required this.item,
    required this.exercise,
    required this.last,
    required this.pr,
    required this.language,
  });

  final RoutineExercise item;
  final Exercise exercise;
  final WorkoutSetEntry? last;
  final WorkoutSetEntry? pr;
  final String language;

  @override
  Widget build(BuildContext context) {
    final totalSets = item.warmupSets + item.workingSets;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      decoration: _premiumCardDecoration(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: () => context.push('/exercises/${exercise.id}'),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _ExerciseAvatar(exercise: exercise, size: 54),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            exercise.nameForLanguage(language),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            exercise.muscleGroup.label,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    const Icon(
                      Icons.timer_outlined,
                      color: AppColors.primaryDark,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      'Temporizador de descanso: ${_formatRest(item.restSeconds)}',
                      style: const TextStyle(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                _SetsTable(
                  totalSets: totalSets,
                  warmupSets: item.warmupSets,
                  repsLabel: item.targetRepsLabel,
                  previousWeight: last?.weightKg,
                ),
                if (last != null || pr != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      if (last != null)
                        Expanded(
                          child: _MiniStat(
                            label: 'Última',
                            value:
                                '${last!.weightKg.toStringAsFixed(1)} kg x ${last!.reps}',
                          ),
                        ),
                      if (last != null && pr != null)
                        const SizedBox(width: AppSpacing.sm),
                      if (pr != null)
                        Expanded(
                          child: _MiniStat(
                            label: 'PR',
                            value: '${pr!.volume.round()} kg',
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SetsTable extends StatelessWidget {
  const _SetsTable({
    required this.totalSets,
    required this.warmupSets,
    required this.repsLabel,
    required this.previousWeight,
  });

  final int totalSets;
  final int warmupSets;
  final String repsLabel;
  final double? previousWeight;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Column(
        children: [
          const _TableRow(
            cells: ['SET', 'KG', 'REPS'],
            header: true,
          ),
          for (var index = 0; index < totalSets; index++)
            _TableRow(
              cells: [
                '${index + 1}',
                _plannedWeight(index),
                index < warmupSets ? '8-12' : repsLabel,
              ],
              shaded: index.isOdd,
            ),
        ],
      ),
    );
  }

  String _plannedWeight(int index) {
    final weight = previousWeight;
    if (weight == null || weight <= 0) {
      return '-';
    }
    final planned = index < warmupSets ? weight * 0.55 : weight;
    return planned.toStringAsFixed(planned % 1 == 0 ? 0 : 1);
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({
    required this.cells,
    this.header = false,
    this.shaded = false,
  });

  final List<String> cells;
  final bool header;
  final bool shaded;

  @override
  Widget build(BuildContext context) {
    final style = header
        ? const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w900,
            letterSpacing: 0,
          )
        : const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          );
    return Container(
      color: header
          ? AppColors.background
          : shaded
              ? AppColors.surface
              : AppColors.background,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
      child: Row(
        children: [
          Expanded(child: Text(cells[0], style: style)),
          Expanded(child: Text(cells[1], style: style)),
          Expanded(flex: 2, child: Text(cells[2], style: style)),
        ],
      ),
    );
  }
}

class RoutineEditorPage extends ConsumerStatefulWidget {
  const RoutineEditorPage({super.key, this.routineId});

  final String? routineId;

  @override
  ConsumerState<RoutineEditorPage> createState() => _RoutineEditorPageState();
}

class _RoutineEditorPageState extends ConsumerState<RoutineEditorPage> {
  final _uuid = const Uuid();
  final _name = TextEditingController();
  final _notes = TextEditingController();
  List<RoutineExercise> _items = [];

  @override
  void initState() {
    super.initState();
    final controller = ref.read(trazofitControllerProvider.notifier);
    final existing = widget.routineId == null
        ? null
        : controller.routineById(widget.routineId!);
    _name.text = existing?.name ?? 'Nueva rutina';
    _notes.text = existing?.notes ?? '';
    _items = existing?.exercises.map((item) => item.copyWith()).toList() ?? [];
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
    final language = state.profile?.exerciseLanguage.code ?? 'es';

    return Scaffold(
      appBar: AppBar(
        leading: _BackArrow(fallback: AppRoutes.routines),
        title: Text(widget.routineId == null ? 'Crear rutina' : 'Editar rutina'),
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
            AppTextField(controller: _name, label: 'Nombre de la rutina'),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _notes, label: 'Notas (opcional)', maxLines: 2),
            const SizedBox(height: AppSpacing.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: AppSectionHeader(
                    title: 'Ejercicios de la rutina',
                    subtitle: '${_items.length} ejercicios seleccionados',
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _openExercisePicker(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Añadir ejercicio'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (_items.isEmpty)
              Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.fitness_center_outlined,
                      size: 48,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Text(
                      'No hay ejercicios añadidos',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    const Text(
                      'Pulsa el botón de abajo para buscar y añadir ejercicios.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton.icon(
                      onPressed: () => _openExercisePicker(context),
                      icon: const Icon(Icons.add),
                      label: const Text('+ Añadir primer ejercicio'),
                    ),
                  ],
                ),
              )
            else ...[
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  final exercise = state.exercises
                      .where((exercise) => exercise.id == item.exerciseId)
                      .firstOrNull;
                  return _RoutineEditorItem(
                    key: ValueKey(item.id),
                    item: item,
                    exercise: exercise,
                    language: language,
                    onRemove: () => setState(() => _items.removeAt(index)),
                    onChanged: (next) => _replace(index, next),
                  );
                },
                itemCount: _items.length,
                onReorder: (oldIndex, newIndex) {
                  setState(() {
                    if (newIndex > oldIndex) newIndex--;
                    final item = _items.removeAt(oldIndex);
                    _items.insert(newIndex, item);
                    _items = [
                      for (var i = 0; i < _items.length; i++)
                        _items[i].copyWith(order: i),
                    ];
                  });
                },
              ),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: () => _openExercisePicker(context),
                icon: const Icon(Icons.add),
                label: const Text('+ Añadir otro ejercicio'),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              onPressed: _items.isEmpty ? null : _save,
              child: const Text('Guardar rutina'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openExercisePicker(BuildContext context) async {
    final exercises = ref.read(trazofitControllerProvider).exercises;
    final language = ref.read(trazofitControllerProvider).profile?.exerciseLanguage.code ?? 'es';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ExerciseSearchModal(
        exercises: exercises,
        language: language,
        onExerciseSelected: (exercise) {
          _addExercise(exercise);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${exercise.nameForLanguage(language)} añadido a la rutina'),
              duration: const Duration(seconds: 1),
            ),
          );
        },
      ),
    );
  }

  void _addExercise(Exercise exercise) {
    HapticFeedback.selectionClick();
    setState(() {
      _items.add(
        RoutineExercise(
          id: _uuid.v4(),
          exerciseId: exercise.id,
          order: _items.length,
          warmupSets: 1,
          workingSets: 3,
          targetReps: 10,
          restSeconds: 90,
          notes: '',
        ),
      );
    });
  }

  void _replace(int index, RoutineExercise item) {
    setState(() => _items[index] = item);
  }

  Future<void> _save() async {
    await HapticFeedback.mediumImpact();
    final existing = widget.routineId == null
        ? null
        : ref
            .read(trazofitControllerProvider.notifier)
            .routineById(widget.routineId!);
    final routine = Routine(
      id: existing?.id ?? _uuid.v4(),
      name: _name.text.trim().isEmpty ? 'Rutina' : _name.text.trim(),
      notes: _notes.text.trim(),
      isTemplate: false,
      exercises: _items,
      updatedAt: DateTime.now(),
    );
    await ref.read(trazofitControllerProvider.notifier).saveRoutine(routine);
    if (mounted) context.go('/routines/${routine.id}');
  }
}

class _ExerciseSearchModal extends StatefulWidget {
  const _ExerciseSearchModal({
    required this.exercises,
    required this.language,
    required this.onExerciseSelected,
  });

  final List<Exercise> exercises;
  final String language;
  final ValueChanged<Exercise> onExerciseSelected;

  @override
  State<_ExerciseSearchModal> createState() => _ExerciseSearchModalState();
}

class _ExerciseSearchModalState extends State<_ExerciseSearchModal> {
  final _searchController = TextEditingController();
  String _query = '';
  MuscleGroup? _selectedGroup;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final queryTerms = _query
        .toLowerCase()
        .split(RegExp(r'[^a-záéíóúüñ0-9]+'))
        .where((term) => term.isNotEmpty && term != 'de' && term != 'con')
        .toList();

    final filtered = widget.exercises.where((exercise) {
      if (_selectedGroup != null && exercise.muscleGroup != _selectedGroup) {
        return false;
      }
      if (queryTerms.isEmpty) return true;
      final text = [
        ...exercise.searchTermsForLanguage(widget.language),
        exercise.muscleGroup.label,
        exercise.equipment,
        ...exercise.primaryMuscles,
        ...exercise.secondaryMuscles,
      ].join(' ').toLowerCase();
      return queryTerms.every(text.contains);
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.sm,
                  0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Buscar ejercicio',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: 'Ej: press banca, sentadilla, jalón...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                  ),
                  onChanged: (val) => setState(() => _query = val),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xs),
                      child: ChoiceChip(
                        label: const Text('Todos'),
                        selected: _selectedGroup == null,
                        onSelected: (_) => setState(() => _selectedGroup = null),
                      ),
                    ),
                    ...MuscleGroup.values.map(
                      (group) => Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.xs),
                        child: ChoiceChip(
                          label: Text(group.label),
                          selected: _selectedGroup == group,
                          onSelected: (_) => setState(() => _selectedGroup = group),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: EmptyState(
                          title: 'Sin resultados',
                          message: 'Prueba otro grupo o nombre de ejercicio.',
                        ),
                      )
                    : ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final exercise = filtered[index];
                          return _ExercisePickerTile(
                            exercise: exercise,
                            language: widget.language,
                            onAdd: () => widget.onExerciseSelected(exercise),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ExercisePickerTile extends StatelessWidget {
  const _ExercisePickerTile({
    required this.exercise,
    required this.language,
    required this.onAdd,
  });

  final Exercise exercise;
  final String language;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        leading: _ExerciseAvatar(exercise: exercise),
        title: Text(exercise.nameForLanguage(language)),
        subtitle: Text('${exercise.muscleGroup.label} · ${exercise.equipment}'),
        trailing: IconButton.filledTonal(
          onPressed: onAdd,
          icon: const Icon(Icons.add),
        ),
      ),
    );
  }
}

class _RoutineEditorItem extends StatelessWidget {
  const _RoutineEditorItem({
    super.key,
    required this.item,
    required this.exercise,
    required this.language,
    required this.onRemove,
    required this.onChanged,
  });

  final RoutineExercise item;
  final Exercise? exercise;
  final String language;
  final VoidCallback onRemove;
  final ValueChanged<RoutineExercise> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: _premiumCardDecoration(),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (exercise != null) _ExerciseAvatar(exercise: exercise!),
                if (exercise != null) const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    exercise?.nameForLanguage(language) ?? 'Ejercicio',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            _RoutineStepper(
              label: 'Calentamiento',
              value: item.warmupSets,
              onChanged: (value) => onChanged(item.copyWith(warmupSets: value)),
            ),
            _RoutineStepper(
              label: 'Efectivas',
              value: item.workingSets,
              onChanged: (value) => onChanged(item.copyWith(workingSets: value)),
            ),
            _RepTargetEditor(item: item, onChanged: onChanged),
            _RoutineStepper(
              label: 'Descanso',
              value: item.restSeconds,
              displayValue: _formatRest(item.restSeconds),
              step: 15,
              min: 30,
              onChanged: (value) => onChanged(item.copyWith(restSeconds: value)),
            ),
          ],
        ),
      ),
    );
  }
}

class _RepTargetEditor extends StatelessWidget {
  const _RepTargetEditor({required this.item, required this.onChanged});

  final RoutineExercise item;
  final ValueChanged<RoutineExercise> onChanged;

  @override
  Widget build(BuildContext context) {
    final rangeMode = item.hasRepRange;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(child: Text('Repeticiones')),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                segments: const [
                  ButtonSegment(value: false, label: Text('Fijo')),
                  ButtonSegment(value: true, label: Text('Rango')),
                ],
                selected: {rangeMode},
                onSelectionChanged: (selection) {
                  final nextRange = selection.first;
                  if (nextRange) {
                    final maxReps = max(item.targetRepsMax, item.targetReps);
                    final minReps = max(1, maxReps - 2);
                    onChanged(
                      item.copyWith(
                        targetReps: maxReps,
                        targetRepsMin: minReps,
                        targetRepsMax: maxReps,
                      ),
                    );
                  } else {
                    onChanged(
                      item.copyWith(
                        targetReps: item.targetRepsMax,
                        targetRepsMin: item.targetRepsMax,
                        targetRepsMax: item.targetRepsMax,
                      ),
                    );
                  }
                },
              ),
            ],
          ),
          if (rangeMode) ...[
            _RoutineStepper(
              label: 'Mínimo',
              value: item.targetRepsMin,
              min: 1,
              onChanged: (value) {
                final nextMin = min(value, item.targetRepsMax);
                onChanged(item.copyWith(targetRepsMin: nextMin));
              },
            ),
            _RoutineStepper(
              label: 'Máximo',
              value: item.targetRepsMax,
              min: item.targetRepsMin,
              onChanged: (value) {
                final nextMax = max(value, item.targetRepsMin);
                onChanged(
                  item.copyWith(
                    targetReps: nextMax,
                    targetRepsMax: nextMax,
                  ),
                );
              },
            ),
          ] else
            _RoutineStepper(
              label: 'Número fijo',
              value: item.targetRepsMax,
              min: 1,
              onChanged: (value) => onChanged(
                item.copyWith(
                  targetReps: value,
                  targetRepsMin: value,
                  targetRepsMax: value,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RoutineStepper extends StatelessWidget {
  const _RoutineStepper({
    required this.label,
    required this.value,
    required this.onChanged,
    this.displayValue,
    this.step = 1,
    this.min = 0,
  });

  final String label;
  final int value;
  final String? displayValue;
  final int step;
  final int min;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        IconButton(
          onPressed: value <= min ? null : () => onChanged(value - step),
          icon: const Icon(Icons.remove_circle_outline),
        ),
        SizedBox(
          width: displayValue == null ? 58 : 92,
          child: Center(
            child: Text(
              displayValue ?? '$value',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ),
        IconButton(
          onPressed: () => onChanged(value + step),
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}

class _PremiumSearchField extends StatelessWidget {
  const _PremiumSearchField({
    required this.controller,
    required this.hintText,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: hintText,
          prefixIcon: const Icon(Icons.search),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 15,
          ),
        ),
      ),
    );
  }
}

class _ExerciseAvatar extends StatelessWidget {
  const _ExerciseAvatar({required this.exercise, this.size = 46});

  final Exercise exercise;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExerciseMediaImage(
      exercise: exercise,
      width: size,
      height: size,
      borderRadius: size * 0.32,
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoutineSkeletonList extends StatelessWidget {
  const _RoutineSkeletonList();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < 4; index++)
          Container(
            height: 92,
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
          ),
      ],
    );
  }
}

class _BackArrow extends StatelessWidget {
  const _BackArrow({required this.fallback});

  final String fallback;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => context.canPop() ? context.pop() : context.go(fallback),
    );
  }
}

BoxDecoration _premiumCardDecoration() {
  return BoxDecoration(
    color: AppColors.background,
    borderRadius: BorderRadius.circular(AppRadius.lg),
    border: Border.all(color: AppColors.border),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.035),
        blurRadius: 18,
        offset: const Offset(0, 8),
      ),
    ],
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
