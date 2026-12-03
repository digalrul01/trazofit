import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/app_number_format.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../core/reports/monthly_report_logic.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../reports/presentation/pages/monthly_report_page.dart';
import '../controllers/app_controller.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  String _formatTodayDate(AppTranslations tr) {
    final now = DateTime.now();
    final weekDaysEs = [
      'Lunes',
      'Martes',
      'Miércoles',
      'Jueves',
      'Viernes',
      'Sábado',
      'Domingo',
    ];
    final weekDaysEn = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final monthNamesEs = [
      'enero',
      'febrero',
      'marzo',
      'abril',
      'mayo',
      'junio',
      'julio',
      'agosto',
      'septiembre',
      'octubre',
      'noviembre',
      'diciembre',
    ];
    final monthNamesEn = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    final weekDays = tr.isEnglish ? weekDaysEn : weekDaysEs;
    final months = tr.isEnglish ? monthNamesEn : monthNamesEs;

    final weekDay = weekDays[now.weekday - 1];
    final month = months[now.month - 1];
    return tr.isEnglish
        ? '$weekDay, $month ${now.day}'
        : '$weekDay, ${now.day} de $month';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trazofitControllerProvider);
    final tr = ref.watch(appTranslationsProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final dismissedReports = ref.watch(dismissedMonthlyReportsProvider);
    final popupReport = resolveHomeMonthlyReportPopup(
      completedSessions: state.completedSessions,
      exercises: state.exercises,
      foodLogs: state.foodLogs,
      bodyMetrics: state.bodyMetrics,
      dismissedMonthKeys: dismissedReports,
      languageCode:
          state.profile?.exerciseLanguage.code ?? state.deviceLanguage.code,
    );
    final profile = state.profile;
    final nextRoutine = state.routines.isNotEmpty ? state.routines.first : null;
    final todayTotals = controller.foodTotalsForDay(DateTime.now());
    final theme = Theme.of(context);

    final sortedMetrics = [...state.bodyMetrics]
      ..removeWhere((m) => m.weightKg <= 0)
      ..sort((a, b) => b.day.compareTo(a.day));
    final latestWeight = sortedMetrics.isNotEmpty
        ? sortedMetrics.first.weightKg
        : (profile != null && profile.weightKg > 0 ? profile.weightKg : null);
    final weightBadge = () {
      if (sortedMetrics.length >= 2) {
        final delta = sortedMetrics.first.weightKg - sortedMetrics[1].weightKg;
        final sign = delta > 0 ? '+' : '';
        final deltaStr = formatLocaleDecimal(
          delta,
          decimals: 1,
          isEnglish: tr.isEnglish,
        );
        return '$sign$deltaStr kg';
      }
      return tr.isEnglish ? 'Log' : 'Registrar';
    }();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          tr.appTitle.toUpperCase(),
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
          ),
        ),
        actions: [
          IconButton(
            tooltip: tr.tooltipExercises,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => context.push(AppRoutes.exercises),
            icon: Icon(AppIcons.exercises, color: theme.colorScheme.onSurface),
          ),
          IconButton(
            tooltip: tr.tooltipProfile,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => context.go(AppRoutes.profile),
            icon: Icon(AppIcons.profile, color: theme.colorScheme.onSurface),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            120, // Espacio inferior generoso para la barra flotante
          ),
          children: [
            // 1. Cabecera limpia y compacta
            _HomeHeader(
              displayName:
                  profile?.displayName ?? (tr.isEnglish ? 'Athlete' : 'Atleta'),
              formattedDate: _formatTodayDate(tr),
              guidanceText: profile != null
                  ? tr.fitnessGoalGuidance(profile.goal)
                  : tr.defaultGuidance,
            ),
            const SizedBox(height: AppSpacing.lg),

            // 2b. Pop-up neobrutalista de informe mensual disponible
            if (popupReport != null) ...[
              _MonthlyReportPopupCard(
                report: popupReport,
                onView: () {
                  final router = GoRouter.maybeOf(context);
                  if (router != null) {
                    router.push(
                      AppRoutes.monthlyReport,
                      extra: {'month': popupReport.month},
                    );
                  } else {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            MonthlyReportPage(initialMonth: popupReport.month),
                      ),
                    );
                  }
                },
                onDismiss: () => ref
                    .read(dismissedMonthlyReportsProvider.notifier)
                    .dismiss(popupReport.monthKey),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],

            // 3. Un único resumen del día: calorías y acción principal.
            _HomeHeroCard(
              todayCalories: todayTotals.calories,
              targetCalories: state.nutritionGoal.calories,
              todayProtein: todayTotals.proteinG,
              targetProtein: state.nutritionGoal.proteinG,
              todayWaterMl: controller.waterForDay(DateTime.now()),
              targetWaterMl: state.nutritionGoal.waterMl,
              weeklyWorkouts: state.weeklyWorkouts,
              targetWorkouts: profile?.trainingDaysPerWeek ?? 4,
              tr: tr,
              actionTitle: state.activeSession != null
                  ? tr.resumeWorkout
                  : nextRoutine?.name ?? tr.createRoutine,
              actionSubtitle: state.activeSession != null
                  ? tr.isEnglish
                        ? 'Continue your session'
                        : 'Continúa tu sesión'
                  : nextRoutine != null
                  ? tr.quickStart
                  : tr.createRoutine,
              onAction: () async {
                if (state.activeSession != null) {
                  context.push(AppRoutes.activeWorkout);
                } else if (nextRoutine != null) {
                  final session = await controller.startWorkout(nextRoutine.id);
                  if (context.mounted && session != null) {
                    context.push(AppRoutes.activeWorkout);
                  }
                } else {
                  context.go(AppRoutes.routines);
                }
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            _HomeQuickAccessRow(
              weight: latestWeight,
              weightStatus: weightBadge,
              tr: tr,
              onNutritionTap: () => context.go(AppRoutes.nutrition),
              onWeightTap: () => context.push(AppRoutes.history),
              onWeekTap: () => context.push(AppRoutes.history),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cabecera limpia con avatar, saludo y fecha
class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.displayName,
    required this.formattedDate,
    required this.guidanceText,
  });

  final String displayName;
  final String formattedDate;
  final String guidanceText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            const PepeMark(size: 48),
            Positioned(
              right: -3,
              bottom: -2,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppDecorations.tokens(context).border,
                    width: 1,
                  ),
                ),
                child: const TrazoMark(size: 16),
              ),
            ),
          ],
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hola, $displayName',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  letterSpacing: -0.3,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppDecorations.tokens(context).border,
                        width: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      formattedDate,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HomeHeroCard extends StatelessWidget {
  const _HomeHeroCard({
    required this.todayCalories,
    required this.targetCalories,
    required this.todayProtein,
    required this.targetProtein,
    required this.todayWaterMl,
    required this.targetWaterMl,
    required this.weeklyWorkouts,
    required this.targetWorkouts,
    required this.actionTitle,
    required this.actionSubtitle,
    required this.onAction,
    required this.tr,
  });

  final double todayCalories;
  final int targetCalories;
  final double todayProtein;
  final int targetProtein;
  final int todayWaterMl;
  final int targetWaterMl;
  final int weeklyWorkouts;
  final int targetWorkouts;
  final String actionTitle;
  final String actionSubtitle;
  final VoidCallback onAction;
  final AppTranslations tr;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOverTarget = todayCalories > targetCalories;
    final remainingKcal = isOverTarget
        ? todayCalories - targetCalories
        : targetCalories - todayCalories;
    return Container(
      key: const ValueKey('home_daily_summary'),
      decoration: AppDecorations.primaryCard(context),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr.isEnglish ? 'Today' : 'Hoy',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${remainingKcal.round()}',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(
                    isOverTarget
                        ? (tr.isEnglish
                              ? 'kcal over target'
                              : 'kcal sobre el objetivo')
                        : (tr.isEnglish ? 'kcal remaining' : 'kcal restantes'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _HomeProgressMetric(
            label: tr.protein,
            value:
                '${formatLocaleDecimal(todayProtein, decimals: 0, isEnglish: tr.isEnglish)} / ${formatLocaleDecimal(targetProtein.toDouble(), decimals: 0, isEnglish: tr.isEnglish)} g',
            progress: targetProtein <= 0 ? 0 : todayProtein / targetProtein,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: AppSpacing.sm),
          _HomeProgressMetric(
            label: tr.water,
            value:
                '${formatLocaleDecimal(todayWaterMl / 1000, decimals: 1, isEnglish: tr.isEnglish)} / ${formatLocaleDecimal(targetWaterMl / 1000, decimals: 1, isEnglish: tr.isEnglish)} L',
            progress: targetWaterMl <= 0 ? 0 : todayWaterMl / targetWaterMl,
            color: theme.colorScheme.secondary,
          ),
          const SizedBox(height: AppSpacing.sm),
          _HomeProgressMetric(
            label: tr.weeklyWorkouts,
            value: '$weeklyWorkouts / $targetWorkouts',
            progress: targetWorkouts <= 0 ? 0 : weeklyWorkouts / targetWorkouts,
            color: theme.colorScheme.tertiary,
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.fitness_center_rounded),
              label: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    actionTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    actionSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppDecorations.onLime(
                        context,
                      ).withValues(alpha: .8),
                    ),
                  ),
                ],
              ),
              style: FilledButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                minimumSize: const Size.fromHeight(52),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeProgressMetric extends StatelessWidget {
  const _HomeProgressMetric({
    required this.label,
    required this.value,
    required this.progress,
    required this.color,
  });

  final String label;
  final String value;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              value,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: LinearProgressIndicator(
            value: progress.clamp(0, 1).toDouble(),
            minHeight: 6,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _HomeQuickAccessRow extends StatelessWidget {
  const _HomeQuickAccessRow({
    required this.weight,
    required this.weightStatus,
    required this.tr,
    required this.onNutritionTap,
    required this.onWeightTap,
    required this.onWeekTap,
  });

  final double? weight;
  final String weightStatus;
  final AppTranslations tr;
  final VoidCallback onNutritionTap;
  final VoidCallback onWeightTap;
  final VoidCallback onWeekTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _HomeQuickAction(
            icon: Icons.restaurant_outlined,
            label: tr.nutritionTitle,
            onTap: onNutritionTap,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: _HomeQuickAction(
            icon: Icons.monitor_weight_outlined,
            label: weight == null
                ? (tr.isEnglish ? 'Weight' : 'Peso')
                : formatWeightKg(
                    weight!,
                    isEnglish: tr.isEnglish,
                    trimWhole: false,
                  ),
            detail: weightStatus,
            onTap: onWeightTap,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: _HomeQuickAction(
            icon: Icons.calendar_view_week_outlined,
            label: tr.isEnglish ? 'Week' : 'Semana',
            onTap: onWeekTap,
          ),
        ),
      ],
    );
  }
}

