import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/formatting/app_number_format.dart';
import '../../../../core/models/app_models.dart';
import '../../../../core/nutrition/nutrition_engine.dart';
import '../../../home/presentation/controllers/app_controller.dart';
import '../widgets/add_meal_sheet.dart';
import '../widgets/quick_nutrition_goal_sheet.dart';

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
    final suggestion = NutritionProgressAdjuster.evaluate(
      bodyMetrics: state.bodyMetrics,
      profile: state.profile,
      goal: goal,
    );
    final showWeeklySuggestion = suggestion != null &&
        state.dismissedNutritionSuggestionKey != suggestion.latestWeekKey;

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr.nutritionTitle.toUpperCase()),
        actions: [
          IconButton(
            tooltip: tr.weeklySummary,
            icon: const Icon(Icons.bar_chart_rounded),
            onPressed: () => context.push(AppRoutes.weeklyNutrition),
          ),
          IconButton(
            tooltip: tr.myMeals,
            icon: const Icon(Icons.bookmark_border_rounded),
            onPressed: () => AddMealBottomSheet.show(
              context,
              mealType: MealType.lunch,
              date: _selectedDate,
              onAdded: () => setState(() {}),
            ),
          ),
          IconButton(
            tooltip: tr.searchFoods,
            icon: const Icon(Icons.search),
            onPressed: () => AddMealBottomSheet.show(
              context,
              mealType: MealType.lunch,
              date: _selectedDate,
              initialTab: 1,
              onAdded: () => setState(() {}),
            ),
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
            const SizedBox(height: AppSpacing.sm),

            // 2. Cabecera compacta estilo Foodvisor / FoodNoms
            _CompactNutritionHeaderCard(
              goal: goal,
              totals: totals,
              isDark: isDark,
              onEditGoals: () => showQuickNutritionGoalSheet(context, ref),
            ),
            const SizedBox(height: AppSpacing.sm),
            _WaterIntakeCard(
              waterCurrent: waterCurrent,
              waterGoal: waterGoal,
              onAddWater: (delta) async {
                await controller.addWater(dateKey(_selectedDate), delta);
                setState(() {});
              },
            ),
            const SizedBox(height: AppSpacing.md),

            if (showWeeklySuggestion) ...[
              _WeeklyProgressAdjustmentCard(
                suggestion: suggestion,
                onApply: () async {
                  await controller.applyWeeklyNutritionSuggestion(suggestion);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(tr.adjustmentAppliedSnack)),
                  );
                },
                onDismiss: () async {
                  await controller.dismissWeeklyNutritionSuggestion(
                    suggestion.latestWeekKey,
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            // 3. Accesos rápidos
            _QuickActionsRow(
              date: _selectedDate,
              onRefresh: () => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.md),

            // 5. Bloques del día: Desayuno, Comida, Merienda, Cena
            Row(
              children: [
                Expanded(
                  child: Text(
                    tr.mealsToday,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  tr.isEnglish
                      ? '${allDayLogs.length} ${allDayLogs.length == 1 ? 'record' : 'records'}'
                      : '${allDayLogs.length} registro${allDayLogs.length == 1 ? '' : 's'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
              final previousEntries = mealEntries.isEmpty
                  ? findPreviousMealEntriesForType(
                      state.foodLogs,
                      mealType: mealType,
                      targetDate: _selectedDate,
                    )
                  : const <FoodLogEntry>[];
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
                  onRepeatPrevious: previousEntries.isEmpty
                      ? null
                      : () async {
                          final added = await controller.repeatPreviousMeal(
                            mealType: mealType,
                            targetDate: _selectedDate,
                          );
                          if (!context.mounted) return;
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                context.tr.repeatedMealSnack(added, mealType),
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                  onSaveEntryAsTemplate: (entry) async {
                    final saved =
                        await controller.saveFoodLogAsCustomMeal(entry);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content:
                            Text(context.tr.savedToMyMealsSnack(saved.name)),
                        duration: const Duration(seconds: 2),
                      ),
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
    final tr = context.tr;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 360;
        return Row(
          children: [
            IconButton(
              constraints: BoxConstraints.tightFor(
                width: compact ? 40 : 48,
                height: 48,
              ),
              padding: EdgeInsets.zero,
              tooltip: tr.isEnglish ? 'Previous day' : 'Día anterior',
              icon: const Icon(Icons.chevron_left, size: 28),
              onPressed: onPrevious,
            ),
            Expanded(
              child: InkWell(
                onTap: onPickDate,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 4 : 12,
                    vertical: 7,
                  ),
                  decoration: isToday
                      ? AppDecorations.limePill(context, radius: 14)
                      : AppDecorations.subtleBox(context, radius: 14),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 15,
                          color: isToday
                              ? AppDecorations.onLime(context)
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          formattedDate,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: isToday
                                ? AppDecorations.onLime(context)
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.arrow_drop_down,
                          size: 18,
                          color: isToday
                              ? AppDecorations.onLime(context)
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (!isToday)
              TextButton(
                onPressed: onGoToday,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.symmetric(horizontal: compact ? 2 : 8),
                  minimumSize: Size(compact ? 38 : 48, 40),
                ),
                child: Text(tr.today, style: const TextStyle(fontSize: 12)),
              ),
            IconButton(
              constraints: BoxConstraints.tightFor(
                width: compact ? 40 : 48,
                height: 48,
              ),
              padding: EdgeInsets.zero,
              tooltip: tr.isEnglish ? 'Next day' : 'Día siguiente',
              icon: const Icon(Icons.chevron_right, size: 28),
              onPressed: onNext,
            ),
          ],
        );
      },
    );
  }
}

/// Cabecera compacta de Nutrición estilo Foodvisor / FoodNoms
class _CompactNutritionHeaderCard extends StatelessWidget {
  const _CompactNutritionHeaderCard({
    required this.goal,
    required this.totals,
    required this.isDark,
    required this.onEditGoals,
  });

  final NutritionGoal goal;
  final FoodMacroTotals totals;
  final bool isDark;
  final VoidCallback onEditGoals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tr = context.tr;
    final trackBg = AppDecorations.progressTrack(context);

    final goalCal = (goal.calories > 0 ? goal.calories : 2000).toDouble();
    final calRatio = (totals.calories / goalCal).clamp(0.0, 1.0);
    final remainingCal = goalCal - totals.calories;
    final isOver = remainingCal < 0;
    final absDelta = remainingCal.abs().round();
    final formattedCalories = formatGroupedInt(
      totals.calories.round(),
      isEnglish: tr.isEnglish,
    );
    final formattedGoal = formatGroupedInt(
      goalCal.round(),
      isEnglish: tr.isEnglish,
    );
    final formattedDelta = formatGroupedInt(
      absDelta,
      isEnglish: tr.isEnglish,
    );
    final calorieDeltaLabel = isOver
        ? '$formattedDelta kcal ${tr.isEnglish ? 'over' : 'de más'}'
        : '$formattedDelta kcal ${tr.isEnglish ? 'remaining' : 'restantes'}';

    final badgeBg = isOver
        ? AppColors.error.withValues(alpha: isDark ? 0.22 : 0.14)
        : AppColors.primary;
    final badgeFg = isOver
        ? (isDark ? const Color(0xFFFDA4AF) : AppColors.ink)
        : AppColors.ink;

    return Container(
      key: const ValueKey('nutrition_macro_card'),
      decoration: AppDecorations.primaryCard(context),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Calorías protagonistas arriba + badge de Restantes
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: AppDecorations.subtleBox(
                  context,
                  color: const Color(0xFFF97316).withValues(alpha: 0.18),
                  radius: 10,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: Color(0xFFF97316),
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr.calories,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: RichText(
                        key: const ValueKey('nutrition_calories_total'),
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: formattedCalories,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [FontFeature.tabularFigures()],
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            TextSpan(
                              text: ' / $formattedGoal kcal',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [FontFeature.tabularFigures()],
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onEditGoals,
                  borderRadius: BorderRadius.circular(10),
                  child: Tooltip(
                    message: tr.editNutritionGoalsTooltip,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: AppDecorations.subtleBox(
                        context,
                        radius: 10,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.edit_outlined,
                        size: 15,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isDark ? const Color(0xFF000000) : AppColors.ink,
                      width: 1.0,
                    ),
                  ),
                  child: Text(
                    calorieDeltaLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: badgeFg,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 8,
            width: double.infinity,
            decoration: BoxDecoration(
              color: trackBg,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.ink,
                width: 1.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: calRatio,
                child: Container(
                  color: isOver ? AppColors.error : const Color(0xFFF97316),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 2. Macronutrients use labeled progress bars so 0 g is explicit.
          _MacroProgressRow(
            key: const ValueKey('macro_progress_protein'),
            label: tr.protein,
            value: totals.proteinG,
            target: goal.proteinG,
            color: AppColors.protein,
            isEnglish: tr.isEnglish,
          ),
          const SizedBox(height: 12),
          _MacroProgressRow(
            key: const ValueKey('macro_progress_carbs'),
            label: tr.carbs,
            value: totals.carbsG,
            target: goal.carbsG,
            color: AppColors.carbs,
            isEnglish: tr.isEnglish,
          ),
          const SizedBox(height: 12),
          _MacroProgressRow(
            key: const ValueKey('macro_progress_fat'),
            label: tr.fat,
            value: totals.fatG,
            target: goal.fatG,
            color: AppColors.fat,
            isEnglish: tr.isEnglish,
          ),
        ],
      ),
    );
  }
}

class _MacroProgressRow extends StatelessWidget {
  const _MacroProgressRow({
    super.key,
    required this.label,
    required this.value,
    required this.target,
    required this.color,
    required this.isEnglish,
  });

  final String label;
  final double value;
  final int target;
  final Color color;
  final bool isEnglish;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final remaining = (target - value).clamp(0.0, target.toDouble());
    final progress = target > 0 ? (value / target).clamp(0.0, 1.0) : 0.0;
    final currentText = formatCompactLocaleNumber(value, isEnglish: isEnglish);
    final remainingText =
        formatCompactLocaleNumber(remaining, isEnglish: isEnglish);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '$currentText g',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 16, top: 2),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${isEnglish ? 'Goal' : 'Objetivo'}: $target g',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (value < target)
                Text(
                  '$remainingText g ${isEnglish ? 'left' : 'restantes'}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                )
              else if (value > target)
                Text(
                  '+${formatCompactLocaleNumber(value - target, isEnglish: isEnglish)} g',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: LinearProgressIndicator(
            minHeight: 6,
            value: progress,
            backgroundColor: AppDecorations.progressTrack(context),
            color: color,
          ),
        ),
      ],
    );
  }
}

class _WaterIntakeCard extends StatelessWidget {
  const _WaterIntakeCard({
    required this.waterCurrent,
    required this.waterGoal,
    required this.onAddWater,
  });

  final int waterCurrent;
  final int waterGoal;
  final ValueChanged<int> onAddWater;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);
    final progress = waterGoal > 0
        ? (waterCurrent / waterGoal).clamp(0.0, 1.0)
        : 0.0;
    final current = formatWaterLiters(waterCurrent, isEnglish: tr.isEnglish);
    final goal = formatWaterLiters(waterGoal, isEnglish: tr.isEnglish);

    return Container(
      key: const ValueKey('water_intake_card'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppDecorations.subtleBox(context, radius: AppRadius.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.water_drop_rounded, color: AppColors.water, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr.water,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '$current / $goal',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              key: const ValueKey('water_intake_progress'),
              minHeight: 6,
              value: progress,
              backgroundColor: AppDecorations.progressTrack(context),
              color: AppColors.water,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              _WaterQuickAddButton(
                label: tr.add250ml,
                amount: 250,
                icon: Icons.local_drink_rounded,
                onAddWater: onAddWater,
              ),
              _WaterQuickAddButton(
                label: tr.add500ml,
                amount: 500,
                icon: Icons.water_drop_rounded,
                onAddWater: onAddWater,
              ),
              if (waterCurrent > 0)
                _WaterQuickAddButton(
                  label: tr.sub250ml,
                  amount: -250,
                  icon: Icons.remove_rounded,
                  onAddWater: onAddWater,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WaterQuickAddButton extends StatelessWidget {
  const _WaterQuickAddButton({
    required this.label,
    required this.amount,
    required this.icon,
    required this.onAddWater,
  });

  final String label;
  final int amount;
  final IconData icon;
  final ValueChanged<int> onAddWater;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      key: ValueKey('water_quick_add_$amount'),
      avatar: Icon(icon, size: 16, color: AppColors.water),
      label: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
      ),
      backgroundColor: AppDecorations.tokens(context).surface,
      side: BorderSide(color: AppDecorations.tokens(context).border),
      onPressed: () {
        HapticFeedback.lightImpact();
        onAddWater(amount);
      },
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
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        children: [
          _ActionPill(
            key: const ValueKey('nutrition_action_weekly'),
            icon: Icons.bar_chart_rounded,
            label: context.tr.weeklySummary,
            onTap: () => context.push(AppRoutes.weeklyNutrition),
          ),
          const SizedBox(width: 8),
          _ActionPill(
            key: const ValueKey('nutrition_action_scan'),
            icon: Icons.qr_code_scanner,
            label: context.tr.quickScan,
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
            key: const ValueKey('nutrition_action_rate'),
            icon: Icons.star_rate_rounded,
            label: context.tr.rate,
            onTap: () => context.push(AppRoutes.foodScanner, extra: true),
          ),
          const SizedBox(width: 8),
          _ActionPill(
            key: const ValueKey('nutrition_action_search'),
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
            key: const ValueKey('nutrition_action_quick_log'),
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
            key: const ValueKey('nutrition_action_my_meals'),
            icon: Icons.bookmark_border_rounded,
            label: context.tr.myMeals,
            onTap: () => AddMealBottomSheet.show(
              context,
              mealType: MealType.lunch,
              date: date,
              initialTab: 0,
              onAdded: onRefresh,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = AppDecorations.isDark(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: AppDecorations.subtleBox(
            context,
            color: isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurface,
            radius: 14,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: AppDecorations.accentInk(context)),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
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
    required this.onSaveEntryAsTemplate,
    this.onRepeatPrevious,
  });

  final MealType mealType;
  final List<FoodLogEntry> entries;
  final DateTime date;
  final double dailyGoalCalories;
  final VoidCallback onAddTap;
  final ValueChanged<FoodLogEntry> onDeleteEntry;
  final ValueChanged<FoodLogEntry> onSaveEntryAsTemplate;
  final VoidCallback? onRepeatPrevious;

  @override
  State<_MealDayBlock> createState() => _MealDayBlockState();
}

class _MealDayBlockState extends State<_MealDayBlock> {
  bool _isExpanded = false;

  double get _totalCalories => widget.entries.fold(0, (sum, e) => sum + e.calories);
  double get _totalProtein => widget.entries.fold(0, (sum, e) => sum + e.proteinG);
  double get _totalCarbs => widget.entries.fold(0, (sum, e) => sum + e.carbsG);
  double get _totalFat => widget.entries.fold(0, (sum, e) => sum + e.fatG);

  /// Reparto calórico por comida cuadrado exactamente al 100 % del objetivo diario.
  double get _estimatedMealTarget {
    final targets = NutritionCalculator.mealCalorieTargets(
      widget.dailyGoalCalories.round(),
    );
    return (targets[widget.mealType] ?? 0).toDouble();
  }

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
    final avatarBg = isDark ? AppColors.darkSurfaceElevated : AppColors.lightProgressTrack;
    final neutralRing = AppDecorations.progressTrack(context);

    final target = _estimatedMealTarget;
    final progress =
        target > 0 ? (_totalCalories / target).clamp(0.0, 1.0) : 0.0;

    return Container(
      decoration: AppDecorations.primaryCard(context),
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
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          target > 0
                              ? '${_totalCalories.round()} / ${target.round()} kcal'
                              : '${_totalCalories.round()} kcal',
                          style: GoogleFonts.plusJakartaSans(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (widget.entries.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            widget.entries.map((e) => e.product.name).join(', '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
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
                        color: AppColors.primary,
                        shape: CircleBorder(
                          side: BorderSide(
                            color: isDark ? const Color(0xFF000000) : AppColors.ink,
                            width: 1.5,
                          ),
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            widget.onAddTap();
                          },
                          child: const Padding(
                            padding: EdgeInsets.all(7.0),
                            child: Icon(
                              Icons.add,
                              size: 20,
                              color: AppColors.ink,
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

          if (widget.entries.isEmpty && widget.onRepeatPrevious != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onPressed: widget.onRepeatPrevious,
                  icon: const Icon(Icons.replay_rounded, size: 16),
                  label: Text(
                    context.tr.repeatPreviousMealTitle,
                    style: const TextStyle(fontSize: 12),
                  ),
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
                    'P ${formatLocaleDecimal(_totalProtein, isEnglish: context.tr.isEnglish)}g · C ${formatLocaleDecimal(_totalCarbs, isEnglish: context.tr.isEnglish)}g · G ${formatLocaleDecimal(_totalFat, isEnglish: context.tr.isEnglish)}g',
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
                  onSaveAsTemplate: () => widget.onSaveEntryAsTemplate(entry),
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
    required this.onSaveAsTemplate,
    required this.onDelete,
  });

  final FoodLogEntry entry;
  final VoidCallback onSaveAsTemplate;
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
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: theme.colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${entry.quantityGrams.round()}g · ${entry.calories.round()} kcal · P ${formatLocaleDecimal(entry.proteinG, isEnglish: context.tr.isEnglish)}g · C ${formatLocaleDecimal(entry.carbsG, isEnglish: context.tr.isEnglish)}g · G ${formatLocaleDecimal(entry.fatG, isEnglish: context.tr.isEnglish)}g',
                  style: GoogleFonts.plusJakartaSans(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          IconButton(
            icon: Icon(
              Icons.bookmark_add_outlined,
              size: 18,
              color: AppDecorations.accentInk(context),
            ),
            tooltip: context.tr.saveToMyMealsAction,
            onPressed: onSaveAsTemplate,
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

class _WeeklyProgressAdjustmentCard extends StatelessWidget {
  const _WeeklyProgressAdjustmentCard({
    required this.suggestion,
    required this.onApply,
    required this.onDismiss,
  });

  final NutritionProgressSuggestion suggestion;
  final VoidCallback onApply;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tr = context.tr;
    final deltaText =
        '${suggestion.calorieDelta > 0 ? '+' : ''}${suggestion.calorieDelta} kcal';
    final rateText =
        '${suggestion.observedKgPerWeek >= 0 ? '+' : ''}${formatLocaleDecimal(suggestion.observedKgPerWeek, decimals: 2, isEnglish: tr.isEnglish)} kg/${tr.isEnglish ? 'wk' : 'sem'}';

    return Container(
      decoration: AppDecorations.primaryCard(context),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: AppDecorations.limePill(context, radius: 10),
                alignment: Alignment.center,
                child: Icon(
                  Icons.insights_rounded,
                  size: 17,
                  color: AppDecorations.onLime(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tr.weeklyAdjustmentTitle,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: AppDecorations.limePill(context, radius: 999),
                child: Text(
                  '$deltaText · $rateText',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: AppDecorations.onLime(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            tr.isEnglish ? suggestion.reasonEn : suggestion.reasonEs,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onDismiss,
                  child: Text(tr.dismissAdjustment),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: onApply,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(tr.applyAdjustment),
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


