import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/app_number_format.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../core/nutrition/barcode_cache_service.dart';
import '../../../home/presentation/controllers/app_controller.dart';
import '../../data/open_food_facts_service.dart';
import 'food_tracking_pages.dart';

/// Biblioteca personal "Mis Comidas" (plantillas reutilizables)
class CustomMealsPage extends ConsumerStatefulWidget {
  const CustomMealsPage({
    super.key,
    this.pickerMode = false,
    this.onSelectMeal,
  });

  final bool pickerMode;
  final ValueChanged<CustomMeal>? onSelectMeal;

  @override
  ConsumerState<CustomMealsPage> createState() => _CustomMealsPageState();
}

class _CustomMealsPageState extends ConsumerState<CustomMealsPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final meals = state.customMeals.where((m) {
      if (_searchQuery.trim().isEmpty) return true;
      return m.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          m.notes.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    final tr = context.tr;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr.myMeals),
        actions: [
          IconButton(
            tooltip: tr.createMealAction,
            icon: const Icon(Icons.add),
            onPressed: () => _openEditor(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: tr.searchMyMealsHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                ),
                onChanged: (val) => setState(() => _searchQuery = val.trim()),
              ),
            ),
            Expanded(
              child: meals.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: Theme.of(
                                  context,
                                ).colorScheme.primary.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.restaurant_menu_rounded,
                                size: 40,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              _searchQuery.isEmpty
                                  ? tr.noSavedMealsTitle
                                  : tr.noSearchResultsTitle,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              _searchQuery.isEmpty
                                  ? tr.noSavedMealsLongSubtitle
                                  : tr.noSearchResultsSubtitle,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            if (_searchQuery.isEmpty) ...[
                              const SizedBox(height: AppSpacing.lg),
                              FilledButton.icon(
                                onPressed: () => _openEditor(context),
                                icon: const Icon(Icons.add),
                                label: Text(tr.createFirstMealAction),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      itemCount: meals.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final meal = meals[index];
                        return _CustomMealCard(
                          meal: meal,
                          isPickerMode: widget.pickerMode,
                          onTap: widget.pickerMode
                              ? () {
                                  widget.onSelectMeal?.call(meal);
                                  Navigator.of(context).pop();
                                }
                              : () => _showMealDetail(context, meal),
                          onEdit: () => _openEditor(context, meal: meal),
                          onDelete: () =>
                              _confirmDelete(context, controller, meal),
                          onQuickLog: (portion) async {
                            final targetMeal =
                                await showModalBottomSheet<MealType>(
                                  context: context,
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(20),
                                    ),
                                  ),
                                  builder: (ctx) {
                                    final tr = ctx.tr;
                                    return SafeArea(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: AppSpacing.md,
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: AppSpacing.lg,
                                                    vertical: AppSpacing.xs,
                                                  ),
                                              child: Text(
                                                tr.isEnglish
                                                    ? 'Add to:'
                                                    : 'Añadir a:',
                                                style: Theme.of(ctx)
                                                    .textTheme
                                                    .titleMedium
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                              ),
                                            ),
                                            const Divider(),
                                            ...MealTypeLabel.inDayOrder.map((
                                              m,
                                            ) {
                                              final icon = switch (m) {
                                                MealType.breakfast =>
                                                  Icons.wb_sunny_outlined,
                                                MealType.lunch =>
                                                  Icons.restaurant,
                                                MealType.snacks =>
                                                  Icons.bakery_dining_outlined,
                                                MealType.dinner =>
                                                  Icons.nights_stay_outlined,
                                                MealType.extra =>
                                                  Icons.local_cafe_outlined,
                                              };
                                              final color = switch (m) {
                                                MealType.breakfast =>
                                                  AppDecorations.tokens(
                                                    context,
                                                  ).carbs,
                                                MealType.lunch =>
                                                  AppDecorations.tokens(
                                                    context,
                                                  ).carbs,
                                                MealType.snacks =>
                                                  AppDecorations.tokens(
                                                    context,
                                                  ).fat,
                                                MealType.dinner =>
                                                  AppDecorations.tokens(
                                                    context,
                                                  ).fat,
                                                MealType.extra =>
                                                  AppDecorations.tokens(
                                                    context,
                                                  ).carbs,
                                              };
                                              return ListTile(
                                                leading: Container(
                                                  width: 36,
                                                  height: 36,
                                                  decoration: BoxDecoration(
                                                    color: color.withValues(
                                                      alpha: 0.14,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          10,
                                                        ),
                                                  ),
                                                  child: Icon(
                                                    icon,
                                                    color: color,
                                                    size: 20,
                                                  ),
                                                ),
                                                title: Text(
                                                  tr.mealTypeName(m),
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                onTap: () =>
                                                    Navigator.of(ctx).pop(m),
                                              );
                                            }),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                );
                            if (targetMeal == null || !context.mounted) return;
                            await HapticFeedback.mediumImpact();
                            await controller.logCustomMeal(
                              meal: meal,
                              mealType: targetMeal,
                              portion: portion,
                            );
                            if (context.mounted) {
                              final portionStr = formatCompactLocaleNumber(
                                portion,
                                isEnglish: tr.isEnglish,
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    tr.addedPortionToMealSnack(
                                      meal.name,
                                      portionStr,
                                      targetMeal,
                                    ),
                                  ),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.add),
        label: Text(tr.newMealAction),
      ),
    );
  }

  void _openEditor(BuildContext context, {CustomMeal? meal}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CustomMealEditorPage(initialMeal: meal),
      ),
    );
  }

  void _showMealDetail(BuildContext context, CustomMeal meal) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _MealDetailSheet(meal: meal),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    TrazofitController controller,
    CustomMeal meal,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar comida guardada'),
        content: Text('¿Deseas eliminar "${meal.name}" de tus comidas?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await HapticFeedback.selectionClick();
      await controller.deleteCustomMeal(meal.id);
    }
  }
}

