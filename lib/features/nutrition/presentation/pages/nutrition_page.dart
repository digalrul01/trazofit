import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../home/presentation/controllers/app_controller.dart';
import '../widgets/add_meal_sheet.dart';

/// Pantalla Principal de Nutrición estilo "My Diary"
class NutritionPage extends ConsumerStatefulWidget {
  const NutritionPage({super.key});

  @override
  ConsumerState<NutritionPage> createState() => _NutritionPageState();
}

class _NutritionPageState extends ConsumerState<NutritionPage> {
  DateTime _selectedDate = DateTime.now();

  bool get _isToday {
    final now = DateTime.now();
    return _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;
  }

  void _previousDay() {
    setState(() {
      _selectedDate = _selectedDate.subtract(const Duration(days: 1));
    });
  }

  void _nextDay() {
    setState(() {
      _selectedDate = _selectedDate.add(const Duration(days: 1));
    });
  }

  void _goToToday() {
    setState(() {
      _selectedDate = DateTime.now();
    });
  }

  Future<void> _pickDate() async {
    final tr = ref.read(appTranslationsProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      locale: Locale(tr.language.code),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  String _formatDateHeader(DateTime date, AppTranslations tr) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final difference = target.difference(today).inDays;

    final monthNamesEs = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic'
    ];
    final monthNamesEn = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final monthNames = tr.isEnglish ? monthNamesEn : monthNamesEs;
    final dayMonth = '${date.day} ${monthNames[date.month - 1]}';

    if (difference == 0) return '${tr.today}, $dayMonth';
    if (difference == -1) return '${tr.yesterday}, $dayMonth';
    if (difference == 1) return '${tr.tomorrow}, $dayMonth';

    final weekDaysEs = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
    final weekDaysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final weekDays = tr.isEnglish ? weekDaysEn : weekDaysEs;
    final weekDay = weekDays[date.weekday - 1];
    return '$weekDay, $dayMonth';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
    final tr = ref.watch(appTranslationsProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final goal = state.nutritionGoal;
    final totals = controller.foodTotalsForDay(_selectedDate);
    final allDayLogs = controller.foodLogsForDay(_selectedDate);
    final waterCurrent = controller.waterForDay(_selectedDate);
    final waterGoal = goal.waterMl > 0 ? goal.waterMl : 2500;

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr.nutritionTitle),
        actions: [
          IconButton(
            tooltip: tr.weeklySummary,
            icon: const Icon(Icons.bar_chart_rounded),
            onPressed: () => context.push(AppRoutes.weeklyNutrition),
          ),
          IconButton(
            tooltip: tr.myMeals,
            icon: const Icon(Icons.bookmark_border_rounded),
            onPressed: () => context.push(AppRoutes.customMeals),
          ),
          IconButton(
            tooltip: tr.searchFoods,
            icon: const Icon(Icons.search),
            onPressed: () => context.push(AppRoutes.foodSearch),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.lg,
            120, // Espacio suficiente para no quedar tapado por la barra flotante
          ),
          children: [
            // 1. Selector de fecha (< Ayer | Hoy | Mañana >)
            _DateSelectorBar(
              formattedDate: _formatDateHeader(_selectedDate, tr),
              isToday: _isToday,
              onPrevious: _previousDay,
              onNext: _nextDay,
              onPickDate: _pickDate,
              onGoToday: _goToToday,
            ),
            const SizedBox(height: AppSpacing.md),

            // 2. Tarjeta resumen principal "My Diary"
            _MyDiaryHeroCard(
              goal: goal,
              totals: totals,
              isDark: isDark,
            ),
            const SizedBox(height: AppSpacing.lg),

            // 3. Accesos rápidos
            _QuickActionsRow(
              date: _selectedDate,
              onRefresh: () => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 4. Tarjeta de Agua / Hidratación
            _WaterTrackerCard(
              currentMl: waterCurrent,
              goalMl: waterGoal,
              isDark: isDark,
              onAddWater: (delta) async {
                await controller.addWater(dateKey(_selectedDate), delta);
                setState(() {});
              },
            ),
            const SizedBox(height: AppSpacing.xl),

            // 5. Bloques del día: Desayuno, Comida, Merienda, Cena
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr.mealsToday,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  tr.isEnglish
                      ? '${allDayLogs.length} ${allDayLogs.length == 1 ? 'record' : 'records'}'
                      : '${allDayLogs.length} registro${allDayLogs.length == 1 ? '' : 's'}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            ...MealTypeLabel.inDayOrder.map((mealType) {
              final mealEntries = allDayLogs
                  .where((entry) => entry.mealType == mealType)
                  .toList();
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: _MealDayBlock(
                  mealType: mealType,
                  entries: mealEntries,
                  date: _selectedDate,
                  dailyGoalCalories: goal.calories.toDouble(),
                  onAddTap: () {
                    AddMealBottomSheet.show(
                      context,
                      mealType: mealType,
                      date: _selectedDate,
                      onAdded: () => setState(() {}),
                    );
                  },
                  onDeleteEntry: (entry) async {
                    await HapticFeedback.selectionClick();
                    await controller.deleteFoodLog(entry.id);
                    setState(() {});
                  },
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

/// Selector de fecha interactivo
class _DateSelectorBar extends StatelessWidget {
  const _DateSelectorBar({
    required this.formattedDate,
    required this.isToday,
    required this.onPrevious,
    required this.onNext,
    required this.onPickDate,
    required this.onGoToday,
  });

  final String formattedDate;
  final bool isToday;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onPickDate;
  final VoidCallback onGoToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          tooltip: context.tr.isEnglish ? 'Previous day' : 'Día anterior',
          icon: const Icon(Icons.chevron_left, size: 28),
          onPressed: onPrevious,
        ),
        InkWell(
          onTap: onPickDate,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF131926) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isToday
                    ? theme.colorScheme.primary.withValues(alpha: 0.5)
                    : (isDark ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB)),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  size: 15,
                  color: isToday
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Text(
                  formattedDate,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: isToday
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.arrow_drop_down,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isToday) ...[
              TextButton(
                onPressed: onGoToday,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(40, 32),
                ),
                child: Text(context.tr.today, style: const TextStyle(fontSize: 12)),
              ),
            ],
            IconButton(
              tooltip: context.tr.isEnglish ? 'Next day' : 'Día siguiente',
              icon: const Icon(Icons.chevron_right, size: 28),
              onPressed: onNext,
            ),
          ],
        ),
      ],
    );
  }
}

