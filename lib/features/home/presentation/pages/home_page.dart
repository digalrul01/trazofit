import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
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
    final profile = state.profile;
    final nextRoutine = state.routines.isNotEmpty ? state.routines.first : null;
    final todayTotals = controller.foodTotalsForDay(DateTime.now());
    final todayWater = controller.waterForDay(DateTime.now());
    final waterGoal = state.nutritionGoal.waterMl > 0
        ? state.nutritionGoal.waterMl
        : 2500;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final latestWeight = () {
      if (state.bodyMetrics.isNotEmpty) {
        final sorted = [...state.bodyMetrics]..sort((a, b) => b.day.compareTo(a.day));
        if (sorted.first.weightKg > 0) return sorted.first.weightKg;
      }
      if (profile != null && profile.weightKg > 0) {
        return profile.weightKg;
      }
      return null;
    }();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          tr.appTitle,
          style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.5),
        ),
        actions: [
          IconButton(
            tooltip: tr.tooltipExercises,
            onPressed: () => context.push(AppRoutes.exercises),
            icon: Icon(
              Icons.fitness_center_rounded,
              color: theme.colorScheme.onSurface,
            ),
          ),
          IconButton(
            tooltip: tr.tooltipProfile,
            onPressed: () => context.push(AppRoutes.profile),
            icon: Icon(
              Icons.person_outline_rounded,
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
                  iconColor: theme.colorScheme.primary,
                  iconBgColor: theme.colorScheme.primary.withValues(alpha: 0.14),
                  title: nextRoutine != null
                      ? nextRoutine.name
                      : (tr.isEnglish ? 'Workouts' : 'Rutinas'),
                  subtitle: nextRoutine != null
                      ? tr.quickStart
                      : tr.createRoutine,
                  badge: nextRoutine != null ? '${nextRoutine.exercises.length} ej.' : null,
                  onTap: () async {
                    if (nextRoutine != null) {
                      final session =
                          await controller.startWorkout(nextRoutine.id);
                      if (context.mounted && session != null) {
                        context.push(AppRoutes.activeWorkout);
                      }
                    } else {
                      context.push(AppRoutes.routines);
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
                      ? '${latestWeight.toStringAsFixed(1)} kg'
                      : '-- kg',
                  subtitle: tr.isEnglish ? 'Body weight' : 'Peso corporal',
                  badge: tr.isEnglish ? 'Trend' : 'Tendencia',
                  onTap: () => context.push(AppRoutes.history),
                  isDark: isDark,
                ),

                // Bento 4: Volumen y entrenos semanales
                _BentoCard(
                  icon: Icons.bar_chart_rounded,
                  iconColor: const Color(0xFF8B5CF6),
                  iconBgColor: const Color(0xFF8B5CF6).withValues(alpha: 0.15),
                  title: '${state.weeklyVolume.round()} kg',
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
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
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
    final cardBg = isDark ? const Color(0xFF131926) : Colors.white;
    final border = isDark ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.timer_outlined, color: AppColors.primary, size: 18),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  session.routineName,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
              FilledButton.tonal(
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
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: session.progress,
              minHeight: 6,
              color: AppColors.primary,
              backgroundColor: isDark
                  ? const Color(0xFF1B2335)
                  : const Color(0xFFE5E7EB),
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
    final cardBg = isDark ? const Color(0xFF131926) : Colors.white;
    final border = isDark ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB);
    final primaryColor = theme.colorScheme.primary;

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
                    color: isDark
                        ? const Color(0xFF1B2335)
                        : const Color(0xFFF1F5F9),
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
                  valueText: todayWater >= 1000
                      ? '${(todayWater / 1000).toStringAsFixed(1)}/${(targetWater / 1000).toStringAsFixed(1)}L'
                      : '$todayWater/${targetWater}ml',
                  ratio: waterRatio,
                  isDark: isDark,
                ),
                const SizedBox(height: 10),

                // 3. Entreno
                _MiniMetricRow(
                  icon: Icons.fitness_center_rounded,
                  color: primaryColor,
                  label: tr.isEnglish ? 'Workout' : 'Entreno',
                  valueText: activeSession != null
                      ? '${(activeSession!.progress * 100).round()}%'
                      : '$weeklyWorkouts/$targetWorkouts sem',
                  ratio: activeSession != null
                      ? activeSession!.progress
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
  });

  final IconData icon;
  final Color color;
  final String label;
  final String valueText;
  final double ratio;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: color),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Text(
              valueText,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 5,
            color: color,
            backgroundColor: isDark
                ? const Color(0xFF1B2335)
                : const Color(0xFFF1F5F9),
          ),
        ),
      ],
    );
  }
}

/// Tarjeta Bento compacta con esquinas 20px y borde 1px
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
    final cardBg = isDark ? const Color(0xFF131926) : Colors.white;
    final border = isDark ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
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
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: iconColor, size: 20),
                  ),
                  if (badge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1B2335)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        badge!,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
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
    final cardBg = isDark ? const Color(0xFF131926) : Colors.white;
    final border = isDark ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.menu_book_rounded,
                  color: theme.colorScheme.primary,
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
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