/// Tarjeta de comida personalizada con avatar o foto y botones de porción rápida
class _CustomMealCard extends StatelessWidget {
  const _CustomMealCard({
    required this.meal,
    this.isPickerMode = false,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    this.onQuickLog,
  });

  final CustomMeal meal;
  final bool isPickerMode;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<double>? onQuickLog;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _MealAvatar(meal: meal, size: 54),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  meal.name,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (!isPickerMode)
                                PopupMenuButton<String>(
                                  icon: const Icon(Icons.more_vert, size: 20),
                                  padding: EdgeInsets.zero,
                                  onSelected: (val) {
                                    if (val == 'edit') onEdit();
                                    if (val == 'delete') onDelete();
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Row(
                                        children: [
                                          Icon(Icons.edit_outlined, size: 18),
                                          SizedBox(width: 8),
                                          Text('Editar'),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.delete_outline,
                                            color: AppColors.error,
                                            size: 18,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            'Eliminar',
                                            style: TextStyle(
                                              color: AppColors.error,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                          if (meal.notes.trim().isNotEmpty) ...[
                            Text(
                              meal.notes,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                          ],
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  meal.isManual
                                      ? context.tr.manualTag
                                      : context.tr.ingredientsShortCount(
                                          meal.ingredients.length,
                                        ),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${formatGroupedInt(meal.calories.round(), isEnglish: context.tr.isEnglish)} kcal',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                // Desglose de macros
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.35,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _MacroPill(
                        label: context.tr.proteinShortPill,
                        grams: meal.proteinG,
                        color: AppDecorations.tokens(context).protein,
                      ),
                      _MacroPill(
                        label: context.tr.carbsShortPill,
                        grams: meal.carbsG,
                        color: AppDecorations.tokens(context).carbs,
                      ),
                      _MacroPill(
                        label: context.tr.fatShortPill,
                        grams: meal.fatG,
                        color: AppDecorations.tokens(context).fat,
                      ),
                    ],
                  ),
                ),
                if (!isPickerMode && onQuickLog != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Text(
                        context.tr.quickAddPortionLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const Spacer(),
                      _PortionBtn(
                        label:
                            '${formatCompactLocaleNumber(0.5, isEnglish: context.tr.isEnglish)}×',
                        onTap: () => onQuickLog!(0.5),
                      ),
                      const SizedBox(width: 6),
                      _PortionBtn(
                        label:
                            '${formatCompactLocaleNumber(1.0, isEnglish: context.tr.isEnglish)}×',
                        isPrimary: true,
                        onTap: () => onQuickLog!(1.0),
                      ),
                      const SizedBox(width: 6),
                      _PortionBtn(
                        label:
                            '${formatCompactLocaleNumber(1.5, isEnglish: context.tr.isEnglish)}×',
                        onTap: () => onQuickLog!(1.5),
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

class _PortionBtn extends StatelessWidget {
  const _PortionBtn({
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isPrimary
              ? theme.colorScheme.primary
              : theme.colorScheme.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: isPrimary
                ? theme.colorScheme.onPrimary
                : theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

class _MacroPill extends StatelessWidget {
  const _MacroPill({
    required this.label,
    required this.grams,
    required this.color,
  });

  final String label;
  final double grams;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          '$label: ${formatLocaleDecimal(grams, isEnglish: context.tr.isEnglish)}g',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

/// Avatar de comida: foto local, foto remota o avatar con color e icono
class _MealAvatar extends StatelessWidget {
  const _MealAvatar({required this.meal, this.size = 50});

  final CustomMeal meal;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (meal.localPhotoPath.trim().isNotEmpty &&
        File(meal.localPhotoPath).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.3),
        child: Image.file(
          File(meal.localPhotoPath),
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
    }

    if (meal.photoUrl.trim().isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.3),
        child: Image.network(
          meal.photoUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallbackAvatar(context),
        ),
      );
    }

    return _fallbackAvatar(context);
  }

  Widget _fallbackAvatar(BuildContext context) {
    final colors = [
      AppDecorations.tokens(context).protein,
      AppDecorations.tokens(context).carbs,
      AppDecorations.tokens(context).carbs,
      AppDecorations.tokens(context).fat,
      AppDecorations.tokens(context).fat,
      AppDecorations.tokens(context).carbs,
    ];
    final color = colors[meal.name.hashCode.abs() % colors.length];

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 1.5),
      ),
      child: Center(
        child: Icon(Icons.restaurant_rounded, size: size * 0.5, color: color),
      ),
    );
  }
}

/// Modal de detalle de comida guardada
class _MealDetailSheet extends StatelessWidget {
  const _MealDetailSheet({required this.meal});

  final CustomMeal meal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _MealAvatar(meal: meal, size: 60),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meal.name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (meal.notes.trim().isNotEmpty)
                      Text(
                        meal.notes,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.3,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatItem(
                  label: 'Calorías',
                  value: '${meal.calories.round()} kcal',
                ),
                _StatItem(
                  label: 'Proteína',
                  value:
                      '${formatLocaleDecimal(meal.proteinG, isEnglish: context.tr.isEnglish)}g',
                ),
                _StatItem(
                  label: 'Carbos',
                  value:
                      '${formatLocaleDecimal(meal.carbsG, isEnglish: context.tr.isEnglish)}g',
                ),
                _StatItem(
                  label: 'Grasas',
                  value:
                      '${formatLocaleDecimal(meal.fatG, isEnglish: context.tr.isEnglish)}g',
                ),
              ],
            ),
          ),
          if (meal.ingredients.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Ingredientes (${meal.ingredients.length})',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ...meal.ingredients.map(
              (ing) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  ing.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${ing.quantityGrams.round()}g · P ${formatLocaleDecimal(ing.proteinG, isEnglish: context.tr.isEnglish)}g · C ${formatLocaleDecimal(ing.carbsG, isEnglish: context.tr.isEnglish)}g · G ${formatLocaleDecimal(ing.fatG, isEnglish: context.tr.isEnglish)}g',
                ),
                trailing: Text(
                  '${ing.calories.round()} kcal',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cerrar'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Editor de Comida Personalizada: Por ingredientes o Manual directo
class CustomMealEditorPage extends ConsumerStatefulWidget {
  const CustomMealEditorPage({
    super.key,
    this.initialMeal,
    this.scanIngredientProduct,
  });

  final CustomMeal? initialMeal;
  final Future<FoodProduct?> Function(BuildContext context)?
  scanIngredientProduct;

  @override
  ConsumerState<CustomMealEditorPage> createState() =>
      _CustomMealEditorPageState();
}

class _CustomMealEditorPageState extends ConsumerState<CustomMealEditorPage> {
  final _nameCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _caloriesCtrl = TextEditingController();
  final _proteinCtrl = TextEditingController();
  final _carbsCtrl = TextEditingController();
  final _fatCtrl = TextEditingController();

  bool _isManual = false;
  String _localPhotoPath = '';
  final List<CustomMealIngredient> _ingredients = [];
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final meal = widget.initialMeal;
    if (meal != null) {
      _nameCtrl.text = meal.name;
      _notesCtrl.text = meal.notes;
      _isManual = meal.isManual;
      _localPhotoPath = meal.localPhotoPath;
      _caloriesCtrl.text = meal.calories.toStringAsFixed(0);
      _proteinCtrl.text = meal.proteinG.toStringAsFixed(1);
      _carbsCtrl.text = meal.carbsG.toStringAsFixed(1);
      _fatCtrl.text = meal.fatG.toStringAsFixed(1);
      _ingredients.addAll(meal.ingredients);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _notesCtrl.dispose();
    _caloriesCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    super.dispose();
  }

  double get _totalCalories {
    if (_isManual) {
      return double.tryParse(_caloriesCtrl.text.replaceAll(',', '.')) ?? 0;
    }
    return _ingredients.fold(0, (sum, i) => sum + i.calories);
  }

  double get _totalProtein {
    if (_isManual) {
      return double.tryParse(_proteinCtrl.text.replaceAll(',', '.')) ?? 0;
    }
    return _ingredients.fold(0, (sum, i) => sum + i.proteinG);
  }

  double get _totalCarbs {
    if (_isManual) {
      return double.tryParse(_carbsCtrl.text.replaceAll(',', '.')) ?? 0;
    }
    return _ingredients.fold(0, (sum, i) => sum + i.carbsG);
  }

  double get _totalFat {
    if (_isManual) {
      return double.tryParse(_fatCtrl.text.replaceAll(',', '.')) ?? 0;
    }
    return _ingredients.fold(0, (sum, i) => sum + i.fatG);
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked != null) {
      setState(() => _localPhotoPath = picked.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.initialMeal != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Editar comida' : 'Nueva comida')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            // Foto opcional
            Center(
              child: GestureDetector(
                onTap: _pickImage,
                child: Stack(
                  children: [
                    if (_localPhotoPath.isNotEmpty &&
                        File(_localPhotoPath).existsSync())
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.file(
                          File(_localPhotoPath),
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                        ),
                      )
                    else
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.1,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.3,
                            ),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.camera_alt_outlined,
                              size: 32,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Foto opcional',
                              style: TextStyle(
                                fontSize: 10,
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_localPhotoPath.isNotEmpty)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: GestureDetector(
                          onTap: () => setState(() => _localPhotoPath = ''),
                          child: Container(
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            padding: const EdgeInsets.all(4),
                            child: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 14,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nombre de la comida *',
                hintText: 'Ej. Batido de proteínas, Bol de avena...',
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            TextField(
              controller: _notesCtrl,
              decoration: const InputDecoration(
                labelText: 'Notas o descripción (opcional)',
                hintText: 'Ej. Con leche desnatada y canela...',
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Selector de modo
            Text(
              'Modo de creación',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Por ingredientes'),
                  ),
                  icon: Icon(Icons.list_alt_rounded),
                ),
                ButtonSegment(
                  value: true,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Manual directo'),
                  ),
                  icon: Icon(Icons.edit_note_rounded),
                ),
              ],
              selected: {_isManual},
              onSelectionChanged: (val) {
                setState(() => _isManual = val.first);
              },
            ),
            const SizedBox(height: AppSpacing.xl),

            if (!_isManual) ...[
              // Sección Por Ingredientes
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Ingredientes (${_ingredients.length})',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: _openAddIngredientSheet,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Añadir'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              if (_ingredients.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.3,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant.withValues(
                        alpha: 0.5,
                      ),
                    ),
                  ),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.post_add_rounded,
                          size: 32,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        const Text(
                          'No hay ingredientes aún.',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const Text(
                          'Pulsa "+ Añadir" para buscar o meter ingredientes con sus gramos y calcularemos los macros automáticamente.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ..._ingredients.asMap().entries.map((entry) {
                  final index = entry.key;
                  final ing = entry.value;
                  return Card(
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: ListTile(
                      title: Text(
                        ing.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${ing.quantityGrams.round()}g · ${ing.calories.round()} kcal · P ${formatLocaleDecimal(ing.proteinG, isEnglish: context.tr.isEnglish)}g · C ${formatLocaleDecimal(ing.carbsG, isEnglish: context.tr.isEnglish)}g · G ${formatLocaleDecimal(ing.fatG, isEnglish: context.tr.isEnglish)}g',
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.remove_circle_outline,
                          color: AppColors.error,
                        ),
                        onPressed: () {
                          setState(() => _ingredients.removeAt(index));
                        },
                      ),
                    ),
                  );
                }),
            ] else ...[
              // Sección Manual directo
              Text(
                'Valores nutricionales totales por ración',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _caloriesCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Calorías *',
                        suffixText: 'kcal',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextField(
                      controller: _proteinCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Proteína *',
                        suffixText: 'g',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _carbsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Carbohidratos',
                        suffixText: 'g',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextField(
                      controller: _fatCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Grasas',
                        suffixText: 'g',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: AppSpacing.xl),

            // Tarjeta de resumen de macros totales
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Totales de la comida',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _StatItem(
                        label: 'Calorías',
                        value: '${_totalCalories.round()} kcal',
                      ),
                      _StatItem(
                        label: 'Proteína',
                        value:
                            '${formatLocaleDecimal(_totalProtein, isEnglish: context.tr.isEnglish)}g',
                      ),
                      _StatItem(
                        label: 'Carbos',
                        value:
                            '${formatLocaleDecimal(_totalCarbs, isEnglish: context.tr.isEnglish)}g',
                      ),
                      _StatItem(
                        label: 'Grasas',
                        value:
                            '${formatLocaleDecimal(_totalFat, isEnglish: context.tr.isEnglish)}g',
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.xxl),

            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saveMeal,
                icon: const Icon(Icons.check),
                label: Text(isEditing ? 'Guardar cambios' : 'Crear comida'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openAddIngredientSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _AddIngredientModal(
        scanIngredientProduct: widget.scanIngredientProduct,
        onAdd: (ingredient) {
          setState(() => _ingredients.add(ingredient));
        },
      ),
    );
  }

  Future<void> _saveMeal() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, indica un nombre para la comida.'),
        ),
      );
      return;
    }

    if (!_isManual && _ingredients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Añade al menos un ingrediente o usa el modo manual.'),
        ),
      );
      return;
    }

    if (_totalCalories <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Las calorías deben ser mayores a 0.')),
      );
      return;
    }

    final meal = CustomMeal(
      id: widget.initialMeal?.id ?? const Uuid().v4(),
      name: name,
      notes: _notesCtrl.text.trim(),
      localPhotoPath: _localPhotoPath,
      isManual: _isManual,
      ingredients: _isManual ? const [] : List.unmodifiable(_ingredients),
      calories: _totalCalories,
      proteinG: _totalProtein,
      carbsG: _totalCarbs,
      fatG: _totalFat,
      createdAt: widget.initialMeal?.createdAt ?? DateTime.now(),
    );

    await HapticFeedback.mediumImpact();
    await ref.read(trazofitControllerProvider.notifier).saveCustomMeal(meal);

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Comida "${meal.name}" guardada.')),
      );
    }
  }
}

