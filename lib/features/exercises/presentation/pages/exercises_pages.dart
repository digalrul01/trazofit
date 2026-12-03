import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/app_number_format.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../core/widgets/muscle_map_widget.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../../shared/widgets/exercise_media_image.dart';
import '../../../home/presentation/controllers/app_controller.dart';
import '../../domain/exercise_3d_pose.dart';
import '../../domain/exercise_records.dart';
import 'exercise_3d_viewer_page.dart';

class ExercisesPage extends ConsumerStatefulWidget {
  const ExercisesPage({super.key});

  @override
  ConsumerState<ExercisesPage> createState() => _ExercisesPageState();
}

class _ExercisesPageState extends ConsumerState<ExercisesPage> {
  String _query = '';
  MuscleGroup? _group;
  String? _equipment;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
    final tr = context.tr;
    final language = state.profile?.exerciseLanguage.code ?? 'es';
    final queryTerms = _searchTerms(_query);
    final exercises = state.exercises.where((exercise) {
      final searchable = [
        ...exercise.searchTermsForLanguage(language),
        exercise.muscleGroup.label,
        exercise.type.label,
        exercise.equipment,
        exercise.target,
        exercise.bodyPart,
        ...exercise.primaryMuscles,
        ...exercise.secondaryMuscles,
      ].join(' ');
      final matchesQuery = _matchesSearch(searchable, queryTerms);
      final matchesGroup = _group == null || exercise.muscleGroup == _group;
      final matchesEquipment = _equipment == null ||
          exercise.equipment.trim().toLowerCase() == _equipment!.toLowerCase();
      return matchesQuery && matchesGroup && matchesEquipment;
    }).toList();
    final groups = [
      for (final group in MuscleGroup.values)
        if (state.exercises.any((exercise) => exercise.muscleGroup == group)) group,
    ];
    final equipments = state.exercises
        .map((e) => e.equipment.trim())
        .where((eq) => eq.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    return Scaffold(
      appBar: AppBar(title: Text(tr.exercisesTitle)),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded),
                        labelText: tr.isEnglish
                            ? 'Search exercise'
                            : 'Buscar ejercicio',
                      ),
                      onChanged: (value) => setState(() => _query = value),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: AppSpacing.sm),
                            child: ChoiceChip(
                              label: Text(
                                tr.isEnglish ? 'All' : 'Todos',
                              ),
                              selected: _group == null,
                              onSelected: (_) => setState(() => _group = null),
                            ),
                          ),
                          ...groups.map(
                            (group) => Padding(
                              padding:
                                  const EdgeInsets.only(right: AppSpacing.sm),
                              child: ChoiceChip(
                                label: Text(group.label),
                                selected: _group == group,
                                onSelected: (_) =>
                                    setState(() => _group = group),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (equipments.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            Padding(
                              padding:
                                  const EdgeInsets.only(right: AppSpacing.sm),
                              child: FilterChip(
                                label: Text(tr.allEquipmentLabel),
                                selected: _equipment == null,
                                onSelected: (_) =>
                                    setState(() => _equipment = null),
                              ),
                            ),
                            ...equipments.map(
                              (eq) => Padding(
                                padding:
                                    const EdgeInsets.only(right: AppSpacing.sm),
                                child: FilterChip(
                                  label: Text(eq),
                                  selected: _equipment == eq,
                                  onSelected: (sel) => setState(
                                    () => _equipment = sel ? eq : null,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                  ],
                ),
              ),
            ),
            if (exercises.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                sliver: SliverToBoxAdapter(
                  child: EmptyState(
                    title: context.tr.isEnglish
                        ? 'No results'
                        : 'Sin resultados',
                    message: context.tr.isEnglish
                        ? 'Try another muscle group or change your search.'
                        : 'Prueba otro grupo muscular o cambia la búsqueda.',
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                sliver: SliverList.builder(
                  itemCount: exercises.length,
                  itemBuilder: (context, index) {
                    final exercise = exercises[index];
                    return Card(
                      child: ListTile(
                        onTap: () => context.push('/exercises/${exercise.id}'),
                        leading: _ExerciseThumb(exercise: exercise),
                        title: Text(exercise.nameForLanguage(language)),
                        subtitle: Text(
                          '${exercise.muscleGroup.label} · ${exercise.equipment}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ExerciseDetailPage extends ConsumerWidget {
  const ExerciseDetailPage({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trazofitControllerProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final tr = context.tr;
    final language =
        state.profile?.exerciseLanguage.code ?? state.deviceLanguage.code;
    final exercise = controller.exerciseById(exerciseId);
    if (exercise == null) {
      return Scaffold(
        appBar: AppBar(title: Text(tr.exercisesTitle)),
        body: EmptyState(
          title: tr.exerciseNotFoundTitle,
          message: tr.exerciseNotFoundMsg,
        ),
      );
    }

    final records = calculateExercisePersonalRecords(
      state.completedSessions,
      exercise.id,
    );
    final historySessions = buildExerciseHistorySessions(
      state.completedSessions,
      exercise.id,
    );
    final lastSet = historySessions.firstOrNull?.sets
            .where((s) => !s.isWarmup && s.reps > 0)
            .lastOrNull ??
        historySessions.firstOrNull?.sets
            .where((s) => s.reps > 0)
            .lastOrNull;
    final instructions = exercise.instructionsForLanguage(language);
    final theme = Theme.of(context);
    final t = AppDecorations.tokens(context);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                context.go(AppRoutes.exercises);
              }
            },
          ),
          title: Text(
            exercise.nameForLanguage(language),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(60),
            child: Container(
              margin: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                10,
                AppSpacing.md,
                6,
              ),
              padding: const EdgeInsets.all(4),
              decoration: AppDecorations.subtleBox(
                context,
                color: t.surface,
                radius: AppRadius.pill,
              ),
              child: TabBar(
                indicator: BoxDecoration(
                  color: t.limeFill,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                labelColor: t.onLime,
                unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
                dividerColor: Colors.transparent,
                tabs: [
                  Tab(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        tr.exerciseTabSummary,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                  Tab(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        tr.exerciseTabHistory,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                  Tab(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        tr.exerciseTabInstructions,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            children: [
              _ExerciseSummaryTab(
                exercise: exercise,
                records: records,
                lastSet: lastSet,
                tr: tr,
              ),
              _ExerciseHistoryTab(
                sessions: historySessions,
                tr: tr,
              ),
              _ExerciseInstructionsTab(
                instructions: instructions,
                commonMistakes: exercise.commonMistakes,
                tr: tr,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExerciseSummaryTab extends StatelessWidget {
  const _ExerciseSummaryTab({
    required this.exercise,
    required this.records,
    required this.lastSet,
    required this.tr,
  });

  final Exercise exercise;
  final ExercisePersonalRecords records;
  final WorkoutSetEntry? lastSet;
  final AppTranslations tr;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryMuscles = exercise.primaryMuscles
        .where((m) => m.trim().isNotEmpty)
        .toList();
    final secondaryMuscles = exercise.secondaryMuscles
        .where((m) => m.trim().isNotEmpty && !primaryMuscles.contains(m))
        .toList();

    final tags = _buildUniqueExerciseTags(exercise);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        _ExerciseMedia(exercise: exercise),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final tag in tags) Chip(label: Text(tag)),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: AppDecorations.primaryCard(context),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (primaryMuscles.isNotEmpty) ...[
                Text(
                  tr.primaryMusclesLabel,
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: primaryMuscles
                      .map(
                        (muscle) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration:
                              AppDecorations.limePill(context, radius: 10),
                          child: Text(
                            muscle,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppDecorations.onLime(context),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
              if (secondaryMuscles.isNotEmpty) ...[
                if (primaryMuscles.isNotEmpty)
                  const SizedBox(height: AppSpacing.md),
                Text(
                  tr.secondaryMusclesLabel,
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: secondaryMuscles
                      .map(
                        (muscle) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration:
                              AppDecorations.subtleBox(context, radius: 10),
                          child: Text(
                            muscle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
              if (exercise
                  .descriptionForLanguage(tr.language.code)
                  .trim()
                  .isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  exercise.descriptionForLanguage(tr.language.code),
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          decoration: AppDecorations.primaryCard(context),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr.muscleMapTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              MuscleMapWidget(
                primaryMuscles: primaryMuscles,
                secondaryMuscles: secondaryMuscles,
                fallbackMuscleGroup: exercise.muscleGroup,
                height: 150,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          decoration: AppDecorations.primaryCard(context),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: AppDecorations.limePill(context, radius: 10),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.emoji_events_rounded,
                      size: 18,
                      color: AppDecorations.onLime(context),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    tr.personalRecordsTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (lastSet != null) ...[
                Container(
                  key: const ValueKey('exercise_last_mark_banner'),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 4,
                    vertical: 8,
                  ),
                  decoration: AppDecorations.subtleBox(
                    context,
                    color: AppDecorations.progressTrack(context),
                    radius: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.history_rounded,
                        size: 16,
                        color: AppDecorations.accentGreenInk(context),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${tr.lastMarkLabel}: ',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${_formatKg(lastSet!.weightKg, isEnglish: tr.isEnglish)} kg × ${lastSet!.reps} reps',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              Row(
                children: [
                  Expanded(
                    child: _PrMetricTile(
                      label: tr.prMaxWeight,
                      value: records.maxWeightKg > 0
                          ? '${_formatKg(records.maxWeightKg, isEnglish: tr.isEnglish)} kg'
                          : '—',
                      subtitle: records.maxWeightReps > 0
                          ? '× ${records.maxWeightReps} reps'
                          : null,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _PrMetricTile(
                      label: tr.prEstimated1Rm,
                      value: records.bestEstimated1RmKg > 0
                          ? '${_formatKg(records.bestEstimated1RmKg, isEnglish: tr.isEnglish)} kg'
                          : '—',
                      subtitle: records.bestEstimated1RmKg > 0 ? 'Epley' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: _PrMetricTile(
                      label: tr.prBestSetVolume,
                      value: records.bestSetVolumeKg > 0
                          ? '${records.bestSetVolumeKg.round()} kg'
                          : '—',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _PrMetricTile(
                      label: tr.prBestSessionVolume,
                      value: records.bestSessionVolumeKg > 0
                          ? '${records.bestSessionVolumeKg.round()} kg'
                          : '—',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (exercise.attribution.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            exercise.attribution,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

class _PrMetricTile extends StatelessWidget {
  const _PrMetricTile({
    required this.label,
    required this.value,
    this.subtitle,
  });

  final String label;
  final String value;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + 4),
      decoration: AppDecorations.subtleBox(
        context,
        color: AppDecorations.progressTrack(context),
        radius: 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: theme.textTheme.labelSmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExerciseHistoryTab extends StatelessWidget {
  const _ExerciseHistoryTab({
    required this.sessions,
    required this.tr,
  });

  final List<ExerciseHistorySession> sessions;
  final AppTranslations tr;

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) {
      return EmptyState(
        title: tr.noExerciseHistoryTitle,
        message: tr.noExerciseHistoryMsg,
      );
    }

    final theme = Theme.of(context);
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: sessions.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        final entry = sessions[index];
        final date = entry.date;
        final month = tr.shortMonthNames[date.month - 1];
        final hour = date.hour.toString().padLeft(2, '0');
        final minute = date.minute.toString().padLeft(2, '0');
        final dateLabel = '${date.day} $month ${date.year} · $hour:$minute';

        return Container(
          decoration: AppDecorations.primaryCard(context),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.session.routineName,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                dateLabel,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  SizedBox(
                    width: 54,
                    child: Text(
                      tr.setColHeader,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      tr.weightAndRepsColHeader,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  Text(
                    tr.volumeColHeader,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              const Divider(height: 1),
              ...entry.sets.asMap().entries.map((setEntry) {
                final set = setEntry.value;
                final setLabel =
                    set.isWarmup ? tr.warmupBadge : '${set.setNumber}';
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 54,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            width: 28,
                            height: 26,
                            alignment: Alignment.center,
                            decoration: set.isWarmup
                                ? AppDecorations.subtleBox(context, radius: 8)
                                : AppDecorations.limePill(context, radius: 8),
                            child: Text(
                              setLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: set.isWarmup
                                    ? theme.colorScheme.onSurface
                                    : AppDecorations.onLime(context),
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${_formatKg(set.weightKg, isEnglish: tr.isEnglish)} kg × ${set.reps}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      Text(
                        '${set.volume.round()} kg',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

class _ExerciseInstructionsTab extends StatelessWidget {
  const _ExerciseInstructionsTab({
    required this.instructions,
    required this.commonMistakes,
    required this.tr,
  });

  final List<String> instructions;
  final List<String> commonMistakes;
  final AppTranslations tr;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Container(
          decoration: AppDecorations.primaryCard(context),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr.stepByStepTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ...instructions.asMap().entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            alignment: Alignment.center,
                            decoration:
                                AppDecorations.limePill(context, radius: 8),
                            child: Text(
                              '${entry.key + 1}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: AppDecorations.onLime(context),
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              entry.value,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ),
        if (commonMistakes.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Container(
            decoration: AppDecorations.primaryCard(context),
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr.commonMistakesTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ...commonMistakes.map((item) => _Bullet(text: item)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

String _formatKg(double weight, {bool isEnglish = false}) {
  return formatCompactLocaleNumber(
    weight,
    decimals: 1,
    isEnglish: isEnglish,
  );
}

class _ExerciseThumb extends StatelessWidget {
  const _ExerciseThumb({required this.exercise});

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    return ExerciseMediaImage(
      exercise: exercise,
      width: 48,
      height: 48,
      borderRadius: 10,
    );
  }
}

class _ExerciseMedia extends StatelessWidget {
  const _ExerciseMedia({required this.exercise});

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final showLabel = exercise.mediaLabel.trim().isNotEmpty &&
        !exercise.mediaLabel.contains('Miniatura y GIF');
    final prototype3d = resolveExercise3dPrototype(exercise);

    return Container(
      decoration: AppDecorations.primaryCard(context, color: Colors.white),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          Container(
            height: 240,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: ExerciseMediaImage(
              exercise: exercise,
              width: double.infinity,
              height: 240,
              fit: BoxFit.contain,
              showAnimation: true,
              borderRadius: 12,
            ),
          ),
          if (showLabel) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              exercise.mediaLabel,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.ink,
                  ),
            ),
          ],
          if (prototype3d != null) ...[
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const ValueKey('open_3d_viewer_btn'),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Exercise3dViewerPage(exercise: exercise),
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.ink,
                  elevation: 0,
                  shape: const StadiumBorder(),
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.view_in_ar_rounded, size: 19),
                      const SizedBox(width: 8),
                      Text(
                        tr.open3dViewerAction,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• '),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

List<String> _buildUniqueExerciseTags(Exercise exercise) {
  final result = <String>[];
  final seen = <String>{};

  String norm(String s) => s.trim().toLowerCase();

  void addIfUnique(String raw, {Set<String> redundantWith = const {}}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;
    final key = norm(trimmed);
    if (seen.contains(key)) return;
    for (final alt in redundantWith) {
      if (seen.contains(alt)) return;
    }
    seen.add(key);
    result.add(trimmed);
  }

  addIfUnique(exercise.muscleGroup.label);
  addIfUnique(exercise.type.label);
  addIfUnique(exercise.equipment);

  if (exercise.bodyPart.trim().isNotEmpty) {
    final bp = _bodyPartLabel(exercise.bodyPart);
    final bpNorm = norm(bp);
    final redundant = <String>{};
    if (bpNorm == 'pecho') redundant.add('pectorales');
    if (bpNorm == 'core') redundant.add('abdomen');
    if (bpNorm == 'brazos') redundant.addAll(['bíceps', 'tríceps']);
    addIfUnique(bp, redundantWith: redundant);
  }
  return result;
}

String _bodyPartLabel(String bodyPart) {
  return switch (bodyPart.toLowerCase().trim()) {
    'back' => 'Espalda',
    'cardio' => 'Cardio',
    'chest' => 'Pecho',
    'lower arms' => 'Antebrazos',
    'lower legs' => 'Gemelos',
    'neck' => 'Cuello',
    'shoulders' => 'Hombros',
    'upper arms' => 'Brazos',
    'upper legs' => 'Piernas',
    'waist' => 'Core',
    _ => bodyPart,
  };
}

List<String> _searchTerms(String value) {
  const stopWords = {'a', 'al', 'con', 'de', 'del', 'el', 'en', 'la', 'los', 'para', 'por', 'un', 'una'};
  return _normalizeSearch(value)
      .split(' ')
      .where((term) => term.isNotEmpty && !stopWords.contains(term))
      .toList();
}

bool _matchesSearch(String value, List<String> queryTerms) {
  if (queryTerms.isEmpty) {
    return true;
  }
  final searchable = _normalizeSearch(value);
  return queryTerms.every(searchable.contains);
}

String _normalizeSearch(String value) {
  var normalized = value.toLowerCase();
  const replacements = {
    'á': 'a',
    'à': 'a',
    'ä': 'a',
    'â': 'a',
    'é': 'e',
    'è': 'e',
    'ë': 'e',
    'ê': 'e',
    'í': 'i',
    'ì': 'i',
    'ï': 'i',
    'î': 'i',
    'ó': 'o',
    'ò': 'o',
    'ö': 'o',
    'ô': 'o',
    'ú': 'u',
    'ù': 'u',
    'ü': 'u',
    'û': 'u',
    'ñ': 'n',
    'ç': 'c',
  };
  replacements.forEach((source, target) {
    normalized = normalized.replaceAll(source, target);
  });
  return normalized.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}
