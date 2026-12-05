import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/app_number_format.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../home/presentation/controllers/app_controller.dart';

/// Página / Vista de Resumen Semanal de Nutrición
class WeeklyNutritionPage extends ConsumerStatefulWidget {
  const WeeklyNutritionPage({super.key});

  @override
  ConsumerState<WeeklyNutritionPage> createState() =>
      _WeeklyNutritionPageState();
}

class _WeeklyNutritionPageState extends ConsumerState<WeeklyNutritionPage> {
  DateTime _referenceDate = DateTime.now();

  DateTime get _monday {
    final d = _referenceDate;
    return DateTime(
      d.year,
      d.month,
      d.day,
    ).subtract(Duration(days: d.weekday - 1));
  }

  DateTime get _sunday => _monday.add(const Duration(days: 6));

  bool get _isCurrentWeek {
    final now = DateTime.now();
    final thisMonday = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    return _monday.year == thisMonday.year &&
        _monday.month == thisMonday.month &&
        _monday.day == thisMonday.day;
  }

  void _previousWeek() {
    setState(() {
      _referenceDate = _referenceDate.subtract(const Duration(days: 7));
    });
  }

  void _nextWeek() {
    setState(() {
      _referenceDate = _referenceDate.add(const Duration(days: 7));
    });
  }

  void _goToThisWeek() {
    setState(() {
      _referenceDate = DateTime.now();
    });
  }

  String _formatWeekRange() {
    final m = _monday;
    final s = _sunday;
    final monthNames = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];
    if (m.month == s.month) {
      return '${m.day} - ${s.day} ${monthNames[m.month - 1]}';
    }
    return '${m.day} ${monthNames[m.month - 1]} - ${s.day} ${monthNames[s.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final state = ref.watch(trazofitControllerProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final goal = state.nutritionGoal;

    // Calcular datos de los 7 días (Lunes a Domingo)
    final daysData = List.generate(7, (i) {
      final date = _monday.add(Duration(days: i));
      final logs = controller.foodLogsForDay(date);
      final totals = controller.foodTotalsForDay(date);
      return _DayNutritionData(
        date: date,
        dayLetter: ['L', 'M', 'X', 'J', 'V', 'S', 'D'][i],
        dayName: [
          'Lunes',
          'Martes',
          'Miércoles',
          'Jueves',
          'Viernes',
          'Sábado',
          'Domingo',
        ][i],
        hasRecords: logs.isNotEmpty,
        totals: totals,
      );
    });

    final recordedDays = daysData.where((d) => d.hasRecords).toList();
    final double sumCalories = recordedDays.fold(
      0,
      (sum, d) => sum + d.totals.calories,
    );
    final double sumProtein = recordedDays.fold(
      0,
      (sum, d) => sum + d.totals.proteinG,
    );

    // Medias calculadas SOLO sobre días con registros para no distorsionar
    final double avgCalories = recordedDays.isEmpty
        ? 0
        : (sumCalories / recordedDays.length);
    final double avgProtein = recordedDays.isEmpty
        ? 0
        : (sumProtein / recordedDays.length);

    // Días en objetivo (dentro del rango permitido o cercano al objetivo)
    final int daysOnTarget = recordedDays.where((d) {
      final cal = d.totals.calories;
      return cal > 0 && cal <= (goal.calories + 100);
    }).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Resumen Semanal')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            // Selector de semanas
            _WeekSelectorHeader(
              rangeText: _formatWeekRange(),
              isCurrentWeek: _isCurrentWeek,
              onPrevious: _previousWeek,
              onNext: _nextWeek,
              onGoThisWeek: _goToThisWeek,
              isDark: isDark,
            ),
            const SizedBox(height: AppSpacing.lg),