/// Modal para añadir un ingrediente buscando o metiendo a mano
class _AddIngredientModal extends ConsumerStatefulWidget {
  const _AddIngredientModal({required this.onAdd, this.scanIngredientProduct});

  final ValueChanged<CustomMealIngredient> onAdd;
  final Future<FoodProduct?> Function(BuildContext context)?
  scanIngredientProduct;

  @override
  ConsumerState<_AddIngredientModal> createState() =>
      _AddIngredientModalState();
}

class _AddIngredientModalState extends ConsumerState<_AddIngredientModal> {
  final _searchCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _gramsCtrl = TextEditingController(text: '100');
  final _calCtrl = TextEditingController();
  final _protCtrl = TextEditingController();
  final _carbsCtrl = TextEditingController();
  final _fatCtrl = TextEditingController();

  bool _isSearching = false;
  List<FoodProduct> _searchResults = [];
  FoodProduct? _selectedProduct;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _nameCtrl.dispose();
    _gramsCtrl.dispose();
    _calCtrl.dispose();
    _protCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    if (query.trim().length < 2) {
      setState(() => _searchResults = []);
      return;
    }
    setState(() => _isSearching = true);
    try {
      final service = ref.read(foodApiServiceProvider);
      final results = await service.searchByName(query);
      if (mounted) setState(() => _searchResults = results);
    } catch (_) {
      // Ignorar error de red puntual
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _scanBarcode() async {
    final override = widget.scanIngredientProduct;
    final scanned = override != null
        ? await override(context)
        : await Navigator.of(context).push<FoodProduct>(
            MaterialPageRoute(
              builder: (_) => const FoodScannerPage(returnProduct: true),
            ),
          );
    if (scanned != null && mounted) {
      _selectProduct(scanned);
    }
  }

  void _selectProduct(FoodProduct product) {
    setState(() {
      _selectedProduct = product;
      _nameCtrl.text = product.name;
      _calCtrl.text = product.caloriesPer100g.toStringAsFixed(0);
      _protCtrl.text = product.proteinPer100g.toStringAsFixed(1);
      _carbsCtrl.text = product.carbsPer100g.toStringAsFixed(1);
      _fatCtrl.text = product.fatPer100g.toStringAsFixed(1);
      _searchResults = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tr = context.tr;
    final recent = ref.watch(trazofitControllerProvider).recentFoods;

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Añadir ingrediente',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: tr.searchOpenFoodFactsHint,
                hintStyle: const TextStyle(fontSize: 13),
                prefixIcon: const Icon(Icons.search, size: 20),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 38,
                  minHeight: 38,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                suffixIcon: _isSearching
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : IconButton(
                        tooltip: tr.scanBarcodeTooltip,
                        icon: const Icon(Icons.qr_code_scanner),
                        onPressed: _scanBarcode,
                      ),
              ),
              onSubmitted: _search,
            ),
            if (_selectedProduct == null) ...[
              if (_searchResults.isNotEmpty) ...[
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 180),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _searchResults.length,
                    itemBuilder: (ctx, i) {
                      final item = _searchResults[i];
                      return ListTile(
                        dense: true,
                        title: Text(item.name, maxLines: 1),
                        subtitle: Text(
                          '${item.caloriesPer100g.round()} kcal / 100g',
                        ),
                        onTap: () => _selectProduct(item),
                      );
                    },
                  ),
                ),
              ] else if (recent.isNotEmpty && _searchCtrl.text.isEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Alimentos recientes:',
                  style: theme.textTheme.labelMedium,
                ),
                Wrap(
                  spacing: 6,
                  children: recent.take(4).map((f) {
                    return ActionChip(
                      label: Text(f.name, style: const TextStyle(fontSize: 11)),
                      onPressed: () => _selectProduct(f),
                    );
                  }).toList(),
                ),
              ],
            ],

            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nombre del ingrediente *',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _gramsCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Cantidad *',
                      suffixText: 'g',
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: TextField(
                    controller: _calCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Kcal / 100g *',
                      suffixText: 'kcal',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              tr.macrosPer100g,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _protCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: tr.proteinShortLabel,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: TextField(
                    controller: _carbsCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(labelText: tr.carbsShortLabel),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: TextField(
                    controller: _fatCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(labelText: tr.fatShortLabel),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _confirmAdd,
                icon: const Icon(Icons.check),
                label: const Text('Añadir ingrediente'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmAdd() {
    final name = _nameCtrl.text.trim();
    final grams = double.tryParse(_gramsCtrl.text.replaceAll(',', '.')) ?? 0;
    final calPer100 = double.tryParse(_calCtrl.text.replaceAll(',', '.')) ?? 0;
    final protPer100 =
        double.tryParse(_protCtrl.text.replaceAll(',', '.')) ?? 0;
    final carbsPer100 =
        double.tryParse(_carbsCtrl.text.replaceAll(',', '.')) ?? 0;
    final fatPer100 = double.tryParse(_fatCtrl.text.replaceAll(',', '.')) ?? 0;

    if (name.isEmpty || grams <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Indica un nombre y cantidad en gramos válida.'),
        ),
      );
      return;
    }

    final factor = grams / 100;
    final selected = _selectedProduct;
    if (selected != null && selected.hasBarcode) {
      final changed =
          name != selected.name.trim() ||
          (calPer100 - selected.caloriesPer100g).abs() >= 0.5 ||
          (protPer100 - selected.proteinPer100g).abs() >= 0.05 ||
          (carbsPer100 - selected.carbsPer100g).abs() >= 0.05 ||
          (fatPer100 - selected.fatPer100g).abs() >= 0.05;
      if (changed) {
        unawaited(
          ref
              .read(barcodeCacheServiceProvider)
              .saveCorrectedProduct(
                FoodProduct(
                  id: selected.id,
                  barcode: selected.barcode,
                  name: name,
                  brand: selected.brand,
                  imageUrl: selected.imageUrl,
                  caloriesPer100g: calPer100,
                  proteinPer100g: protPer100,
                  carbsPer100g: carbsPer100,
                  fatPer100g: fatPer100,
                  servingQuantityG: selected.servingQuantityG,
                  servingLabel: selected.servingLabel,
                  sugarsPer100g: selected.sugarsPer100g,
                  fiberPer100g: selected.fiberPer100g,
                  saltPer100g: selected.saltPer100g,
                  sodiumPer100g: selected.sodiumPer100g,
                  isUserCreated: true,
                  localFrontImagePath: selected.localFrontImagePath,
                  localNutritionImagePath: selected.localNutritionImagePath,
                  novaGroup: selected.novaGroup,
                  nutriscoreGrade: selected.nutriscoreGrade,
                  nutriscoreScore: selected.nutriscoreScore,
                  additivesCount: selected.additivesCount,
                  saturatedFatPer100g: selected.saturatedFatPer100g,
                ),
                isUserCorrected: true,
              ),
        );
      }
    }
    final ingredient = CustomMealIngredient(
      id: const Uuid().v4(),
      name: name,
      quantityGrams: grams,
      calories: calPer100 * factor,
      proteinG: protPer100 * factor,
      carbsG: carbsPer100 * factor,
      fatG: fatPer100 * factor,
    );

    widget.onAdd(ingredient);
    Navigator.of(context).pop();
  }
}