class _HomeQuickAction extends StatelessWidget {
  const _HomeQuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.detail,
  });

  final IconData icon;
  final String label;
  final String? detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (detail != null)
                  Text(
                    detail!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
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

class _MonthlyReportPopupCard extends StatelessWidget {
  const _MonthlyReportPopupCard({
    required this.report,
    required this.onView,
    required this.onDismiss,
  });

  final MonthlyReportData report;
  final VoidCallback onView;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);
    final monthName = tr.fullMonthName(report.month.month);
    final summaryParts = <String>[
      if (report.workoutsCount > 0)
        '${report.workoutsCount} ${tr.workoutsMetricLabel.toLowerCase()}',
      if (report.personalRecords.isNotEmpty)
        '${report.personalRecords.length} PR',
    ];
    final summary = summaryParts.join(' · ');

    final title = Text(
      tr.monthlyReportReadyTitle(monthName),
      key: const ValueKey('home_monthly_report_title'),
      overflow: TextOverflow.visible,
      style: theme.textTheme.labelLarge?.copyWith(
        fontSize: 13,
        height: 1.1,
        fontWeight: FontWeight.w800,
      ),
    );
    final summaryText = Text(
      summary,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.labelSmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    final viewButton = TextButton.icon(
      onPressed: onView,
      style: TextButton.styleFrom(
        minimumSize: const Size(40, 40),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: const Icon(Icons.bar_chart_rounded, size: 17),
      label: Text(tr.viewReportAction, maxLines: 1, softWrap: false),
    );
    final dismissButton = IconButton(
      tooltip: tr.dismissReportAction,
      onPressed: onDismiss,
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      padding: EdgeInsets.zero,
      icon: const Icon(Icons.close_rounded, size: 18),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 390;
        return Container(
          key: const ValueKey('home_monthly_report_banner'),
          padding: const EdgeInsets.only(
            left: AppSpacing.md,
            right: 4,
            top: 4,
            bottom: 4,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: theme.colorScheme.outlineVariant,
              width: 1,
            ),
          ),
          child: narrow
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.assessment_outlined,
                          size: 19,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: title),
                      ],
                    ),
                    Row(
                      children: [
                        if (summary.isNotEmpty)
                          Expanded(child: summaryText)
                        else
                          const Spacer(),
                        viewButton,
                        dismissButton,
                      ],
                    ),
                  ],
                )
              : Row(
                  children: [
                    Icon(
                      Icons.assessment_outlined,
                      size: 19,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [title, if (summary.isNotEmpty) summaryText],
                      ),
                    ),
                    viewButton,
                    dismissButton,
                  ],
                ),
        );
      },
    );
  }
}
