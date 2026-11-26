import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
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
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      locale: const Locale('es', 'ES'),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  String _formatDateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final difference = target.difference(today).inDays;

    final monthNames = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic'
    ];
    final dayMonth = '${date.day} ${monthNames[date.month - 1]}';

    if (difference == 0) return 'Hoy, $dayMonth';
    if (difference == -1) return 'Ayer, $dayMonth';
    if (difference == 1) return 'Mañana, $dayMonth';

    final weekDays = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
    final weekDay = weekDays[date.weekday - 1];
    return '$weekDay, $dayMonth';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final goal = state.nutritionGoal;
    final totals = controller.foodTotalsForDay(_selectedDate);
    final allDayLogs = controller.foodLogsForDay(_selectedDate);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nutrición'),
        actions: [
          IconButton(
            tooltip: 'Resumen semanal',
            icon: const Icon(Icons.bar_chart_rounded),
            onPressed: () => context.push(AppRoutes.weeklyNutrition),
          ),
          IconButton(
            tooltip: 'Mis Comidas',
            icon: const Icon(Icons.bookmark_border_rounded),
            onPressed: () => context.push(AppRoutes.customMeals),
          ),
          IconButton(
            tooltip: 'Buscar alimentos',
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
            AppSpacing.xxl,
          ),
          children: [
            // 1. Selector de fecha (< Ayer | Hoy | Mañana >)
            _DateSelectorBar(
              formattedDate: _formatDateHeader(_selectedDate),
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
            const SizedBox(height: AppSpacing.xl),

            // 4. Bloques del día: Desayuno, Comida, Merienda, Cena
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Comidas del día',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  '${allDayLogs.length} registro${allDayLogs.length == 1 ? '' : 's'}',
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          AddMealBottomSheet.show(
            context,
            mealType: _suggestedMealTypeForCurrentTime(),
            date: _selectedDate,
            onAdded: () => setState(() {}),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Añadir alimento'),
      ),
    );
  }

  MealType _suggestedMealTypeForCurrentTime() {
    final hour = DateTime.now().hour;
    if (hour < 12) return MealType.breakfast;
    if (hour < 16) return MealType.lunch;
    if (hour < 20) return MealType.snacks;
    return MealType.dinner;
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
          tooltip: 'Día anterior',
          icon: const Icon(Icons.chevron_left, size: 28),
          onPressed: onPrevious,
        ),
        InkWell(
          onTap: onPickDate,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E2230) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isToday
                    ? theme.colorScheme.primary.withOpacity(0.35)
                    : theme.colorScheme.outlineVariant.withOpacity(0.5),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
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
                child: const Text('Hoy', style: TextStyle(fontSize: 12)),
              ),
            ],
            IconButton(
              tooltip: 'Día siguiente',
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
    final remainingKcal = max<double>(0, goal.calories - totals.calories);
    final progress = goal.calories <= 0
        ? 0.0
        : (totals.calories / goal.calories).clamp(0.0, 1.0);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2230) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withOpacity(0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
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
                          decoration: const BoxDecoration(
                            color: Color(0xFF6366F1),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Consumidas',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '${totals.calories.round()}',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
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
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Objetivo: ${goal.calories.round()} kcal',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              // Columna derecha: Anillo circular estilo My Diary
              SizedBox(
                width: 104,
                height: 104,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Anillo de fondo
                    SizedBox(
                      width: 104,
                      height: 104,
                      child: CircularProgressIndicator(
                        value: 1.0,
                        strokeWidth: 9,
                        color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
                      ),
                    ),
                    // Anillo de progreso
                    SizedBox(
                      width: 104,
                      height: 104,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 9,
                        strokeCap: StrokeCap.round,
                        color: totals.calories > goal.calories
                            ? const Color(0xFFEF4444)
                            : const Color(0xFF6366F1),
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
                                ? const Color(0xFFEF4444)
                                : theme.colorScheme.onSurface,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          totals.calories > goal.calories
                              ? 'de más'
                              : 'kcal rest.',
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
            color: theme.colorScheme.outlineVariant.withOpacity(0.3),
            height: 1,
          ),
          const SizedBox(height: AppSpacing.md),

          // 3 Barras horizontales: Proteína, Carbos, Grasas
          _MacroProgressBar(
            label: 'Proteína',
            consumed: totals.proteinG,
            target: goal.proteinG.toDouble(),
            color: const Color(0xFF6366F1),
          ),
          const SizedBox(height: AppSpacing.sm),
          _MacroProgressBar(
            label: 'Carbos',
            consumed: totals.carbsG,
            target: goal.carbsG.toDouble(),
            color: const Color(0xFFF59E0B),
          ),
          const SizedBox(height: AppSpacing.sm),
          _MacroProgressBar(
            label: 'Grasas',
            consumed: totals.fatG,
            target: goal.fatG.toDouble(),
            color: const Color(0xFF10B981),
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
  });

  final String label;
  final double consumed;
  final double target;
  final Color color;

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
              '${consumed.round()}g / ${target.round()}g · ${remaining.round()}g rest.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            backgroundColor: theme.colorScheme.surfaceVariant.withOpacity(0.5),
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
            label: 'Resumen semanal',
            onTap: () => context.push(AppRoutes.weeklyNutrition),
          ),
          const SizedBox(width: 8),
          _ActionPill(
            icon: Icons.qr_code_scanner,
            label: 'Escanear',
            onTap: () => context.push(AppRoutes.foodScanner),
          ),
          const SizedBox(width: 8),
          _ActionPill(
            icon: Icons.search,
            label: 'Buscar',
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
            label: 'Registro rápido',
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
            label: 'Mis Comidas',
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

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E2230) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withOpacity(0.5),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.2 : 0.03),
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