/// Tarjeta Resumen Principal "My Diary"
class _MyDiaryHeroCard extends StatelessWidget {
  const _MyDiaryHeroCard({
    required this.goal,
    required this.totals,
    required this.isDark,
  });

  final NutritionGoal goal;
  final FoodMacroTotals totals;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cardBg = isDark ? const Color(0xFF131926) : Colors.white;
    final border = isDark ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB);
    final primaryColor = theme.colorScheme.primary;

    final remainingKcal = max<double>(0, goal.calories - totals.calories);
    final progress = goal.calories <= 0
        ? 0.0
        : (totals.calories / goal.calories).clamp(0.0, 1.0);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: border, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Fila superior: Consumidas vs Anillo Circular
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Columna izquierda: Consumidas y Objetivo
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: primaryColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          context.tr.eaten,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '${totals.calories.round()}',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'kcal',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${context.tr.isEnglish ? 'Target' : 'Objetivo'}: ${goal.calories.round()} kcal',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),

              // Columna derecha: Anillo circular estilo Musemind / Fitbit
              SizedBox(
                width: 104,
                height: 104,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Anillo de fondo
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: CircularProgressIndicator(
                        value: 1.0,
                        strokeWidth: 9,
                        color: isDark
                            ? const Color(0xFF1B2335)
                            : const Color(0xFFF1F5F9),
                      ),
                    ),
                    // Anillo de progreso
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 9,
                        strokeCap: StrokeCap.round,
                        color: totals.calories > goal.calories
                            ? AppColors.error
                            : primaryColor,
                      ),
                    ),
                    // Texto central
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${remainingKcal.round()}',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: totals.calories > goal.calories
                                ? AppColors.error
                                : theme.colorScheme.onSurface,
                            letterSpacing: -0.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          totals.calories > goal.calories
                              ? context.tr.over
                              : (context.tr.isEnglish ? 'kcal left' : 'kcal rest.'),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),
          Divider(
            color: border,
            height: 1,
          ),
          const SizedBox(height: AppSpacing.md),

          // 3 Barras horizontales: Proteína, Carbos, Grasas
          _MacroProgressBar(
            label: context.tr.protein,
            consumed: totals.proteinG,
            target: goal.proteinG.toDouble(),
            color: AppColors.protein,
            isDark: isDark,
          ),
          const SizedBox(height: AppSpacing.sm),
          _MacroProgressBar(
            label: context.tr.carbs,
            consumed: totals.carbsG,
            target: goal.carbsG.toDouble(),
            color: AppColors.carbs,
            isDark: isDark,
          ),
          const SizedBox(height: AppSpacing.sm),
          _MacroProgressBar(
            label: context.tr.fat,
            consumed: totals.fatG,
            target: goal.fatG.toDouble(),
            color: AppColors.fat,
            isDark: isDark,
          ),
        ],
      ),
    );
  }
}

