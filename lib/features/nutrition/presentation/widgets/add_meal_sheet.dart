import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/app_number_format.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../core/nutrition/barcode_cache_service.dart';
import '../../../home/presentation/controllers/app_controller.dart';
import '../../data/open_food_facts_service.dart';
import '../pages/custom_meals_pages.dart';

/// Modal para añadir comida en 1 toque al bloque del día seleccionado
class AddMealBottomSheet extends ConsumerStatefulWidget {
  const AddMealBottomSheet({
    super.key,
    required this.mealType,
    required this.date,
    this.onAdded,
    this.initialTab = 0,
  });

  final MealType mealType;
  final DateTime date;
  final VoidCallback? onAdded;
  final int initialTab;

  static Future<void> show(
    BuildContext context, {
    required MealType mealType,
    required DateTime date,
    VoidCallback? onAdded,
    int initialTab = 0,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => AddMealBottomSheet(
        mealType: mealType,
        date: date,
        onAdded: onAdded,
        initialTab: initialTab,
      ),
    );
  }

  @override
  ConsumerState<AddMealBottomSheet> createState() => _AddMealBottomSheetState();
}

class _AddMealBottomSheetState extends ConsumerState<AddMealBottomSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late MealType _currentMeal;

  // Search
  final _searchCtrl = TextEditingController();
  Timer? _debounceTimer;
  bool _isSearching = false;
  List<FoodProduct> _searchResults = [];
  final Map<String, BarcodeLookupResult> _barcodeLookupById = {};

  // Quick log
  final _quickNameCtrl = TextEditingController();
  final _quickCalCtrl = TextEditingController();
  final _quickProtCtrl = TextEditingController();
  final _quickCarbsCtrl = TextEditingController();
  final _quickFatCtrl = TextEditingController();
  bool _saveQuickAsTemplate = false;
  double _repeatPortion = 1.0;

  @override
  void initState() {
    super.initState();
    _currentMeal = widget.mealType;
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    _debounceTimer?.cancel();
    _quickNameCtrl.dispose();
    _quickCalCtrl.dispose();
    _quickProtCtrl.dispose();
    _quickCarbsCtrl.dispose();
    _quickFatCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    if (query.trim().length < 2) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 350), () async {
      setState(() => _isSearching = true);
      try {
        final clean = query.trim();
        if (isLikelyBarcode(clean)) {
          final lookup = await ref
              .read(barcodeCacheServiceProvider)
              .lookupByBarcode(clean);
          if (mounted && lookup != null) {
            setState(() {
              _barcodeLookupById[lookup.product.id] = lookup;
              _searchResults = [lookup.product];
            });
            return;
          }
        }
        final service = ref.read(foodApiServiceProvider);
        final results = await service.searchByName(clean);
        if (mounted) setState(() => _searchResults = results);
      } catch (_) {
        // Ignorar fallo puntual
      } finally {
        if (mounted) setState(() => _isSearching = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(trazofitControllerProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            // Handle bar
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurfaceVariant.withValues(
                    alpha: 0.3,
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Header con selector de comida
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  Text(
                    context.tr.addToMealLabel,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: AppDecorations.limePill(
                          context,
                          radius: 20,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<MealType>(
                              value: _currentMeal,
                              isDense: true,
                              dropdownColor: AppDecorations.isDark(context)
                                  ? AppColors.darkSurface
                                  : AppColors.lightSurface,
                              icon: Icon(
                                Icons.keyboard_arrow_down,
                                color: AppDecorations.onLime(context),
                                size: 20,
                              ),
                              selectedItemBuilder: (context) {
                                return MealTypeLabel.inDayOrder.map((m) {
                                  return Center(
                                    child: Text(
                                      context.tr.mealTypeName(m),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: AppDecorations.onLime(context),
                                      ),
                                    ),
                                  );
                                }).toList();
                              },
                              items: MealTypeLabel.inDayOrder.map((m) {
                                return DropdownMenuItem(
                                  value: m,
                                  child: Text(
                                    context.tr.mealTypeName(m),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _currentMeal = val);
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 6),

            // Tab bar: 1. Mis Comidas, 2. Buscador / Escáner, 3. Registro rápido
            Container(
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              padding: const EdgeInsets.all(3),
              decoration: AppDecorations.subtleBox(context, radius: 14),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: AppDecorations.isDark(context)
                        ? AppColors.darkBorder
                        : AppColors.ink,
                    width: 1.5,
                  ),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                labelPadding: const EdgeInsets.symmetric(horizontal: 6),
                labelColor: AppDecorations.onLime(context),
                unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
                dividerColor: Colors.transparent,
                tabs: [
                  Tab(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        context.tr.quickMyMeals,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                  Tab(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        context.tr.isEnglish ? 'Search' : 'Buscador',
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                  Tab(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        context.tr.quickAdd,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.md),

            // Contenido de las pestañas
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // 1. MIS COMIDAS (1 toque con selector 0.5x, 1x, 1.5x)
                  _buildMyMealsTab(context, state, controller),

                  // 2. BUSCADOR / ESCÁNER
                  _buildSearchTab(context, state, scrollController),

                  // 3. REGISTRO RÁPIDO (5 segundos)
                  _buildQuickLogTab(context, controller),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  // TAB 1: MIS COMIDAS
  Widget _buildMyMealsTab(
    BuildContext context,
    AppState state,
    TrazofitController controller,
  ) {
    final tr = context.tr;
    final previousEntries = findPreviousMealEntriesForType(
      state.foodLogs,
      mealType: _currentMeal,
      targetDate: widget.date,
    );
    final meals = state.customMeals;
    if (meals.isEmpty && previousEntries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.bookmark_border_rounded,
                size: 48,
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.5),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                tr.noSavedMealsTitle,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                tr.noSavedMealsSubtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const CustomMealEditorPage(),
                    ),
                  );
                },
                icon: const Icon(Icons.add),
                label: Text(tr.createSavedMealAction),
              ),
            ],
          ),
        ),
      );
    }

    final itemOffset = previousEntries.isNotEmpty ? 1 : 0;
    return ListView.separated(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      itemCount: meals.length + 1 + itemOffset,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        if (previousEntries.isNotEmpty && index == 0) {
          return _RepeatPreviousMealCard(
            mealType: _currentMeal,
            entries: previousEntries,
            portion: _repeatPortion,
            onPortionChanged: (val) => setState(() => _repeatPortion = val),
            onRepeatTap: () async {
              unawaited(HapticFeedback.mediumImpact());
              final addedCount = await controller.repeatPreviousMeal(
                mealType: _currentMeal,
                targetDate: widget.date,
                portionMultiplier: _repeatPortion,
              );
              widget.onAdded?.call();
              if (context.mounted) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      tr.repeatedMealSnack(addedCount, _currentMeal),
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
          );
        }

        final mealIndex = index - itemOffset;
        if (mealIndex == meals.length) {
          return Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              children: [
                TextButton.icon(
                  key: const ValueKey('create_custom_meal_btn'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const CustomMealEditorPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(tr.createMealAction),
                ),
                TextButton.icon(
                  key: const ValueKey('manage_custom_meals_btn'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.push(AppRoutes.customMeals);
                  },
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: Text(tr.manageMyMealsAction),
                ),
              ],
            ),
          );
        }

        final meal = meals[mealIndex];
        return _QuickAddMealTile(
          meal: meal,
          onAddPortion: (portion) async {
            await HapticFeedback.mediumImpact();
            await controller.logCustomMeal(
              meal: meal,
              mealType: _currentMeal,
              portion: portion,
              date: widget.date,
            );
            widget.onAdded?.call();
            if (context.mounted) {
              Navigator.of(context).pop();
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
                      _currentMeal,
                    ),
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          },
        );
      },
    );
  }

  // TAB 2: BUSCADOR / ESCÁNER OPEN FOOD FACTS
  Widget _buildSearchTab(
    BuildContext context,
    AppState state,
    ScrollController scrollController,
  ) {
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      children: [
        // Fila de búsqueda y botón de escanear
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: context.tr.searchOpenFoodFactsHint,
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
                      : (_searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  _onSearchChanged('');
                                },
                              )
                            : null),
                ),
                onChanged: _onSearchChanged,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            IconButton.filledTonal(
              tooltip: 'Escanear código de barras',
              icon: const Icon(Icons.qr_code_scanner),
              onPressed: () {
                Navigator.of(context).pop();
                context.push(AppRoutes.foodScanner);
              },
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.md),

        // Resultados o alimentos recientes/favoritos
        if (_searchResults.isNotEmpty) ...[
          const Text(
            'Resultados de búsqueda:',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
          const SizedBox(height: 8),
          ..._searchResults.map(
            (product) => _FoodSearchResultTile(
              product: product,
              onTap: () => _openFoodLogger(context, product),
            ),
          ),
        ] else if (_searchCtrl.text.trim().length >= 2 && !_isSearching) ...[
          const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(
              child: Text(
                'No se encontraron alimentos. Prueba con otro nombre o usa el Registro Rápido.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13),
              ),
            ),
          ),
        ] else ...[
          if (state.favoriteFoods.isNotEmpty) ...[
            const Text(
              'Favoritos',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
            const SizedBox(height: 8),
            ...state.favoriteFoods
                .take(4)
                .map(
                  (f) => _FoodSearchResultTile(
                    product: f,
                    onTap: () => _openFoodLogger(context, f),
                  ),
                ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (state.recentFoods.isNotEmpty) ...[
            const Text(
              'Recientes',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
            const SizedBox(height: 8),
            ...state.recentFoods
                .take(6)
                .map(
                  (f) => _FoodSearchResultTile(
                    product: f,
                    onTap: () => _openFoodLogger(context, f),
                  ),
                ),
          ],
        ],
      ],
    );
  }

  void _openFoodLogger(BuildContext context, FoodProduct product) {
    final lookup = _barcodeLookupById[product.id];
    Navigator.of(context).pop();
    context.push(
      AppRoutes.foodLog,
      extra: {
        'product': product,
        'mealType': _currentMeal,
        'date': widget.date,
        if (lookup != null) 'barcodeSource': lookup.source,
        if (lookup != null) 'isUserCorrected': lookup.isUserCorrected,
      },
    );
  }

  // TAB 3: REGISTRO RÁPIDO
  Widget _buildQuickLogTab(
    BuildContext context,
    TrazofitController controller,
  ) {
    final tr = context.tr;
    final isEn = tr.isEnglish;
    final opt = isEn ? 'opt.' : 'opc.';
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isEn
                ? 'Quick log in ${tr.mealTypeName(_currentMeal)}'
                : 'Registro rápido en ${tr.mealTypeName(_currentMeal)}',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            isEn
                ? 'Enter calories directly; food name and macros are optional.'
                : 'Introduce las calorías directamente; nombre y macros son opcionales.',
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: AppSpacing.md),

          TextField(
            controller: _quickNameCtrl,
            decoration: InputDecoration(
              labelText: isEn
                  ? 'Food name ($opt)'
                  : 'Nombre del alimento ($opt)',
              hintText: isEn
                  ? 'E.g. Omelette, Grilled chicken...'
                  : 'Ej. Tortilla francesa, Pollo asado...',
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _quickCalCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: isEn ? 'Calories *' : 'Calorías *',
                    suffixText: 'kcal',
                    hintText: isEn ? '0.0' : '0,0',
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: TextField(
                  controller: _quickProtCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: isEn ? 'Protein ($opt)' : 'Proteína ($opt)',
                    suffixText: 'g',
                    hintText: isEn ? '0.0' : '0,0',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _quickCarbsCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: '${tr.carbsShortLabel} ($opt)',
                    suffixText: 'g',
                    hintText: isEn ? '0.0' : '0,0',
                    labelStyle: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(fontSize: 11),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: TextField(
                  controller: _quickFatCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: isEn ? 'Fat ($opt)' : 'Grasas ($opt)',
                    suffixText: 'g',
                    hintText: isEn ? '0.0' : '0,0',
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.md),

          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _saveQuickAsTemplate,
            onChanged: (val) =>
                setState(() => _saveQuickAsTemplate = val ?? false),
            title: Text(
              tr.saveAlsoToMyMealsLabel,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const ValueKey('quick_log_submit_btn'),
              onPressed: () => _submitQuickLog(controller),
              icon: const Icon(Icons.flash_on),
              label: Text(
                isEn
                    ? 'Add to ${tr.mealTypeName(_currentMeal)}'
                    : 'Añadir a ${tr.mealTypeName(_currentMeal)}',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitQuickLog(TrazofitController controller) async {
    final tr = context.tr;
    final name = _quickNameCtrl.text.trim();
    final calories =
        double.tryParse(_quickCalCtrl.text.replaceAll(',', '.')) ?? 0;
    final protein =
        double.tryParse(_quickProtCtrl.text.replaceAll(',', '.')) ?? 0;
    final carbs =
        double.tryParse(_quickCarbsCtrl.text.replaceAll(',', '.')) ?? 0;
    final fat = double.tryParse(_quickFatCtrl.text.replaceAll(',', '.')) ?? 0;

    if (calories <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr.isEnglish
                ? 'Please enter calories (> 0).'
                : 'Indica al menos las calorías (> 0).',
          ),
        ),
      );
      return;
    }

    final mealLabel = tr.mealTypeName(_currentMeal);
    unawaited(HapticFeedback.mediumImpact());
    final safeName = name.isEmpty
        ? (tr.isEnglish ? 'Quick log' : 'Alimento rápido')
        : name;
    await controller.logQuickFood(
      name: safeName,
      calories: calories,
      proteinG: protein,
      carbsG: carbs,
      fatG: fat,
      mealType: _currentMeal,
      date: widget.date,
    );
    if (_saveQuickAsTemplate) {
      await controller.saveCustomMeal(
        CustomMeal(
          id: '${DateTime.now().microsecondsSinceEpoch}',
          name: safeName,
          notes: mealLabel,
          calories: calories,
          proteinG: protein,
          carbsG: carbs,
          fatG: fat,
          createdAt: DateTime.now(),
          isManual: true,
        ),
      );
    }

    widget.onAdded?.call();
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr.isEnglish
                ? '$safeName added to $mealLabel'
                : '$safeName añadido a $mealLabel',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}

class _RepeatPreviousMealCard extends StatelessWidget {
  const _RepeatPreviousMealCard({
    required this.mealType,
    required this.entries,
    required this.portion,
    required this.onPortionChanged,
    required this.onRepeatTap,
  });

  final MealType mealType;
  final List<FoodLogEntry> entries;
  final double portion;
  final ValueChanged<double> onPortionChanged;
  final VoidCallback onRepeatTap;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);
    final totalCalories =
        entries.fold<double>(0, (sum, item) => sum + item.calories) * portion;
    final summary = entries.map((e) => e.product.name).join(', ');

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppDecorations.primaryCard(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: AppDecorations.limePill(context, radius: 10),
                child: Icon(
                  Icons.replay_rounded,
                  size: 18,
                  color: AppDecorations.onLime(context),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr.repeatPreviousMealTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '$summary · ${totalCalories.round()} kcal',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final p in const [0.5, 1.0, 1.5])
                ChoiceChip(
                  showCheckmark: false,
                  label: Text(
                    '${formatCompactLocaleNumber(p, isEnglish: tr.isEnglish)}×',
                  ),
                  selected: portion == p,
                  onSelected: (_) => onPortionChanged(p),
                ),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                onPressed: onRepeatTap,
                child: Text(tr.repeatMealAction),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Fila para añadir comida guardada con botones rápidos 0.5x, 1x, 1.5x
class _QuickAddMealTile extends StatelessWidget {
  const _QuickAddMealTile({required this.meal, required this.onAddPortion});

  final CustomMeal meal;
  final ValueChanged<double> onAddPortion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildSmallAvatar(context),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meal.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${formatGroupedInt(meal.calories.round(), isEnglish: context.tr.isEnglish)} kcal · P ${formatLocaleDecimal(meal.proteinG, isEnglish: context.tr.isEnglish)}g · C ${formatLocaleDecimal(meal.carbsG, isEnglish: context.tr.isEnglish)}g · ${context.tr.isEnglish ? 'F' : 'G'} ${formatLocaleDecimal(meal.fatG, isEnglish: context.tr.isEnglish)}g',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.end,
              children: [
                Text(
                  context.tr.portionLabel,
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                _QuickPortionChip(
                  label:
                      '${formatCompactLocaleNumber(0.5, isEnglish: context.tr.isEnglish)}×',
                  sublabel:
                      '${formatGroupedInt((meal.calories * 0.5).round(), isEnglish: context.tr.isEnglish)} kcal',
                  onTap: () => onAddPortion(0.5),
                ),
                _QuickPortionChip(
                  label:
                      '${formatCompactLocaleNumber(1.0, isEnglish: context.tr.isEnglish)}×',
                  sublabel:
                      '${formatGroupedInt(meal.calories.round(), isEnglish: context.tr.isEnglish)} kcal',
                  isPrimary: true,
                  onTap: () => onAddPortion(1.0),
                ),
                _QuickPortionChip(
                  label:
                      '${formatCompactLocaleNumber(1.5, isEnglish: context.tr.isEnglish)}×',
                  sublabel:
                      '${formatGroupedInt((meal.calories * 1.5).round(), isEnglish: context.tr.isEnglish)} kcal',
                  onTap: () => onAddPortion(1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallAvatar(BuildContext context) {
    final colors = [
      AppDecorations.tokens(context).protein,
      AppDecorations.tokens(context).carbs,
      AppDecorations.tokens(context).carbs,
      AppDecorations.tokens(context).fat,
    ];
    final color = colors[meal.name.hashCode.abs() % colors.length];

    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(child: Icon(Icons.restaurant_menu, size: 20, color: color)),
    );
  }
}

class _QuickPortionChip extends StatelessWidget {
  const _QuickPortionChip({
    required this.label,
    required this.sublabel,
    required this.onTap,
    this.isPrimary = false,
  });

  final String label;
  final String sublabel;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppDecorations.tokens(context);
    final bgColor = isPrimary
        ? theme.colorScheme.primary
        : tokens.surfaceElevated;
    final fgColor = isPrimary
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurface;
    final subFgColor = isPrimary
        ? theme.colorScheme.onPrimary.withValues(alpha: 0.82)
        : theme.colorScheme.onSurfaceVariant;
    final borderColor = isPrimary ? theme.colorScheme.primary : tokens.border;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: fgColor,
                  ),
                ),
                Text(
                  sublabel,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: subFgColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FoodSearchResultTile extends StatelessWidget {
  const _FoodSearchResultTile({required this.product, required this.onTap});

  final FoodProduct product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ListTile(
        onTap: onTap,
        title: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${product.caloriesPer100g.round()} kcal · P ${formatLocaleDecimal(product.proteinPer100g, isEnglish: context.tr.isEnglish)}g / 100g',
        ),
        trailing: Icon(
          Icons.add_circle_outline,
          color: AppDecorations.tokens(context).protein,
        ),
      ),
    );
  }
}