/// Bloque de Comida del Día (Desayuno, Comida, Merienda, Cena)
class _MealDayBlock extends StatelessWidget {
  const _MealDayBlock({
    required this.mealType,
    required this.entries,
    required this.date,
    required this.onAddTap,
    required this.onDeleteEntry,
  });

  final MealType mealType;
  final List<FoodLogEntry> entries;
  final DateTime date;
  final VoidCallback onAddTap;
  final ValueChanged<FoodLogEntry> onDeleteEntry;

  double get _totalCalories => entries.fold(0, (sum, e) => sum + e.calories);
  double get _totalProtein => entries.fold(0, (sum, e) => sum + e.proteinG);
  double get _totalCarbs => entries.fold(0, (sum, e) => sum + e.carbsG);
  double get _totalFat => entries.fold(0, (sum, e) => sum + e.fatG);

  (IconData, Color) get _mealVisuals {
    return switch (mealType) {
      MealType.breakfast => (Icons.wb_sunny_outlined, const Color(0xFFF59E0B)),
      MealType.lunch => (Icons.restaurant, const Color(0xFF3B82F6)),
      MealType.snacks => (Icons.bakery_dining_outlined, const Color(0xFFEC4899)),
      MealType.dinner => (Icons.nights_stay_outlined, const Color(0xFF8B5CF6)),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final (icon, color) = _mealVisuals;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2230) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withOpacity(0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.25 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header del bloque de comida
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mealType.label,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (entries.isNotEmpty)
                        Text(
                          '${_totalCalories.round()} kcal · P ${_totalProtein.toStringAsFixed(1)}g · C ${_totalCarbs.toStringAsFixed(1)}g · G ${_totalFat.toStringAsFixed(1)}g',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        )
                      else
                        Text(
                          '0 kcal',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Añadir a ${mealType.label}',
                  icon: const Icon(Icons.add, size: 20),
                  onPressed: onAddTap,
                ),
              ],
            ),
          ),

          // Lista de alimentos del bloque
          if (entries.isNotEmpty) ...[
            Divider(
              color: theme.colorScheme.outlineVariant.withOpacity(0.3),
              height: 1,
            ),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              itemCount: entries.length,
              separatorBuilder: (_, __) => Divider(
                color: theme.colorScheme.outlineVariant.withOpacity(0.2),
                height: 1,
              ),
              itemBuilder: (context, index) {
                final entry = entries[index];
                return _MealItemTile(
                  entry: entry,
                  onDelete: () => onDeleteEntry(entry),
                );
              },
            ),
          ] else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: InkWell(
                onTap: onAddTap,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceVariant.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant.withOpacity(0.3),
                      style: BorderStyle.solid,
                    ),
                  ),
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.add_circle_outline,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Añadir a ${mealType.label}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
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
              color: theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
            ),
            tooltip: 'Eliminar',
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
          errorBuilder: (_, __, ___) => _defaultThumb(context),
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
        color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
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