/// Barra horizontal individual para un macronutriente
class _MacroProgressBar extends StatelessWidget {
  const _MacroProgressBar({
    required this.label,
    required this.consumed,
    required this.target,
    required this.color,
    required this.isDark,
  });

  final String label;
  final double consumed;
  final double target;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ratio = target <= 0 ? 0.0 : (consumed / target).clamp(0.0, 1.0);
    final remaining = max<double>(0, target - consumed);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ],
            ),
            Text(
              '${consumed.round()}g / ${target.round()}g · ${remaining.round()}g ${context.tr.left}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                fontSize: 12,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: isDark
                ? const Color(0xFF1B2335)
                : const Color(0xFFF1F5F9),
            color: color,
          ),
        ),
      ],
    );
  }
}

/// Fila de botones de acceso rápido
class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow({required this.date, required this.onRefresh});

  final DateTime date;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _ActionPill(
            icon: Icons.bar_chart_rounded,
            label: context.tr.weeklySummary,
            onTap: () => context.push(AppRoutes.weeklyNutrition),
          ),
          const SizedBox(width: 8),
          _ActionPill(
            icon: Icons.qr_code_scanner,
            label: context.tr.quickScan,
            onTap: () => context.push(AppRoutes.foodScanner),
          ),
          const SizedBox(width: 8),
          _ActionPill(
            icon: Icons.star_rate_rounded,
            label: context.tr.rate,
            onTap: () => context.push(AppRoutes.foodScanner, extra: true),
          ),
          const SizedBox(width: 8),
          _ActionPill(
            icon: Icons.search,
            label: context.tr.quickSearch,
            onTap: () => AddMealBottomSheet.show(
              context,
              mealType: MealType.lunch,
              date: date,
              initialTab: 1,
              onAdded: onRefresh,
            ),
          ),
          const SizedBox(width: 8),
          _ActionPill(
            icon: Icons.flash_on_rounded,
            label: context.tr.isEnglish ? 'Quick log' : 'Registro rápido',
            onTap: () => AddMealBottomSheet.show(
              context,
              mealType: MealType.lunch,
              date: date,
              initialTab: 2,
              onAdded: onRefresh,
            ),
          ),
          const SizedBox(width: 8),
          _ActionPill(
            icon: Icons.bookmark_border_rounded,
            label: context.tr.myMeals,
            onTap: () => context.push(AppRoutes.customMeals),
          ),
        ],
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1B2335) : const Color(0xFFF1F5F9);
    final border = isDark ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: theme.colorScheme.primary),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bloque de Comida del Día estilo Yazio (Desayuno, Comida, Merienda, Cena, Extras)
class _MealDayBlock extends StatefulWidget {
  const _MealDayBlock({
    required this.mealType,
    required this.entries,
    required this.date,
    required this.dailyGoalCalories,
    required this.onAddTap,
    required this.onDeleteEntry,
  });

  final MealType mealType;
  final List<FoodLogEntry> entries;
  final DateTime date;
  final double dailyGoalCalories;
  final VoidCallback onAddTap;
  final ValueChanged<FoodLogEntry> onDeleteEntry;

  @override
  State<_MealDayBlock> createState() => _MealDayBlockState();
}

class _MealDayBlockState extends State<_MealDayBlock> {
  bool _isExpanded = false;

  double get _totalCalories => widget.entries.fold(0, (sum, e) => sum + e.calories);
  double get _totalProtein => widget.entries.fold(0, (sum, e) => sum + e.proteinG);
  double get _totalCarbs => widget.entries.fold(0, (sum, e) => sum + e.carbsG);
  double get _totalFat => widget.entries.fold(0, (sum, e) => sum + e.fatG);

  /// Reparto estimado de calorías según la comida (estilo Yazio)
  double get _estimatedMealTarget => switch (widget.mealType) {
        MealType.breakfast => widget.dailyGoalCalories * 0.25,
        MealType.lunch => widget.dailyGoalCalories * 0.35,
        MealType.snacks => widget.dailyGoalCalories * 0.15,
        MealType.dinner => widget.dailyGoalCalories * 0.25,
        MealType.extra => widget.dailyGoalCalories * 0.10,
      };