            // Tarjetas de métricas clave
            Row(
              children: [
                Expanded(
                  child: _MetricSummaryCard(
                    title: 'Media calorías',
                    value: '${avgCalories.round()} kcal',
                    subtitle: recordedDays.isEmpty
                        ? 'Sin registros'
                        : 'Sobre ${recordedDays.length} día${recordedDays.length == 1 ? '' : 's'} reg.',
                    icon: Icons.local_fire_department_outlined,
                    color: AppDecorations.tokens(context).protein,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _MetricSummaryCard(
                    title: 'Media proteína',
                    value:
                        '${formatLocaleDecimal(avgProtein, isEnglish: context.tr.isEnglish)} g',
                    subtitle: recordedDays.isEmpty
                        ? 'Sin registros'
                        : 'Objetivo: ${goal.proteinG}g',
                    icon: Icons.fitness_center_outlined,
                    color: AppDecorations.tokens(context).carbs,
                    isDark: isDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            _DaysOnTargetCard(
              daysOnTarget: daysOnTarget,
              recordedCount: recordedDays.length,
              isDark: isDark,
            ),
            const SizedBox(height: AppSpacing.xl),

            // Gráfica de barras de 7 días
            Text(
              'Calorías diarias vs Objetivo',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Línea discontinua: objetivo diario (${goal.calories} kcal)',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.5,
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(12, 24, 16, 16),
              height: 250,
              child: _WeeklyBarChart(
                daysData: daysData,
                targetCalories: goal.calories.toDouble(),
                isDark: isDark,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Desglose día por día
            Text(
              'Detalle diario',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            ...daysData.map(
              (d) => _DayDetailTile(
                data: d,
                goalCalories: goal.calories,
                isDark: isDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayNutritionData {
  _DayNutritionData({
    required this.date,
    required this.dayLetter,
    required this.dayName,
    required this.hasRecords,
    required this.totals,
  });

  final DateTime date;
  final String dayLetter;
  final String dayName;
  final bool hasRecords;
  final FoodMacroTotals totals;
}

class _WeekSelectorHeader extends StatelessWidget {
  const _WeekSelectorHeader({
    required this.rangeText,
    required this.isCurrentWeek,
    required this.onPrevious,
    required this.onNext,
    required this.onGoThisWeek,
    required this.isDark,
  });

  final String rangeText;
  final bool isCurrentWeek;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onGoThisWeek;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          tooltip: 'Semana anterior',
          icon: const Icon(Icons.chevron_left, size: 28),
          onPressed: onPrevious,
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isCurrentWeek
                  ? theme.colorScheme.primary.withValues(alpha: 0.4)
                  : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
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
                Icons.calendar_view_week_rounded,
                size: 16,
                color: isCurrentWeek
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Text(
                rangeText,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: isCurrentWeek
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isCurrentWeek) ...[
              TextButton(
                onPressed: onGoThisWeek,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(40, 32),
                ),
                child: const Text('Actual', style: TextStyle(fontSize: 12)),
              ),
            ],
            IconButton(
              tooltip: 'Semana siguiente',
              icon: const Icon(Icons.chevron_right, size: 28),
              onPressed: onNext,
            ),
          ],
        ),
      ],
    );
  }
}

class _MetricSummaryCard extends StatelessWidget {
  const _MetricSummaryCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.isDark,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _DaysOnTargetCard extends StatelessWidget {
  const _DaysOnTargetCard({
    required this.daysOnTarget,
    required this.recordedCount,
    required this.isDark,
  });

  final int daysOnTarget;
  final int recordedCount;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ratio = recordedCount == 0 ? 0.0 : (daysOnTarget / 7).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppDecorations.tokens(
                        context,
                      ).carbs.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.check_circle_outline,
                      color: AppDecorations.tokens(context).carbs,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Días en objetivo calórico',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ],
              ),
              Text(
                '$daysOnTarget / 7 días',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: theme.colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.5),
              color: AppDecorations.tokens(context).carbs,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            recordedCount == 0
                ? 'No hay registros en esta semana.'
                : '$daysOnTarget de los $recordedCount días registrados cumplieron el objetivo.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

/// Gráfica de barras semanal con fl_chart
class _WeeklyBarChart extends StatelessWidget {
  const _WeeklyBarChart({
    required this.daysData,
    required this.targetCalories,
    required this.isDark,
  });

  final List<_DayNutritionData> daysData;
  final double targetCalories;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final maxCal = daysData.fold<double>(
      targetCalories * 1.25,
      (maxV, d) => max(maxV, d.totals.calories * 1.15),
    );

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: max(500, maxCal),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            tooltipBorderRadius: BorderRadius.circular(8),
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final day = daysData[group.x.toInt()];
              return BarTooltipItem(
                '${day.dayName}\n',
                const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
                children: [
                  TextSpan(
                    text: '${day.totals.calories.round()} kcal\n',
                    style: const TextStyle(
                      color: AppColors.lightTextSecondary,
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                    ),
                  ),
                  TextSpan(
                    text:
                        'P: ${day.totals.proteinG.round()}g · C: ${day.totals.carbsG.round()}g · G: ${day.totals.fatG.round()}g',
                    style: const TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                ],
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 42,
              getTitlesWidget: (val, meta) {
                if (val == 0) return const SizedBox.shrink();
                return Text(
                  '${formatLocaleDecimal(val / 1000, isEnglish: context.tr.isEnglish)}k',
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (val, meta) {
                final index = val.toInt();
                if (index < 0 || index >= daysData.length) {
                  return const SizedBox.shrink();
                }
                final day = daysData[index];
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    day.dayLetter,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      color: day.hasRecords
                          ? (isDark ? Colors.white : Colors.black87)
                          : Colors.grey,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 1000,
          getDrawingHorizontalLine: (value) => FlLine(
            color: isDark ? Colors.white12 : Colors.black12,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(
              y: targetCalories,
              color: AppDecorations.tokens(
                context,
              ).protein.withValues(alpha: 0.8),
              strokeWidth: 1.5,
              dashArray: [6, 4],
              label: HorizontalLineLabel(
                show: true,
                alignment: Alignment.topRight,
                padding: const EdgeInsets.only(right: 6, bottom: 2),
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: AppDecorations.tokens(context).protein,
                ),
                labelResolver: (_) => 'Obj',
              ),
            ),
          ],
        ),
        barGroups: daysData.asMap().entries.map((entry) {
          final i = entry.key;
          final d = entry.value;

          Color barColor;
          if (!d.hasRecords) {
            barColor = isDark
                ? Colors.white10
                : Colors.black.withValues(alpha: 0.06);
          } else if (d.totals.calories > targetCalories + 150) {
            barColor = AppColors.error; // Excede
          } else if (d.totals.calories >= targetCalories - 200) {
            barColor = AppDecorations.tokens(
              context,
            ).carbs; // Objetivo cumplido
          } else {
            barColor = AppDecorations.tokens(context).protein; // Bajo objetivo
          }

          final rodValue = d.hasRecords ? d.totals.calories : 60.0;

          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: rodValue,
                color: barColor,
                width: 18,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(6),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _DayDetailTile extends StatelessWidget {
  const _DayDetailTile({
    required this.data,
    required this.goalCalories,
    required this.isDark,
  });

  final _DayNutritionData data;
  final int goalCalories;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final monthNames = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];
    final dateStr = '${data.date.day} ${monthNames[data.date.month - 1]}';

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: data.hasRecords
                  ? theme.colorScheme.primary.withValues(alpha: 0.12)
                  : theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.4,
                    ),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                data.dayLetter,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  color: data.hasRecords
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${data.dayName}, $dateStr',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                if (data.hasRecords)
                  Text(
                    'P ${data.totals.proteinG.round()}g · C ${data.totals.carbsG.round()}g · G ${data.totals.fatG.round()}g',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  )
                else
                  Text(
                    'Sin registros',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.6,
                      ),
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            data.hasRecords ? '${data.totals.calories.round()} kcal' : '-',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: data.hasRecords
                  ? (data.totals.calories > goalCalories + 150
                        ? AppColors.error
                        : theme.colorScheme.onSurface)
                  : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}
