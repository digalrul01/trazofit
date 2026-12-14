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
import '../../../nutrition/presentation/widgets/add_meal_sheet.dart';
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
    final todayFoodLogs = controller.foodLogsForDay(DateTime.now());
    final weightUnit = state.weightUnit;

    final sortedMetrics = [...state.bodyMetrics]
      ..removeWhere((m) => m.weightKg <= 0)
      ..sort((a, b) => b.day.compareTo(a.day));
    final latestWeight = sortedMetrics.isNotEmpty
        ? sortedMetrics.first.weightKg
        : (profile != null && profile.weightKg > 0 ? profile.weightKg : null);

    final hasActiveSession = state.activeSession != null;
    final hasBanner = popupReport != null;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final viewportH = constraints.maxHeight;
            final comfortableThreshold = hasBanner ? 700.0 : 645.0;
            final naturalHeight = hasBanner ? 605.0 : 515.0;
            const bottomSafetyGap = 36.0;
            final ramp = ((viewportH - comfortableThreshold) / 70.0)
                .clamp(0.0, 1.0);
            final extraSpace =
                (viewportH - naturalHeight - bottomSafetyGap).clamp(
                  0.0,
                  hasBanner ? 150.0 : 225.0,
                ) *
                ramp;
            final tightness = ((comfortableThreshold - viewportH) / 70.0)
                .clamp(0.0, 1.0);

            final topPadding =
                AppSpacing.sm + (extraSpace * 0.13) - (tightness * 4.0);
            final headerGap =
                AppSpacing.md +
                (extraSpace * (hasBanner ? 0.09 : 0.13)) -
                (tightness * 8.0);
            final sectionGap =
                AppSpacing.md +
                (extraSpace * (hasBanner ? 0.11 : 0.16)) -
                (tightness * 8.0);
            final heroPadding =
                AppSpacing.md + (extraSpace * 0.04) - (tightness * 5.0);
            final heroMetricGap =
                AppSpacing.md + (extraSpace * 0.03) - (tightness * 5.0);
            final heroCtaGap =
                AppSpacing.md + (extraSpace * 0.04) - (tightness * 6.0);
            final heroRingSize =
                (106.0 + (extraSpace * 0.035) - (tightness * 10.0)).clamp(
                  96.0,
                  114.0,
                );
            final summaryCardMinHeight =
                172.0 + (extraSpace * 0.19) - (tightness * 40.0);
            final summaryCardPadding =
                AppSpacing.md + (extraSpace * 0.015) - (tightness * 5.0);
            final bottomPadding = AppSpacing.md - (tightness * 6.0);

            return _HomeAdaptiveScrollView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                topPadding,
                AppSpacing.lg,
                bottomPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Cabecera limpia y compacta
                  _HomeHeader(
                    brand: tr.appTitle.toUpperCase(),
                    greetingPrefix: tr.isEnglish ? 'Hello' : 'Hola',
                    displayName:
                        profile?.displayName ??
                        (tr.isEnglish ? 'Athlete' : 'Atleta'),
                    photoUrl: profile?.photoUrl ?? '',
                    formattedDate: _formatTodayDate(tr),
                  ),
                  SizedBox(height: headerGap),

                  // 2. Aviso opcional de informe mensual disponible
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
                              builder: (_) => MonthlyReportPage(
                                initialMonth: popupReport.month,
                              ),
                            ),
                          );
                        }
                      },
                      onDismiss: () => ref
                          .read(dismissedMonthlyReportsProvider.notifier)
                          .dismiss(popupReport.monthKey),
                    ),
                    SizedBox(height: sectionGap),
                  ],

                  // 3. Resumen del día: calorías, métricas clave y acción principal
                  _HomeHeroCard(
                    todayCalories: todayTotals.calories,
                    targetCalories: state.nutritionGoal.calories,
                    todayProtein: todayTotals.proteinG,
                    targetProtein: state.nutritionGoal.proteinG,
                    dailyMacrosMet: areDailyMacroTargetsMet(
                      totals: todayTotals,
                      goal: state.nutritionGoal,
                      loggedEntriesCount: todayFoodLogs.length,
                    ),
                    todayWaterMl: controller.waterForDay(DateTime.now()),
                    targetWaterMl: state.nutritionGoal.waterMl,
                    weeklyWorkouts: state.weeklyWorkouts,
                    targetWorkouts: profile?.trainingDaysPerWeek ?? 4,
                    tr: tr,
                    routineName: nextRoutine?.name,
                    routineExerciseCount: nextRoutine?.exercises.length ?? 0,
                    hasActiveSession: hasActiveSession,
                    cardPadding: heroPadding,
                    metricGap: heroMetricGap,
                    ctaGap: heroCtaGap,
                    ringSize: heroRingSize,
                    onAction: () async {
                      if (state.activeSession != null) {
                        context.push(AppRoutes.activeWorkout);
                      } else if (nextRoutine != null) {
                        final session = await controller.startWorkout(
                          nextRoutine.id,
                        );
                        if (context.mounted && session != null) {
                          context.push(AppRoutes.activeWorkout);
                        }
                      } else {
                        context.go(AppRoutes.routines);
                      }
                    },
                  ),
                  SizedBox(height: sectionGap),

                  // 4. Tarjetas inferiores de acceso rápido (Nutrición hoy y Peso corporal)
                  _HomeSummaryCards(
                    todayFoodCount: todayFoodLogs.length,
                    latestWeight: latestWeight,
                    weightChange: sortedMetrics.length >= 2
                        ? sortedMetrics.first.weightKg -
                              sortedMetrics[1].weightKg
                        : null,
                    weightUnit: weightUnit,
                    minCardHeight: summaryCardMinHeight,
                    cardPadding: summaryCardPadding,
                    tr: tr,
                    onLogFood: () => AddMealBottomSheet.show(
                      context,
                      mealType: MealType.lunch,
                      date: DateTime.now(),
                    ),
                    onLogWeight: () => _showQuickWeightDialog(
                      context,
                      controller: controller,
                      unit: weightUnit,
                      tr: tr,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HomeAdaptiveScrollView extends StatefulWidget {
  const _HomeAdaptiveScrollView({
    required this.padding,
    required this.child,
  });

  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  State<_HomeAdaptiveScrollView> createState() =>
      _HomeAdaptiveScrollViewState();
}

class _HomeAdaptiveScrollViewState extends State<_HomeAdaptiveScrollView> {
  bool _allowOverflowScroll = false;

  void _syncOverflowState(ScrollMetrics metrics) {
    final needsScroll = metrics.maxScrollExtent > 0.5;
    if (needsScroll == _allowOverflowScroll) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _allowOverflowScroll != needsScroll) {
        setState(() => _allowOverflowScroll = needsScroll);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) {
        _syncOverflowState(notification.metrics);
        return false;
      },
      child: SingleChildScrollView(
        key: const ValueKey('home_scroll_view'),
        physics: _allowOverflowScroll
            ? const ClampingScrollPhysics()
            : const NeverScrollableScrollPhysics(),
        padding: widget.padding,
        child: widget.child,
      ),
    );
  }
}