  /// Emoji realista de comida según la categoría
  String get _mealEmoji => switch (widget.mealType) {
        MealType.breakfast => '🥣',
        MealType.lunch => '🍝',
        MealType.snacks => '🍎',
        MealType.dinner => '🥗',
        MealType.extra => '🥜',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF131926) : Colors.white;
    final border = isDark ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB);
    final avatarBg = isDark ? const Color(0xFF1B2335) : const Color(0xFFF1F5F9);
    final neutralRing = isDark ? const Color(0xFF1F2937) : const Color(0xFFE2E8F0);

    final target = _estimatedMealTarget;
    final progress =
        target > 0 ? (_totalCalories / target).clamp(0.0, 1.0) : 0.0;

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: border,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header estilo Yazio con avatar circular y anillo fino
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              if (widget.entries.isNotEmpty) {
                HapticFeedback.selectionClick();
                setState(() => _isExpanded = !_isExpanded);
              } else {
                widget.onAddTap();
              }
            },
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  // Izquierda: Avatar circular con emoji realista y anillo de progreso fino
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Círculo suave de fondo con emoji
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: avatarBg,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _mealEmoji,
                            style: const TextStyle(fontSize: 20, height: 1),
                          ),
                        ),
                        // Anillo circular fino de progreso
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 3.0,
                            strokeCap: StrokeCap.round,
                            backgroundColor: neutralRing,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),

                  // Centro: Título, calorías y lista compacta de alimentos
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr.mealTypeName(widget.mealType),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          target > 0
                              ? '${_totalCalories.round()} / ${target.round()} kcal'
                              : '${_totalCalories.round()} kcal',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (widget.entries.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            widget.entries.map((e) => e.product.name).join(', '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Derecha: Botón circular '+' y chevron de expansión si hay registros
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Material(
                        color: theme.colorScheme.primary,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            widget.onAddTap();
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(7.0),
                            child: Icon(
                              Icons.add,
                              size: 20,
                              color: theme.colorScheme.onPrimary,
                            ),
                          ),
                        ),
                      ),
                      if (widget.entries.isNotEmpty) ...[
                        const SizedBox(width: 4),
                        Icon(
                          _isExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 22,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Desglose expandible con los alimentos registrados
          if (_isExpanded && widget.entries.isNotEmpty) ...[
            Divider(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.25),
              height: 1,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                0,
              ),
              child: Row(
                children: [
                  Text(
                    'P ${_totalProtein.toStringAsFixed(1)}g · C ${_totalCarbs.toStringAsFixed(1)}g · G ${_totalFat.toStringAsFixed(1)}g',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              itemCount: widget.entries.length,
              separatorBuilder: (_, _) => Divider(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.15),
                height: 1,
              ),
              itemBuilder: (context, index) {
                final entry = widget.entries[index];
                return _MealItemTile(
                  entry: entry,
                  onDelete: () => widget.onDeleteEntry(entry),
                );
              },
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
        ],
      ),
    );
  }
}

/// Fila para un alimento dentro de un bloque del día
class _MealItemTile extends StatelessWidget {
  const _MealItemTile({
    required this.entry,
    required this.onDelete,
  });

  final FoodLogEntry entry;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          // Icono o thumbnail
          _buildItemThumbnail(context),
          const SizedBox(width: AppSpacing.sm),

          // Nombre y macros
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.product.name,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${entry.quantityGrams.round()}g · ${entry.calories.round()} kcal · P ${entry.proteinG.toStringAsFixed(1)}g · C ${entry.carbsG.toStringAsFixed(1)}g · G ${entry.fatG.toStringAsFixed(1)}g',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 11,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // Botón borrar
          IconButton(
            icon: Icon(
              Icons.close,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
            ),
            tooltip: context.tr.delete,
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }

