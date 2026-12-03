import 'dart:math';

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
import '../../../nutrition/presentation/widgets/add_meal_sheet.dart';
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
      'Domingo'
    ];
    final weekDaysEn = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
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
      'diciembre'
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
      'December'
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
      languageCode: state.profile?.exerciseLanguage.code ??
          state.deviceLanguage.code,
    );
    final profile = state.profile;
    final nextRoutine = state.routines.isNotEmpty ? state.routines.first : null;
    final todayTotals = controller.foodTotalsForDay(DateTime.now());
    final todayWater = controller.waterForDay(DateTime.now());
    final waterGoal = state.nutritionGoal.waterMl > 0
        ? state.nutritionGoal.waterMl
        : 2500;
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
          style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.4),
        ),
        actions: [
          IconButton(
            tooltip: tr.tooltipExercises,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => context.push(AppRoutes.exercises),
            icon: Icon(
              AppIcons.exercises,
              color: theme.colorScheme.onSurface,
            ),
          ),
          IconButton(
            tooltip: tr.tooltipProfile,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => context.go(AppRoutes.profile),
            icon: Icon(
              AppIcons.profile,
              color: theme.colorScheme.onSurface,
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
            120, // Espacio inferior generoso para la barra flotante
          ),
          children: [
            // 1. Cabecera limpia y compacta
            _HomeHeader(
              displayName: profile?.displayName ??
                  (tr.isEnglish ? 'Athlete' : 'Atleta'),
              formattedDate: _formatTodayDate(tr),
              guidanceText: profile != null
                  ? tr.fitnessGoalGuidance(profile.goal)
                  : tr.defaultGuidance,
              isDark: isDark,
            ),
            const SizedBox(height: AppSpacing.lg),

            // 2. Tarjeta activa si hay sesión en curso
            if (state.activeSession != null) ...[
              _ActiveSessionBanner(
                session: state.activeSession!,
                onResume: () => context.push(AppRoutes.activeWorkout),
                isDark: isDark,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],

            // 2b. Pop-up neobrutalista de informe mensual disponible
            if (popupReport != null) ...[
              _MonthlyReportPopupCard(
                report: popupReport,
                isDark: isDark,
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
              const SizedBox(height: AppSpacing.lg),
            ],

            // 3. Tarjeta Hero estilo Bento/Fitbit (Anillo de calorías + 3 mini-métricas)
            _HomeHeroCard(
              todayCalories: todayTotals.calories,
              targetCalories: state.nutritionGoal.calories,
              todayProtein: todayTotals.proteinG,
              targetProtein: state.nutritionGoal.proteinG,
              todayWater: todayWater,
              targetWater: waterGoal,
              weeklyWorkouts: state.weeklyWorkouts,
              targetWorkouts: profile?.trainingDaysPerWeek ?? 4,
              activeSession: state.activeSession,
              isDark: isDark,
              tr: tr,
            ),
            const SizedBox(height: AppSpacing.lg),

            // 4. Bento Grid (2 columnas) con tarjetas compactas
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: AppSpacing.md,
              mainAxisSpacing: AppSpacing.md,
              childAspectRatio: 0.98,
              children: [
                // Bento 1: Próxima rutina / Iniciar entreno
                _BentoCard(
                  icon: Icons.play_arrow_rounded,
                  iconColor: AppDecorations.onLime(context),
                  iconBgColor: AppColors.primary,
                  title: nextRoutine != null
                      ? nextRoutine.name
                      : (tr.isEnglish ? 'Workouts' : 'Rutinas'),
                  subtitle: nextRoutine != null
                      ? tr.quickStart
                      : tr.createRoutine,
                  badge: nextRoutine != null
                      ? '${nextRoutine.exercises.length} ${tr.isEnglish ? 'ex.' : 'ejerc.'}'
                      : null,
                  onTap: () async {
                    if (nextRoutine != null) {
                      final session =
                          await controller.startWorkout(nextRoutine.id);
                      if (context.mounted && session != null) {
                        context.push(AppRoutes.activeWorkout);
                      }
                    } else {
                      context.go(AppRoutes.routines);
                    }
                  },
                  isDark: isDark,
                ),

                // Bento 2: Registrar comida rápida
                _BentoCard(
                  icon: Icons.restaurant_rounded,
                  iconColor: AppColors.carbs,
                  iconBgColor: AppColors.carbs.withValues(alpha: 0.15),
                  title: tr.tabNutrition,
                  subtitle: tr.isEnglish ? 'Quick log' : 'Registrar comida',
                  badge: '${todayTotals.calories.round()} kcal',
                  onTap: () => AddMealBottomSheet.show(
                    context,
                    mealType: MealType.lunch,
                    date: DateTime.now(),
                    onAdded: () {},
                  ),
                  isDark: isDark,
                ),

                // Bento 3: Peso corporal y tendencia
                _BentoCard(
                  icon: Icons.monitor_weight_outlined,
                  iconColor: AppColors.water,
                  iconBgColor: AppColors.water.withValues(alpha: 0.15),
                  title: latestWeight != null
                      ? formatWeightKg(
                          latestWeight,
                          isEnglish: tr.isEnglish,
                          trimWhole: false,
                        )
                      : '-- kg',
                  subtitle: tr.isEnglish ? 'Body weight' : 'Peso corporal',
                  badge: weightBadge,
                  onTap: () => context.push(AppRoutes.history),
                  isDark: isDark,
                ),

                // Bento 4: Volumen y entrenos semanales
                _BentoCard(
                  icon: Icons.bar_chart_rounded,
                  iconColor: const Color(0xFF8B5CF6),
                  iconBgColor: const Color(0xFF8B5CF6).withValues(alpha: 0.15),
                  title: formatVolumeCompact(
                    state.weeklyVolume,
                    isEnglish: tr.isEnglish,
                  ),
                  subtitle: tr.volume,
                  badge: '${state.weeklyWorkouts}/${profile?.trainingDaysPerWeek ?? 4} sem',
                  onTap: () => context.push(AppRoutes.history),
                  isDark: isDark,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // 5. Acceso Bento horizontal: Biblioteca de ejercicios
            _ExerciseLibraryBentoCard(
              title: tr.exerciseLibrary,
              subtitle: tr.exerciseLibrarySubtitle,
              isDark: isDark,
              onTap: () => context.push(AppRoutes.exercises),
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

/// Banner cuando hay un entrenamiento en curso
class _ActiveSessionBanner extends StatelessWidget {
  const _ActiveSessionBanner({
    required this.session,
    required this.onResume,
    required this.isDark,
  });

  final WorkoutSession session;
  final VoidCallback onResume;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final trackBg = AppDecorations.progressTrack(context);

    return Container(
      decoration: AppDecorations.primaryCard(context),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: AppDecorations.limePill(context, radius: 999),
                child: Icon(
                  Icons.timer_outlined,
                  color: AppDecorations.onLime(context),
                  size: 18,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  session.routineName,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
              FilledButton(
                onPressed: onResume,
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                child: const Text('Continuar', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            height: 8,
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
                widthFactor: session.effectiveProgress.clamp(0.0, 1.0),
                child: Container(color: AppColors.primary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta Hero Fitbit / Musemind: Anillo de calorías a la izquierda + 3 mini-métricas a la derecha
class _HomeHeroCard extends StatelessWidget {
  const _HomeHeroCard({
    required this.todayCalories,
    required this.targetCalories,
    required this.todayProtein,
    required this.targetProtein,
    required this.todayWater,
    required this.targetWater,
    required this.weeklyWorkouts,
    required this.targetWorkouts,
    required this.activeSession,
    required this.isDark,
    required this.tr,
  });

  final double todayCalories;
  final int targetCalories;
  final double todayProtein;
  final int targetProtein;
  final int todayWater;
  final int targetWater;
  final int weeklyWorkouts;
  final int targetWorkouts;
  final WorkoutSession? activeSession;
  final bool isDark;
  final AppTranslations tr;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;
    final trackBg = AppDecorations.progressTrack(context);

    final progressCalories = targetCalories > 0
        ? (todayCalories / targetCalories).clamp(0.0, 1.0)
        : 0.0;
    final remainingKcal = max<double>(0, targetCalories - todayCalories);

    final proteinRatio = targetProtein > 0
        ? (todayProtein / targetProtein).clamp(0.0, 1.0)
        : 0.0;
    final waterRatio = targetWater > 0
        ? (todayWater / targetWater).clamp(0.0, 1.0)
        : 0.0;
    final workoutRatio = targetWorkouts > 0
        ? (weeklyWorkouts / targetWorkouts).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      decoration: AppDecorations.primaryCard(context),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Columna izquierda: Anillo de Calorías
          SizedBox(
            width: 120,
            height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 114,
                  height: 114,
                  child: CircularProgressIndicator(
                    value: 1.0,
                    strokeWidth: 9,
                    color: trackBg,
                  ),
                ),
                SizedBox(
                  width: 114,
                  height: 114,
                  child: CircularProgressIndicator(
                    value: progressCalories,
                    strokeWidth: 9,
                    strokeCap: StrokeCap.round,
                    color: todayCalories > targetCalories
                        ? AppColors.error
                        : primaryColor,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${todayCalories.round()}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      todayCalories > targetCalories
                          ? tr.over
                          : '${remainingKcal.round()} ${tr.isEnglish ? 'left' : 'rest.'}',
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
          const SizedBox(width: AppSpacing.md),

          // Columna derecha: 3 Mini-métricas apiladas
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // 1. Proteína
                _MiniMetricRow(
                  icon: Icons.egg_alt_outlined,
                  color: AppColors.protein,
                  label: tr.protein,
                  valueText: '${todayProtein.round()}/${targetProtein}g',
                  ratio: proteinRatio,
                  isDark: isDark,
                ),
                const SizedBox(height: 10),

                // 2. Agua
                _MiniMetricRow(
                  icon: Icons.water_drop_rounded,
                  color: AppColors.water,
                  label: tr.isEnglish ? 'Water' : 'Agua',
                  valueText:
                      '${formatWaterLiters(todayWater, isEnglish: tr.isEnglish)} / ${formatWaterLiters(targetWater, isEnglish: tr.isEnglish)}',
                  ratio: waterRatio,
                  isDark: isDark,
                ),
                const SizedBox(height: 10),

                // 3. Entreno
                _MiniMetricRow(
                  icon: Icons.fitness_center_rounded,
                  color: primaryColor,
                  iconColorOverride: AppDecorations.accentInk(context),
                  label: tr.isEnglish ? 'Workout' : 'Entreno',
                  valueText: activeSession != null
                      ? '${(activeSession!.effectiveProgress * 100).round()}%'
                      : '$weeklyWorkouts/$targetWorkouts sem',
                  ratio: activeSession != null
                      ? activeSession!.effectiveProgress
                      : workoutRatio,
                  isDark: isDark,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMetricRow extends StatelessWidget {
  const _MiniMetricRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.valueText,
    required this.ratio,
    required this.isDark,
    this.iconColorOverride,
  });

  final IconData icon;
  final Color color;
  final Color? iconColorOverride;
  final String label;
  final String valueText;
  final double ratio;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final trackBg = AppDecorations.progressTrack(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Icon(icon, size: 14, color: iconColorOverride ?? color),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  valueText,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          height: 7,
          width: double.infinity,
          decoration: BoxDecoration(
            color: trackBg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.ink,
              width: 1.3,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: ratio.clamp(0.0, 1.0),
              child: Container(color: color),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tarjeta Bento compacta con decoración neobrutalista en modo claro
class _BentoCard extends StatelessWidget {
  const _BentoCard({
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.isDark,
    this.badge,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String title;
  final String subtitle;
  final String? badge;
  final VoidCallback onTap;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: AppDecorations.primaryCard(context),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: AppDecorations.subtleBox(
                      context,
                      color: iconBgColor,
                      radius: 12,
                    ),
                    child: Icon(icon, color: iconColor, size: 20),
                  ),
                  if (badge != null) ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: AppDecorations.subtleBox(
                          context,
                          color: AppDecorations.progressTrack(context),
                          radius: 8,
                        ),
                        child: Text(
                          badge!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      letterSpacing: -0.3,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tarjeta horizontal Bento para Biblioteca de ejercicios
class _ExerciseLibraryBentoCard extends StatelessWidget {
  const _ExerciseLibraryBentoCard({
    required this.title,
    required this.subtitle,
    required this.isDark,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: AppDecorations.primaryCard(context),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: AppDecorations.limePill(context, radius: 12),
                child: Icon(
                  Icons.menu_book_rounded,
                  color: AppDecorations.onLime(context),
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurface,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthlyReportPopupCard extends StatelessWidget {
  const _MonthlyReportPopupCard({
    required this.report,
    required this.isDark,
    required this.onView,
    required this.onDismiss,
  });

  final MonthlyReportData report;
  final bool isDark;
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
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : const Color(0xFFF7F4EB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : const Color(0xFF424242),
          width: 1.5,
        ),
        boxShadow: isDark
            ? const []
            : const [
                BoxShadow(
                  color: Color(0xFF424242),
                  offset: Offset(3, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF424242), width: 1.5),
                ),
                child: const Icon(
                  Icons.assessment_rounded,
                  color: AppColors.ink,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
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
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 42),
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
                  height: 42,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 42),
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
