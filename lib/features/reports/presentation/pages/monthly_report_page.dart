import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/app_number_format.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../core/reports/monthly_report_logic.dart';
import '../../../../core/widgets/muscle_map_widget.dart';
import '../../../home/presentation/controllers/app_controller.dart';

/// Full-screen Hevy-style monthly report combining training KPIs, yearly trend,
/// monthly calendar, PRs, top exercises, anatomical muscle map, nutrition & body weight.
class MonthlyReportPage extends ConsumerStatefulWidget {
  const MonthlyReportPage({super.key, this.initialMonth, this.onImageShared});

  final DateTime? initialMonth;
  final void Function(Uint8List bytes)? onImageShared;

  @override
  ConsumerState<MonthlyReportPage> createState() => _MonthlyReportPageState();
}

class _MonthlyReportPageState extends ConsumerState<MonthlyReportPage> {
  final _shareKey = GlobalKey();
  late DateTime _selectedMonth;
  MonthlyReportTrendMetric _trendMetric = MonthlyReportTrendMetric.workouts;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialMonth ?? defaultMonthlyReportMonth();
    _selectedMonth = DateTime(initial.year, initial.month, 1);
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }

  String _monthTitle(AppTranslations tr, DateTime month) {
    return '${_capitalize(tr.fullMonthName(month.month))} ${month.year}';
  }

  Future<void> _shareReport(
    MonthlyReportData report,
    AppTranslations tr,
  ) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final summaryText = _buildShareSummaryText(report, tr);
    try {
      final boundary =
          _shareKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final bytes = byteData.buffer.asUint8List();
          widget.onImageShared?.call(bytes);
          final dir = await getTemporaryDirectory();
          final file = File(
            '${dir.path}/trazofit_monthly_report_${report.monthKey}.png',
          );
          await file.writeAsBytes(bytes);
          try {
            await Share.shareXFiles([XFile(file.path)], text: summaryText);
            return;
          } on MissingPluginException {
            // Fall back to clipboard/snack in test or headless hosts.
          }
        }
      }
      await Clipboard.setData(ClipboardData(text: summaryText));
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr.workoutSummaryCopied)));
      }
    } catch (_) {
      try {
        await Clipboard.setData(ClipboardData(text: summaryText));
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(tr.workoutSummaryCopied)));
        }
      } catch (_) {}
    } finally {
      if (mounted) {
        setState(() => _sharing = false);
      }
    }
  }

  String _buildShareSummaryText(MonthlyReportData report, AppTranslations tr) {
    final title = _monthTitle(tr, report.month);
    final buffer = StringBuffer()
      ..writeln('TRAZOFIT · ${tr.monthlyReportTitle} ($title)')
      ..writeln(
        '• ${tr.workoutsMetricLabel}: ${report.workoutsCount} · ${_formatDurationLabel(report.totalDuration)} · ${report.totalVolumeKg.round()} kg · ${report.effectiveSetsCount} ${tr.effectiveSetsMetricLabel.toLowerCase()}',
      );
    if (report.personalRecords.isNotEmpty) {
      buffer.writeln('• PRs: ${report.personalRecords.length}');
    }
    if (report.nutritionAndWeight.hasNutrition) {
      buffer.writeln(
        '• ${tr.avgDailyCaloriesLabel}: ${report.nutritionAndWeight.avgDailyCalories!.round()} kcal · ${report.nutritionAndWeight.avgDailyProteinG!.round()} g prot',
      );
    }
    if (report.nutritionAndWeight.hasWeight) {
      buffer.writeln(
        '• ${tr.bodyWeightTrendLabel}: ${formatWeightKg(report.nutritionAndWeight.endWeightKg!, isEnglish: tr.isEnglish, decimals: 2, trimWhole: false)}',
      );
    }
    return buffer.toString().trim();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
    final tr = ref.watch(appTranslationsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final languageCode =
        state.profile?.exerciseLanguage.code ?? state.deviceLanguage.code;

    final availableMonths = availableMonthlyReportMonths(
      completedSessions: state.completedSessions,
      foodLogs: state.foodLogs,
      bodyMetrics: state.bodyMetrics,
    );
    final report = calculateMonthlyReport(
      targetMonth: _selectedMonth,
      completedSessions: state.completedSessions,
      exercises: state.exercises,
      foodLogs: state.foodLogs,
      bodyMetrics: state.bodyMetrics,
      languageCode: languageCode,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          tr.monthlyReportTitle,
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w900),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: TextButton.icon(
              onPressed: _sharing ? null : () => _shareReport(report, tr),
              icon: _sharing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.share_rounded, size: 18),
              label: Text(tr.shareReportAction),
            ),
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
            _MonthSwitcherBar(
              selectedMonth: _selectedMonth,
              availableMonths: availableMonths,
              labelBuilder: (m) => _monthTitle(tr, m),
              onChanged: (next) => setState(() {
                _selectedMonth = DateTime(next.year, next.month, 1);
              }),
            ),
            const SizedBox(height: AppSpacing.md),

            // Shareable KPI overview card captured via RepaintBoundary
            RepaintBoundary(
              key: _shareKey,
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: AppDecorations.primaryCard(
                  context,
                  color: isDark
                      ? AppColors.darkSurface
                      : AppColors.lightSurface,
                  radius: 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: AppDecorations.limePill(
                            context,
                            radius: 8,
                          ),
                          child: Text(
                            _monthTitle(tr, report.month).toUpperCase(),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: AppDecorations.onLime(context),
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          tr.monthlyComparisonPrevLabel,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: AppSpacing.sm,
                      crossAxisSpacing: AppSpacing.sm,
                      childAspectRatio: 1.55,
                      children: [
                        _ReportKpiTile(
                          label: tr.workoutsMetricLabel,
                          value: '${report.workoutsCount}',
                          deltaText: _signedInt(report.workoutsDelta),
                          positive: report.workoutsDelta > 0,
                          negative: report.workoutsDelta < 0,
                        ),
                        _ReportKpiTile(
                          label: tr.durationMetricLabel,
                          value: _formatDurationLabel(report.totalDuration),
                          deltaText: _signedDuration(report.durationDelta),
                          positive: report.durationDelta.inMinutes > 0,
                          negative: report.durationDelta.inMinutes < 0,
                        ),
                        _ReportKpiTile(
                          label: tr.volumeMetricLabel,
                          value: _formatVolumeKg(
                            report.totalVolumeKg,
                            isEnglish: tr.isEnglish,
                          ),
                          deltaText: _signedVolume(
                            report.volumeDeltaKg,
                            isEnglish: tr.isEnglish,
                          ),
                          positive: report.volumeDeltaKg > 0,
                          negative: report.volumeDeltaKg < 0,
                        ),
                        _ReportKpiTile(
                          label: tr.effectiveSetsMetricLabel,
                          value: '${report.effectiveSetsCount}',
                          deltaText: _signedInt(report.effectiveSetsDelta),
                          positive: report.effectiveSetsDelta > 0,
                          negative: report.effectiveSetsDelta < 0,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            if (!report.hasAnyActivity)
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: AppDecorations.primaryCard(context),
                child: Column(
                  children: [
                    const Icon(Icons.insights_outlined, size: 36),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      tr.monthlyReportEmptyTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tr.monthlyReportEmptyBody,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              // Yearly series bar chart (E-D / J-D) with metric selector
              _YearlyTrendCard(
                series: report.yearlySeries,
                selectedMonth: report.month.month,
                selectedMetric: _trendMetric,
                onMetricChanged: (m) => setState(() => _trendMetric = m),
              ),
              const SizedBox(height: AppSpacing.md),

              // Training calendar & consecutive streak
              _MonthlyCalendarCard(
                report: report,
                monthTitle: _monthTitle(tr, report.month),
              ),
              const SizedBox(height: AppSpacing.md),

              // Nutrition & Body weight summary
              _MonthlyNutritionBodyCard(summary: report.nutritionAndWeight),
              const SizedBox(height: AppSpacing.md),

              // Anatomical muscle heatmap + per-muscle breakdown
              _MonthlyMuscleSectionCard(report: report),
              const SizedBox(height: AppSpacing.md),

              // PRs of the month
              _MonthlyPrsCard(records: report.personalRecords),
              const SizedBox(height: AppSpacing.md),

              // Top exercises
              if (report.topExercises.isNotEmpty)
                _TopExercisesCard(exercises: report.topExercises),
            ],
          ],
        ),
      ),
    );
  }
}

class _MonthSwitcherBar extends StatelessWidget {
  const _MonthSwitcherBar({
    required this.selectedMonth,
    required this.availableMonths,
    required this.labelBuilder,
    required this.onChanged,
  });

  final DateTime selectedMonth;
  final List<DateTime> availableMonths;
  final String Function(DateTime) labelBuilder;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final prevMonth = DateTime(selectedMonth.year, selectedMonth.month - 1, 1);
    final nextMonth = DateTime(selectedMonth.year, selectedMonth.month + 1, 1);
    final now = DateTime.now();
    final maxAllowed = DateTime(now.year, now.month, 1);
    final canGoNext = !nextMonth.isAfter(maxAllowed);
    final orderedMonths = [...availableMonths]..sort(compareReportMonthsDesc);
    final activeDropdownMonth = orderedMonths
        .where(
          (m) => m.year == selectedMonth.year && m.month == selectedMonth.month,
        )
        .firstOrNull;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: AppDecorations.subtleBox(
        context,
        color: AppDecorations.progressTrack(context),
        radius: 14,
      ),
      child: Row(
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => onChanged(prevMonth),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: PopupMenuButton<DateTime>(
              initialValue: activeDropdownMonth,
              onSelected: onChanged,
              itemBuilder: (_) => orderedMonths
                  .map(
                    (m) => PopupMenuItem<DateTime>(
                      value: m,
                      child: Text(labelBuilder(m)),
                    ),
                  )
                  .toList(),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      labelBuilder(selectedMonth),
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_drop_down_rounded, size: 20),
                ],
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: canGoNext ? () => onChanged(nextMonth) : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _ReportKpiTile extends StatelessWidget {
  const _ReportKpiTile({
    required this.label,
    required this.value,
    required this.deltaText,
    required this.positive,
    required this.negative,
  });

  final String label;
  final String value;
  final String deltaText;
  final bool positive;
  final bool negative;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final badgeBg = positive
        ? AppColors.dataLime
        : (negative
              ? AppDecorations.destructiveInk(
                  context,
                ).withValues(alpha: isDark ? 0.18 : 0.12)
              : AppDecorations.progressTrack(context));
    final badgeText = positive
        ? AppColors.ink
        : (negative
              ? AppDecorations.destructiveInk(context)
              : theme.colorScheme.onSurfaceVariant);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isDark
                        ? AppColors.darkBorder
                        : AppColors.lightBorder,
                  ),
                ),
                child: Text(
                  deltaText,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: badgeText,
                    fontFeatures: const [FontFeature.tabularFigures()],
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

class _YearlyTrendCard extends StatelessWidget {
  const _YearlyTrendCard({
    required this.series,
    required this.selectedMonth,
    required this.selectedMetric,
    required this.onMetricChanged,
  });

  final List<MonthlyTrendPoint> series;
  final int selectedMonth;
  final MonthlyReportTrendMetric selectedMetric;
  final ValueChanged<MonthlyReportTrendMetric> onMetricChanged;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);
    final maxY = series.fold<double>(
      1,
      (curr, item) => max(curr, item.valueFor(selectedMetric)),
    );
    final selectedPoint = series.cast<MonthlyTrendPoint?>().firstWhere(
      (point) => point?.month.month == selectedMonth,
      orElse: () => null,
    );
    final hasMetricData = series.any(
      (point) => point.valueFor(selectedMetric) > 0,
    );
    final selectedValue = selectedPoint?.valueFor(selectedMetric) ?? 0;
    final selectedValueLabel = selectedMetric == MonthlyReportTrendMetric.volume
        ? formatVolumeCompact(selectedValue, isEnglish: tr.isEnglish)
        : selectedMetric == MonthlyReportTrendMetric.duration
        ? _formatDurationLabel(Duration(minutes: selectedValue.round()))
        : '${selectedValue.round()} ${tr.workoutsMetricLabel.toLowerCase()}';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppDecorations.primaryCard(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr.yearlyTrendTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _MetricChoice(
                label: tr.workoutsMetricLabel,
                selected: selectedMetric == MonthlyReportTrendMetric.workouts,
                onTap: () => onMetricChanged(MonthlyReportTrendMetric.workouts),
              ),
              _MetricChoice(
                label: tr.durationMetricLabel,
                selected: selectedMetric == MonthlyReportTrendMetric.duration,
                onTap: () => onMetricChanged(MonthlyReportTrendMetric.duration),
              ),
              _MetricChoice(
                label: tr.volumeMetricLabel,
                selected: selectedMetric == MonthlyReportTrendMetric.volume,
                onTap: () => onMetricChanged(MonthlyReportTrendMetric.volume),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (!hasMetricData)
            Container(
              key: const ValueKey('monthly_trend_empty'),
              height: 150,
              alignment: Alignment.center,
              child: Text(
                tr.isEnglish
                    ? 'No data for this metric in the selected year.'
                    : 'No hay datos de esta métrica en el año seleccionado.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else ...[
            Container(
              key: const ValueKey('monthly_trend_selected_value'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: AppDecorations.subtleBox(
                context,
                color: theme.colorScheme.surfaceContainerLow,
                radius: 8,
              ),
              child: Text(
                '${_capitalizeMonthName(tr.fullMonthName(selectedMonth))} · $selectedValueLabel',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 150,
              child: BarChart(
                BarChartData(
                  maxY: maxY * 1.18,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= 12) {
                            return const SizedBox.shrink();
                          }
                          final isSelected = (idx + 1) == selectedMonth;
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              tr.shortMonthInitial(idx + 1),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.w900
                                    : FontWeight.w600,
                                color: isSelected
                                    ? AppDecorations.accentInk(context)
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: List.generate(series.length, (i) {
                    final point = series[i];
                    final isSelected = point.month.month == selectedMonth;
                    return BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: point.valueFor(selectedMetric),
                          width: 14,
                          borderRadius: BorderRadius.circular(5),
                          color: isSelected
                              ? AppDecorations.accentInk(context)
                              : theme.colorScheme.primary.withValues(
                                  alpha: .38,
                                ),
                          borderSide: isSelected
                              ? BorderSide(
                                  color: AppDecorations.accentInk(context),
                                  width: 1,
                                )
                              : BorderSide.none,
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricChoice extends StatelessWidget {
  const _MetricChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      showCheckmark: false,
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

class _MonthlyCalendarCard extends StatelessWidget {
  const _MonthlyCalendarCard({required this.report, required this.monthTitle});

  final MonthlyReportData report;
  final String monthTitle;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final weekdays = tr.isEnglish
        ? const ['M', 'T', 'W', 'T', 'F', 'S', 'S']
        : const ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
    final leadingBlanks = report.firstWeekdayOffset - 1;
    final totalCells = leadingBlanks + report.daysInMonth;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppDecorations.primaryCard(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr.trainingCalendarTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.dataLime,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  tr.bestStreakDaysLabel(report.longestStreakDays),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$monthTitle · ${tr.trainedDaysSummary(report.trainedDays.length)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: weekdays
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalCells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 5,
              crossAxisSpacing: 5,
            ),
            itemBuilder: (_, index) {
              if (index < leadingBlanks) {
                return const SizedBox.shrink();
              }
              final day = index - leadingBlanks + 1;
              final trained = report.trainedDays.contains(day);
              return Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: trained
                      ? AppColors.dataLime
                      : (isDark
                            ? AppColors.darkSurfaceElevated
                            : AppColors.lightProgressTrack),
                  borderRadius: BorderRadius.circular(8),
                  border: trained
                      ? Border.all(color: AppColors.ink, width: 1.5)
                      : null,
                ),
                child: Text(
                  '$day',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: trained ? FontWeight.w900 : FontWeight.w600,
                    color: trained
                        ? AppColors.ink
                        : theme.colorScheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MonthlyNutritionBodyCard extends StatelessWidget {
  const _MonthlyNutritionBodyCard({required this.summary});

  final MonthlyNutritionBodySummary summary;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppDecorations.primaryCard(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr.monthlyNutritionBodyTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (!summary.hasNutrition && !summary.hasWeight)
            Text(
              tr.noMonthlyNutritionBodyHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else
            Column(
              children: [
                if (summary.hasNutrition)
                  Row(
                    children: [
                      Expanded(
                        child: _CompactStatBox(
                          label: tr.avgDailyCaloriesLabel,
                          value: '${summary.avgDailyCalories!.round()} kcal',
                          delta: summary.caloriesDelta != null
                              ? '${summary.caloriesDelta! >= 0 ? '+' : ''}${summary.caloriesDelta!.round()}'
                              : null,
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _CompactStatBox(
                          label: tr.avgDailyProteinLabel,
                          value: '${summary.avgDailyProteinG!.round()} g',
                          delta: summary.proteinDeltaG != null
                              ? '${summary.proteinDeltaG! >= 0 ? '+' : ''}${summary.proteinDeltaG!.round()}g'
                              : null,
                          isDark: isDark,
                        ),
                      ),
                    ],
                  ),
                if (summary.hasNutrition && summary.hasWeight)
                  const SizedBox(height: AppSpacing.sm),
                if (summary.hasWeight)
                  _CompactStatBox(
                    label: tr.bodyWeightTrendLabel,
                    value:
                        summary.startWeightKg != null &&
                            summary.endWeightKg != null &&
                            summary.startWeightKg != summary.endWeightKg
                        ? '${formatLocaleDecimal(summary.startWeightKg!, decimals: 2, isEnglish: tr.isEnglish)} → ${formatWeightKg(summary.endWeightKg!, isEnglish: tr.isEnglish, decimals: 2, trimWhole: false)}'
                        : formatWeightKg(
                            summary.endWeightKg!,
                            isEnglish: tr.isEnglish,
                            decimals: 2,
                            trimWhole: false,
                          ),
                    delta: summary.weightDeltaKg != null
                        ? '${summary.weightDeltaKg! >= 0 ? '+' : ''}${formatWeightKg(summary.weightDeltaKg!, isEnglish: tr.isEnglish, decimals: 2, trimWhole: false)}'
                        : null,
                    isDark: isDark,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _CompactStatBox extends StatelessWidget {
  const _CompactStatBox({
    required this.label,
    required this.value,
    this.delta,
    required this.isDark,
  });

  final String label;
  final String value;
  final String? delta;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: AppDecorations.subtleBox(
        context,
        color: isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurface,
        radius: 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (delta != null)
                Text(
                  delta!,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    color: AppDecorations.accentInk(context),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MonthlyMuscleSectionCard extends StatelessWidget {
  const _MonthlyMuscleSectionCard({required this.report});

  final MonthlyReportData report;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppDecorations.primaryCard(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr.muscleBreakdownTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          MuscleMapWidget(
            heatmapLevels: report.muscleHeatmapLevels,
            height: 210,
            showLegend: true,
          ),
          if (report.muscleBreakdown.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            ...report.muscleBreakdown.take(5).map((item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          item.group.label,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                        Text(
                          '${item.effectiveSetsCount} ${tr.effectiveSetsMetricLabel.toLowerCase()}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: item.share.clamp(0.05, 1.0),
                        minHeight: 8,
                        backgroundColor: AppDecorations.progressTrack(context),
                        color: AppDecorations.accentInk(context),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _MonthlyPrsCard extends StatelessWidget {
  const _MonthlyPrsCard({required this.records});

  final List<MonthlyPrEntry> records;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppDecorations.primaryCard(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr.monthlyPrsTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (records.isEmpty)
            Text(
              tr.noMonthlyPrsHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else
            ...records.take(6).map((entry) {
              final pr = entry.record;
              final categoryLabel = pr.type.trim().isNotEmpty
                  ? pr.type
                  : (tr.isEnglish ? 'Record' : 'Récord');
              final valueLabel = pr.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.dataLime,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.emoji_events_rounded,
                        size: 16,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pr.exerciseName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '$categoryLabel · ${entry.routineName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      valueLabel,
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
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
  }
}

class _TopExercisesCard extends StatelessWidget {
  const _TopExercisesCard({required this.exercises});

  final List<MonthlyTopExercise> exercises;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppDecorations.primaryCard(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr.topExercisesTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...exercises.take(5).toList().asMap().entries.map((item) {
            final idx = item.key + 1;
            final ex = item.value;
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                radius: 14,
                backgroundColor: AppDecorations.accentInk(context),
                foregroundColor: AppDecorations.onLime(context),
                child: Text(
                  '$idx',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
              title: Text(
                ex.exerciseName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                '${tr.exerciseTimesLabel(ex.sessionsCount)} · ${ex.effectiveSetsCount} ${tr.effectiveSetsMetricLabel.toLowerCase()}',
              ),
              trailing: Text(
                '${ex.volumeKg.round()} kg',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            );
          }),
        ],
      ),
    );
  }
}

String _signedInt(int value) {
  if (value > 0) return '+$value';
  return '$value';
}

String _capitalizeMonthName(String value) {
  if (value.isEmpty) return value;
  return value[0].toUpperCase() + value.substring(1);
}

String _formatDurationLabel(Duration duration) {
  final totalMinutes = max(0, duration.inMinutes);
  final hours = totalMinutes ~/ 60;
  final mins = totalMinutes % 60;
  if (hours == 0) return '${mins}m';
  return '${hours}h ${mins}m';
}

String _signedDuration(Duration delta) {
  final mins = delta.inMinutes;
  if (mins == 0) return '0m';
  final sign = mins > 0 ? '+' : '-';
  return '$sign${_formatDurationLabel(Duration(minutes: mins.abs()))}';
}

String _formatVolumeKg(double kg, {bool isEnglish = false}) {
  return formatVolumeCompact(kg, isEnglish: isEnglish);
}

String _signedVolume(double kg, {bool isEnglish = false}) {
  if (kg.round() == 0) return '0 kg';
  final sign = kg > 0 ? '+' : '-';
  final absKg = kg.abs();
  if (absKg >= 1000) {
    final val = formatLocaleDecimal(
      absKg / 1000,
      decimals: 1,
      isEnglish: isEnglish,
    );
    return '$sign${val}k';
  }
  return '$sign${absKg.round()}';
}