  Widget _buildItemThumbnail(BuildContext context) {
    final p = entry.product;
    if (p.imageUrl.trim().isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          p.imageUrl,
          width: 38,
          height: 38,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _defaultThumb(context),
        ),
      );
    }
    return _defaultThumb(context);
  }

  Widget _defaultThumb(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        Icons.fastfood_rounded,
        size: 18,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

/// Tarjeta visual compacta de Agua / Hidratación estilo "My Diary"
class _WaterTrackerCard extends StatelessWidget {
  const _WaterTrackerCard({
    required this.currentMl,
    required this.goalMl,
    required this.isDark,
    required this.onAddWater,
  });

  final int currentMl;
  final int goalMl;
  final bool isDark;
  final ValueChanged<int> onAddWater;

  String _formatMl(int ml) {
    if (ml >= 1000) {
      final thousands = ml ~/ 1000;
      final remainder = (ml % 1000).toString().padLeft(3, '0');
      return '$thousands.$remainder';
    }
    return ml.toString();
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);
    final isGoalReached = currentMl >= goalMl && goalMl > 0;
    final progress = goalMl > 0 ? (currentMl / goalMl).clamp(0.0, 1.0) : 0.0;
    final percent = (progress * 100).toInt();

    final cardBg = isDark ? const Color(0xFF131926) : Colors.white;
    final borderColor = isGoalReached
        ? const Color(0xFF10B981).withValues(alpha: 0.35)
        : (isDark ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB));

    const waterBlue = AppColors.water;
    const successGreen = Color(0xFF10B981);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Fila superior: Icono, Título y Badge de porcentaje
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: isGoalReached
                      ? successGreen.withValues(alpha: 0.15)
                      : waterBlue.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  isGoalReached
                      ? Icons.check_circle_rounded
                      : Icons.water_drop_rounded,
                  color: isGoalReached ? successGreen : waterBlue,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr.water,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isGoalReached
                          ? tr.waterGoalReached
                          : '${_formatMl(currentMl)} ${tr.waterOfGoal} ${_formatMl(goalMl)} ml',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isGoalReached
                            ? successGreen
                            : theme.colorScheme.onSurfaceVariant,
                        fontWeight: isGoalReached ? FontWeight.w800 : FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              // Badge de porcentaje / check
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isGoalReached
                      ? successGreen.withValues(alpha: 0.15)
                      : waterBlue.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isGoalReached
                        ? successGreen.withValues(alpha: 0.3)
                        : waterBlue.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isGoalReached) ...[
                      const Icon(Icons.check, size: 14, color: successGreen),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      '$percent%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: isGoalReached
                            ? successGreen
                            : (isDark ? const Color(0xFF7DD3FC) : waterBlue),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Display numérico principal: e.g. 1.250 / 2.600 ml
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                _formatMl(currentMl),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: isGoalReached
                      ? successGreen
                      : (isDark ? Colors.white : const Color(0xFF0F172A)),
                  letterSpacing: -0.5,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '/ ${_formatMl(goalMl)} ml',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Barra de progreso estilizada
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 8,
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1B2335)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Stack(
                children: [
                  FractionallySizedBox(
                    widthFactor: progress,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isGoalReached
                              ? [const Color(0xFF34D399), const Color(0xFF10B981)]
                              : [const Color(0xFF38BDF8), const Color(0xFF0284C7)],
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Botones de acción rápida: +250 ml (principal con 1 vaso), +500 ml, -250 ml
          Row(
            children: [
              // Botón principal de 1 toque: +250 ml (1 vaso)
              Expanded(
                flex: 5,
                child: FilledButton.tonalIcon(
                  onPressed: () async {
                    await HapticFeedback.lightImpact();
                    onAddWater(250);
                  },
                  icon: const Icon(Icons.local_drink_rounded, size: 18),
                  label: Text(
                    tr.add250ml,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: isDark
                        ? waterBlue.withValues(alpha: 0.18)
                        : const Color(0xFFE0F2FE),
                    foregroundColor: isDark
                        ? const Color(0xFFBAE6FD)
                        : const Color(0xFF0369A1),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),

              // Botón secundario: +500 ml
              Expanded(
                flex: 3,
                child: OutlinedButton(
                  onPressed: () async {
                    await HapticFeedback.lightImpact();
                    onAddWater(500);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDark ? Colors.white : const Color(0xFF0284C7),
                    side: BorderSide(
                      color: isDark
                          ? const Color(0xFF1F2937)
                          : const Color(0xFFBAE6FD),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    tr.add500ml,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),

              // Botón restar: -250 ml
              IconButton.outlined(
                tooltip: tr.sub250ml,
                onPressed: currentMl > 0
                    ? () async {
                        await HapticFeedback.selectionClick();
                        onAddWater(-250);
                      }
                    : null,
                icon: const Icon(Icons.remove_rounded, size: 18),
                style: IconButton.styleFrom(
                  foregroundColor: theme.colorScheme.onSurfaceVariant,
                  side: BorderSide(
                    color: isDark
                        ? const Color(0xFF1F2937)
                        : const Color(0xFFE5E7EB),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
