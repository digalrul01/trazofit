import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/app_number_format.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';
import '../../data/recipe_repository.dart';

class RecipesPage extends ConsumerStatefulWidget {
  const RecipesPage({super.key});

  @override
  ConsumerState<RecipesPage> createState() => _RecipesPageState();
}

class _RecipesPageState extends ConsumerState<RecipesPage> {
  final _search = TextEditingController();
  String _query = '';
  RecipeCategory? _selectedCategory;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recipes = ref.watch(recipesProvider);
    final filtered = recipes.where((recipe) {
      if (_selectedCategory != null && recipe.category != _selectedCategory) {
        return false;
      }
      final query = _query.trim().toLowerCase();
      if (query.isEmpty) {
        return true;
      }
      return recipe.name.toLowerCase().contains(query) ||
          recipe.category.label.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Recetas')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: [
            const AppSectionHeader(
              title: 'Recetas fitness',
              subtitle:
                  'Comida útil, macros claros y registro rápido en tu día.',
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _search,
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Buscar receta',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: const Text('Todas'),
                      selected: _selectedCategory == null,
                      onSelected: (_) =>
                          setState(() => _selectedCategory = null),
                    ),
                  ),
                  for (final category in RecipeCategory.values)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: ChoiceChip(
                        label: Text(category.label),
                        selected: _selectedCategory == category,
                        onSelected: (_) =>
                            setState(() => _selectedCategory = category),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (filtered.isEmpty)
              const EmptyState(
                title: 'Sin recetas',
                message: 'Prueba con otro nombre o cambia el filtro.',
              )
            else
              ...filtered.map((recipe) => _RecipeCard(recipe: recipe)),
          ],
        ),
      ),
    );
  }
}

class RecipeDetailPage extends ConsumerWidget {
  const RecipeDetailPage({super.key, required this.recipeId});

  final String recipeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipes = ref.watch(recipesProvider);
    final recipe = recipes.where((item) => item.id == recipeId).firstOrNull;

    if (recipe == null) {
      return const Scaffold(
        body: EmptyState(
          title: 'Receta no encontrada',
          message: 'No hemos podido abrir esta receta.',
        ),
      );
    }

    final state = ref.watch(trazofitControllerProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final isFavorite = state.favoriteRecipeIds.contains(recipe.id);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Receta'),
        actions: [
          IconButton(
            tooltip: 'Favorita',
            onPressed: () => controller.toggleFavoriteRecipe(recipe.id),
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: AppDecorations.accentInk(context),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          children: [
            AspectRatio(
              aspectRatio: 1.45,
              child: Image.network(
                recipe.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: AppDecorations.progressTrack(context),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.restaurant_menu_rounded,
                    size: 48,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.name,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      _InfoChip(label: recipe.category.label),
                      _InfoChip(label: '${recipe.minutes} min'),
                      _InfoChip(label: recipe.difficulty),
                      _InfoChip(label: '${recipe.portions} porción'),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: _MacroCard(
                          label: 'Kcal',
                          value: '${recipe.macros.calories}',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _MacroCard(
                          label: 'Proteína',
                          value:
                              '${formatLocaleDecimal(recipe.macros.protein, decimals: 0, isEnglish: context.tr.isEnglish)} g',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: _MacroCard(
                          label: 'Carbs',
                          value:
                              '${formatLocaleDecimal(recipe.macros.carbs, decimals: 0, isEnglish: context.tr.isEnglish)} g',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _MacroCard(
                          label: 'Grasas',
                          value:
                              '${formatLocaleDecimal(recipe.macros.fat, decimals: 0, isEnglish: context.tr.isEnglish)} g',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _MacroCard(
                          label: 'Fibra',
                          value:
                              '${formatLocaleDecimal(recipe.macros.fiber, decimals: 0, isEnglish: context.tr.isEnglish)} g',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const AppSectionHeader(title: 'Ingredientes'),
                  const SizedBox(height: AppSpacing.md),
                  ...recipe.ingredients.map(
                    (ingredient) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.check_circle_outline),
                      title: Text(ingredient.name),
                      trailing: Text(ingredient.amount),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const AppSectionHeader(title: 'Preparación'),
                  const SizedBox(height: AppSpacing.md),
                  ...recipe.steps.asMap().entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: AppDecorations.limePill(
                              context,
                              radius: 999,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${entry.key + 1}',
                              style: TextStyle(
                                color: AppDecorations.onLime(context),
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(child: Text(entry.value)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton.icon(
                    onPressed: () => context.push(
                      AppRoutes.foodLog,
                      extra: recipe.toFoodProduct(),
                    ),
                    icon: const Icon(Icons.add_circle_outline),
                    label: Text(
                      'Añadir a ${recipe.category.mealType.label.toLowerCase()}',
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

class _RecipeCard extends ConsumerWidget {
  const _RecipeCard({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trazofitControllerProvider);
    final isFavorite = state.favoriteRecipeIds.contains(recipe.id);

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/recipes/${recipe.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1.7,
              child: Image.network(
                recipe.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: AppDecorations.progressTrack(context),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.restaurant_menu_rounded,
                    size: 42,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          recipe.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Favorita',
                        onPressed: () => ref
                            .read(trazofitControllerProvider.notifier)
                            .toggleFavoriteRecipe(recipe.id),
                        icon: Icon(
                          isFavorite ? Icons.favorite : Icons.favorite_border,
                          color: AppDecorations.accentInk(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${recipe.category.label} · ${recipe.minutes} min · ${recipe.difficulty}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: [
                      _InfoChip(label: '${recipe.macros.calories} kcal'),
                      _InfoChip(
                        label:
                            '${formatLocaleDecimal(recipe.macros.protein, decimals: 0, isEnglish: context.tr.isEnglish)} g proteína',
                      ),
                      _InfoChip(
                        label:
                            '${formatLocaleDecimal(recipe.macros.carbs, decimals: 0, isEnglish: context.tr.isEnglish)} g carbs',
                      ),
                    ],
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

class _MacroCard extends StatelessWidget {
  const _MacroCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppDecorations.subtleBox(
        context,
        color: Theme.of(context).colorScheme.surface,
        radius: 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: AppDecorations.subtleBox(
        context,
        color: AppDecorations.progressTrack(context),
        radius: 999,
      ),
      child: Text(
        label,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
