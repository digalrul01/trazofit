import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../../shared/widgets/exercise_media_image.dart';
import '../../../home/presentation/controllers/app_controller.dart';

class ExercisesPage extends ConsumerStatefulWidget {
  const ExercisesPage({super.key});

  @override
  ConsumerState<ExercisesPage> createState() => _ExercisesPageState();
}

class _ExercisesPageState extends ConsumerState<ExercisesPage> {
  String _query = '';
  MuscleGroup? _group;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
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
      return matchesQuery && matchesGroup;
    }).toList();
    final groups = [
      for (final group in MuscleGroup.values)
        if (state.exercises.any((exercise) => exercise.muscleGroup == group)) group,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Ejercicios')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                labelText: 'Buscar ejercicio',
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
                      label: const Text('Todos'),
                      selected: _group == null,
                      onSelected: (_) => setState(() => _group = null),
                    ),
                  ),
                  ...groups.map(
                    (group) => Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: ChoiceChip(
                        label: Text(group.label),
                        selected: _group == group,
                        onSelected: (_) => setState(() => _group = group),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (exercises.isEmpty)
              const EmptyState(
                title: 'Sin resultados',
                message: 'Prueba otro grupo muscular o cambia la búsqueda.',
              )
            else
              ...exercises.map(
                (exercise) => Card(
                  child: ListTile(
                    onTap: () => context.push('/exercises/${exercise.id}'),
                    leading: _ExerciseThumb(exercise: exercise),
                    title: Text(exercise.nameForLanguage(language)),
                    subtitle: Text(
                      '${exercise.muscleGroup.label} · ${exercise.equipment}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ExerciseDetailPage extends ConsumerStatefulWidget {
  const ExerciseDetailPage({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  ConsumerState<ExerciseDetailPage> createState() => _ExerciseDetailPageState();
}

class _ExerciseDetailPageState extends ConsumerState<ExerciseDetailPage> {
  String? _selectedLanguage;

  @override
  Widget build(BuildContext context) {
    final appLanguage = ref.watch(trazofitControllerProvider).profile?.exerciseLanguage.code ??
        Localizations.localeOf(context).languageCode;
    final controller = ref.watch(trazofitControllerProvider.notifier);
    final exercise = controller.exerciseById(widget.exerciseId);
    if (exercise == null) {
      return const Scaffold(
        body: EmptyState(
          title: 'Ejercicio no encontrado',
          message: 'Este ejercicio ya no está disponible.',
        ),
      );
    }
    final last = controller.lastCompletedSetForExercise(exercise.id);
    final pr = controller.personalRecordForExercise(exercise.id);
    final selectedLanguage = _selectedLanguage ?? appLanguage;
    final availableLanguages = exercise.availableInstructionLanguages;
    final instructions = exercise.instructionsForLanguage(selectedLanguage);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.exercises),
        ),
        title: Text(exercise.nameForLanguage(appLanguage)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _ExerciseMedia(exercise: exercise),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                Chip(label: Text(exercise.muscleGroup.label)),
                Chip(label: Text(exercise.type.label)),
                Chip(label: Text(exercise.difficulty)),
                if (exercise.target.trim().isNotEmpty)
                  Chip(label: Text('Objetivo: ${exercise.target}')),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              exercise.description,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            _InfoLine(label: 'Material', value: exercise.equipment),
            _InfoLine(label: 'Zona', value: _bodyPartLabel(exercise.bodyPart)),
            _InfoLine(
              label: 'Músculos principales',
              value: exercise.primaryMuscles.join(', '),
            ),
            if (exercise.secondaryMuscles.isNotEmpty)
              _InfoLine(
                label: 'Músculos secundarios',
                value: exercise.secondaryMuscles.join(', '),
              ),
            const SizedBox(height: AppSpacing.lg),
            if (availableLanguages.length > 1) ...[
              const AppSectionHeader(title: 'Idioma de instrucciones'),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final language in availableLanguages)
                    ChoiceChip(
                      label: Text(_languageLabel(language)),
                      selected: selectedLanguage == language,
                      onSelected: (_) {
                        setState(() => _selectedLanguage = language);
                      },
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            const AppSectionHeader(title: 'Instrucciones'),
            const SizedBox(height: AppSpacing.sm),
            ...instructions.map((item) => _Bullet(text: item)),
            const SizedBox(height: AppSpacing.lg),
            const AppSectionHeader(title: 'Errores comunes'),
            const SizedBox(height: AppSpacing.sm),
            ...exercise.commonMistakes.map((item) => _Bullet(text: item)),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: MetricCard(
                    title: 'Último uso',
                    value:
                        last == null ? '-' : '${last.weightKg} kg x ${last.reps}',
                    icon: Icons.history,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: MetricCard(
                    title: 'Récord',
                    value: pr == null ? '-' : '${pr.volume.round()} kg',
                    icon: Icons.emoji_events,
                  ),
                ),
              ],
            ),
            if (exercise.attribution.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                exercise.attribution,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Container(
              height: 220,
              width: double.infinity,
              color: AppColors.primary.withValues(alpha: 0.08),
              child: ExerciseMediaImage(
                exercise: exercise,
                width: double.infinity,
                height: 220,
                fit: BoxFit.contain,
                showAnimation: true,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              exercise.mediaLabel,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: RichText(
        text: TextSpan(
          style: Theme.of(context).textTheme.bodyMedium,
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            TextSpan(text: value),
          ],
        ),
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

String _languageLabel(String languageCode) {
  return switch (languageCode) {
    'es' => 'Español',
    'en' => 'English',
    'tr' => 'Türkçe',
    'it' => 'Italiano',
    'fr' => 'Français',
    'ru' => 'Русский',
    'zh' => '中文',
    'hi' => 'हिन्दी',
    'pl' => 'Polski',
    'ko' => '한국어',
    _ => languageCode.toUpperCase(),
  };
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