Future<void> _showQuickWeightDialog(
  BuildContext context, {
  required TrazofitController controller,
  required WeightUnit unit,
  required AppTranslations tr,
}) async {
  final weightController = TextEditingController();
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(tr.bodyWeightDialogTitle),
      content: TextField(
        controller: weightController,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: tr.currentWeightFieldLabel(unit),
          hintText: tr.isEnglish ? '67.8' : '67,8',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(tr.cancel),
        ),
        FilledButton(
          onPressed: () async {
            final entered = double.tryParse(
              weightController.text.trim().replaceAll(',', '.'),
            );
            final weightKg = entered == null ? 0.0 : unit.toKg(entered);
            if (weightKg < 20 || weightKg > 350) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(tr.invalidBodyWeight)));
              return;
            }
            await controller.addBodyWeight(weightKg, date: DateTime.now());
            if (dialogContext.mounted) Navigator.of(dialogContext).pop();
          },
          child: Text(tr.saveAction),
        ),
      ],
    ),
  );
  weightController.dispose();
}

/// Cabecera limpia con avatar, saludo y fecha
class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.brand,
    required this.greetingPrefix,
    required this.displayName,
    required this.photoUrl,
    required this.formattedDate,
  });

  final String brand;
  final String greetingPrefix;
  final String displayName;
  final String photoUrl;
  final String formattedDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        ProfileAvatar(
          key: const ValueKey('home_initials_avatar'),
          imagePathOrUrl: photoUrl,
          displayName: displayName,
          size: 48,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                brand,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
                maxLines: 1,
              ),
              Text(
                '$greetingPrefix, $displayName',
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
                      color: AppDecorations.accentInk(context),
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
    this.dailyMacrosMet = false,
    required this.todayWaterMl,
    required this.targetWaterMl,
    required this.weeklyWorkouts,
    required this.targetWorkouts,
    required this.routineName,
    required this.routineExerciseCount,
    required this.hasActiveSession,
    required this.onAction,
    required this.tr,
    this.cardPadding = AppSpacing.md,
    this.metricGap = AppSpacing.md,
    this.ctaGap = AppSpacing.md,
    this.ringSize = 106.0,
  });

  final double todayCalories;
  final int targetCalories;
  final double todayProtein;
  final int targetProtein;
  final bool dailyMacrosMet;
  final int todayWaterMl;
  final int targetWaterMl;
  final int weeklyWorkouts;
  final int targetWorkouts;
  final String? routineName;
  final int routineExerciseCount;
  final bool hasActiveSession;
  final VoidCallback onAction;
  final AppTranslations tr;
  final double cardPadding;
  final double metricGap;
  final double ctaGap;
  final double ringSize;

  String get _actionLabel {
    if (hasActiveSession) return tr.resumeWorkout;
    if (routineName == null) return tr.createRoutine;
    return '$routineName · ${tr.routineExerciseCount(routineExerciseCount)} · ${tr.quickStart}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final consumed = todayCalories.round();
    final target = targetCalories.clamp(0, 100000);
    final remaining = targetCalories - todayCalories.round();
    final calorieProgress = target <= 0
        ? 0.0
        : (todayCalories / target).clamp(0.0, 1.0).toDouble();
    final calorieLabel = remaining >= 0
        ? tr.isEnglish
              ? 'left'
              : 'restantes'
        : tr.isEnglish
        ? 'over'
        : 'de más';

    return Container(
      key: const ValueKey('home_daily_summary'),
      decoration: AppDecorations.primaryCard(context),
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: cardPadding,
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                key: const ValueKey('home_calorie_ring'),
                width: 120,
                child: Column(
                  children: [
                    SizedBox(
                      width: ringSize,
                      height: ringSize,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: calorieProgress,
                              strokeWidth: 8,
                              strokeCap: calorieProgress > 0
                                  ? StrokeCap.round
                                  : StrokeCap.butt,
                              trackGap: 0,
                              padding: EdgeInsets.zero,
                              backgroundColor:
                                  theme.colorScheme.surfaceContainerHighest,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppDecorations.accentInk(context),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    formatGroupedInt(
                                      remaining.abs(),
                                      isEnglish: tr.isEnglish,
                                    ),
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w900,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                  Text(
                                    calorieLabel,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${formatGroupedInt(consumed, isEnglish: tr.isEnglish)} / ${formatGroupedInt(targetCalories, isEnglish: tr.isEnglish)} kcal',
                        key: const ValueKey('home_calorie_consumed_target'),
                        maxLines: 1,
                        softWrap: false,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    Text(
                      tr.isEnglish ? 'consumed' : 'consumidas',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _HomeProgressMetric(
                      label: tr.protein,
                      value:
                          '${formatGroupedInt(todayProtein.round(), isEnglish: tr.isEnglish)} / ${formatGroupedInt(targetProtein, isEnglish: tr.isEnglish)} g',
                      progress: targetProtein <= 0
                          ? 0
                          : todayProtein / targetProtein,
                      color: AppDecorations.tokens(context).protein,
                    ),
                    SizedBox(height: metricGap),
                    _HomeProgressMetric(
                      label: tr.water,
                      value:
                          '${formatWaterLitersNumber(todayWaterMl, isEnglish: tr.isEnglish).replaceAll(' L', '')} / ${formatWaterLitersNumber(targetWaterMl, isEnglish: tr.isEnglish)}',
                      progress: targetWaterMl <= 0
                          ? 0
                          : todayWaterMl / targetWaterMl,
                      color: AppDecorations.tokens(context).fat,
                    ),
                    SizedBox(height: metricGap),
                    _HomeProgressMetric(
                      label: tr.weeklyWorkouts,
                      value: '$weeklyWorkouts / $targetWorkouts',
                      progress: targetWorkouts <= 0
                          ? 0
                          : weeklyWorkouts / targetWorkouts,
                      color: AppDecorations.tokens(context).carbs,
                    ),
                    if (dailyMacrosMet) ...[
                      const SizedBox(height: 8),
                      Container(
                        key: const ValueKey('home_daily_macros_met_badge'),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.dataLime.withValues(
                            alpha: AppDecorations.isDark(context) ? 0.14 : 0.24,
                          ),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.dataLime.withValues(
                              alpha: AppDecorations.isDark(context)
                                  ? 0.45
                                  : 0.70,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              size: 13,
                              color: AppDecorations.accentInk(context),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                tr.dailyMacrosMetTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: ctaGap),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const ValueKey('home_start_workout_action'),
              onPressed: onAction,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(
                _actionLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppDecorations.accentInk(context),
                foregroundColor: AppDecorations.onLime(context),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 14),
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
        LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * 0.56,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    value,
                    maxLines: 1,
                    softWrap: false,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: LinearProgressIndicator(
            value: progress.clamp(0, 1).toDouble(),
            minHeight: 6,
            stopIndicatorRadius: 0,
            trackGap: 0,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _HomeSummaryCards extends StatelessWidget {
  const _HomeSummaryCards({
    required this.todayFoodCount,
    required this.latestWeight,
    required this.weightChange,
    required this.weightUnit,
    required this.tr,
    required this.onLogFood,
    required this.onLogWeight,
    this.minCardHeight = 176,
    this.cardPadding = AppSpacing.md,
  });

  final int todayFoodCount;
  final double? latestWeight;
  final double? weightChange;
  final WeightUnit weightUnit;
  final AppTranslations tr;
  final VoidCallback onLogFood;
  final VoidCallback onLogWeight;
  final double minCardHeight;
  final double cardPadding;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _HomeInfoCard(
              key: const ValueKey('home_nutrition_card'),
              icon: Icons.restaurant_outlined,
              title: tr.isEnglish ? 'Nutrition today' : 'Nutrición hoy',
              value: '$todayFoodCount',
              valueKey: const ValueKey('home_nutrition_food_count'),
              detail: tr.foodEntriesLabel,
              semanticLabel: tr.foodEntriesCount(todayFoodCount),
              action: tr.logFoodAction,
              minHeight: minCardHeight,
              cardPadding: cardPadding,
              onTap: onLogFood,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _HomeInfoCard(
              key: const ValueKey('home_weight_card'),
              icon: Icons.monitor_weight_outlined,
              title: tr.tabBodyWeight,
              value: latestWeight == null
                  ? '— ${weightUnit.symbol}'
                  : '${formatLocaleDecimal(weightUnit.fromKg(latestWeight!), decimals: 2, isEnglish: tr.isEnglish)} ${weightUnit.symbol}',
              detail: weightChange == null
                  ? (tr.isEnglish ? 'No recent change' : 'Sin cambio reciente')
                  : formatSignedWeightDelta(
                      weightChange!,
                      unit: weightUnit,
                      isEnglish: tr.isEnglish,
                      decimals: 2,
                    ),
              action: tr.logBodyWeightAction,
              minHeight: minCardHeight,
              cardPadding: cardPadding,
              onTap: onLogWeight,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeInfoCard extends StatelessWidget {
  const _HomeInfoCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    this.valueKey,
    required this.detail,
    required this.action,
    required this.onTap,
    this.semanticLabel,
    this.minHeight = 176,
    this.cardPadding = AppSpacing.md,
  });

  final IconData icon;
  final String title;
  final String value;
  final Key? valueKey;
  final String detail;
  final String action;
  final VoidCallback onTap;
  final String? semanticLabel;
  final double minHeight;
  final double cardPadding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Semantics(
        label: semanticLabel,
        child: Material(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: Container(
              padding: EdgeInsets.all(cardPadding),
              decoration: AppDecorations.primaryCard(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: AppDecorations.iconTile(context),
                            child: Icon(
                              icon,
                              size: 18,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: cardPadding),
                      Text(
                        value,
                        key: valueKey,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        detail,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            action,
                            maxLines: 1,
                            softWrap: false,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppDecorations.tokens(
                                context,
                              ).limeTextAccent,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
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
    final title = tr.monthlyReportReadyTitle(monthName);
    final dismissButton = IconButton(
      tooltip: tr.dismissReportAction,
      onPressed: onDismiss,
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      padding: EdgeInsets.zero,
      icon: const Icon(Icons.close_rounded, size: 18),
    );

    return Container(
      key: const ValueKey('home_monthly_report_banner'),
      padding: const EdgeInsets.fromLTRB(10, 4, 2, 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.colorScheme.outlineVariant, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: '$title. ${tr.viewReportAction}',
              child: InkWell(
                onTap: onView,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: FittedBox(
                  key: const ValueKey('home_monthly_report_title_fit'),
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    title,
                    key: const ValueKey('home_monthly_report_title'),
                    maxLines: 1,
                    softWrap: false,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: tr.viewReportAction,
            onPressed: onView,
            constraints: const BoxConstraints.tightFor(width: 40, height: 40),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.bar_chart_rounded, size: 18),
          ),
          dismissButton,
        ],
      ),
    );
  }
}
