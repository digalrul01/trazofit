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
    final isDark = theme.brightness == Brightness.dark;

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
      if (latestWeight != null) {
        return formatWeightKg(latestWeight, isEnglish: tr.isEnglish);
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
              isDark: isDark,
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
            _HomeQuickStatusRow(
              weight: latestWeight,
              weightStatus: weightBadge,
              weeklyWorkouts: state.weeklyWorkouts,
              targetWorkouts: profile?.trainingDaysPerWeek ?? 4,
              isEnglish: tr.isEnglish,
              onWeightTap: () => context.push(AppRoutes.history),
              onWorkoutTap: () => context.push(AppRoutes.history),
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
    required this.isDark,
  });

  final String displayName;
  final String formattedDate;
  final String guidanceText;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        const PepeMark(size: 48),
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
                      border: isDark
                          ? null
                          : Border.all(color: AppColors.ink, width: 1.2),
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

/// Tarjeta Hero Fitbit / Musemind: Anillo de calorías a la izquierda + 3 mini-métricas a la derecha
class _HomeHeroCard extends StatelessWidget {
  const _HomeHeroCard({
    required this.todayCalories,
    required this.targetCalories,
    required this.actionTitle,
    required this.actionSubtitle,
    required this.onAction,
    required this.tr,
  });

  final double todayCalories;
  final int targetCalories;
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

class _HomeQuickStatusRow extends StatelessWidget {
  const _HomeQuickStatusRow({
    required this.weight,
    required this.weightStatus,
    required this.weeklyWorkouts,
    required this.targetWorkouts,
    required this.isEnglish,
    required this.onWeightTap,
    required this.onWorkoutTap,
  });

  final double? weight;
  final String weightStatus;
  final int weeklyWorkouts;
  final int targetWorkouts;
  final bool isEnglish;
  final VoidCallback onWeightTap;
  final VoidCallback onWorkoutTap;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _QuickStatusItem(
          icon: Icons.monitor_weight_outlined,
          label: isEnglish ? 'Body weight' : 'Peso corporal',
          value: weight == null
              ? '-- kg'
              : formatWeightKg(weight!, isEnglish: isEnglish, trimWhole: false),
          detail: weightStatus,
          onTap: onWeightTap,
        ),
      ),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: _QuickStatusItem(
          icon: Icons.bolt_rounded,
          label: isEnglish ? 'This week' : 'Esta semana',
          value: '$weeklyWorkouts/$targetWorkouts',
          detail: isEnglish ? 'workouts' : 'entrenos',
          onTap: onWorkoutTap,
        ),
      ),
    ],
  );
}

class _QuickStatusItem extends StatelessWidget {
  const _QuickStatusItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Icon(icon, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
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
    final volumeLabel = formatVolumeCompact(
      report.totalVolumeKg,
      isEnglish: tr.isEnglish,
    );
    final parts = <String>[
      if (report.workoutsCount > 0)
        '${report.workoutsCount} ${tr.workoutsMetricLabel.toLowerCase()}',
      if (report.totalVolumeKg > 0) volumeLabel,
      if (report.personalRecords.isNotEmpty)
        '${report.personalRecords.length} PR',
      if (report.nutritionAndWeight.hasNutrition && report.workoutsCount == 0)
        '${report.nutritionAndWeight.avgDailyCalories!.round()} kcal/d',
    ];
    final summaryLine = parts.join(' · ');

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.colorScheme.outlineVariant, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                  children: [
                    Text(
                      tr.monthlyReportReadyTitle(monthName),
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                    if (summaryLine.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        summaryLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    onPressed: onDismiss,
                    child: Text(
                      tr.dismissReportAction,
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 40,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.ink,
                    ),
                    onPressed: onView,
                    icon: const Icon(Icons.bar_chart_rounded, size: 18),
                    label: Text(
                      tr.viewReportAction,
                      maxLines: 1,
                      softWrap: false,
                    ),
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
