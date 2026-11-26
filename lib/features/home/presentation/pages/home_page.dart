import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../shared/widgets/app_components.dart';
import '../controllers/app_controller.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trazofitControllerProvider);
    final tr = ref.watch(appTranslationsProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final profile = state.profile;
    final nextRoutine = state.routines.isNotEmpty ? state.routines.first : null;
    final todayTotals = controller.foodTotalsForDay(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: Text(tr.appTitle),
        actions: [
          IconButton(
            tooltip: tr.tooltipExercises,
            onPressed: () => context.push(AppRoutes.exercises),
            icon: const Icon(Icons.fitness_center),
          ),
          IconButton(
            tooltip: tr.tooltipProfile,
            onPressed: () => context.push(AppRoutes.profile),
            icon: const Icon(Icons.person_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Row(
              children: [
                const PepeMark(size: 58),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr.helloAthlete(
                            profile?.displayName ?? (tr.isEnglish ? 'athlete' : 'atleta')),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        profile != null
                            ? tr.fitnessGoalGuidance(profile.goal)
                            : tr.defaultGuidance,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            if (state.activeSession != null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr.workoutInProgress,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      LinearProgressIndicator(value: state.activeSession!.progress),
                      const SizedBox(height: AppSpacing.md),
                      FilledButton.icon(
                        onPressed: () => context.push(AppRoutes.activeWorkout),
                        icon: const Icon(Icons.play_arrow),
                        label: Text(tr.resumeWorkout),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (nextRoutine != null)
              FilledButton.icon(
                onPressed: () async {
                  final session = await controller.startWorkout(nextRoutine.id);
                  if (context.mounted && session != null) {
                    context.push(AppRoutes.activeWorkout);
                  }
                },
                icon: const Icon(Icons.timer_outlined),
                label: Text(tr.startRoutine(nextRoutine.name)),
              ),
            const SizedBox(height: AppSpacing.lg),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: AppSpacing.sm,
              mainAxisSpacing: AppSpacing.sm,
              childAspectRatio: 1.08,
              children: [
                MetricCard(
                  title: tr.weeklyWorkouts,
                  value: '${state.weeklyWorkouts}/${profile?.trainingDaysPerWeek ?? 4}',
                  icon: Icons.calendar_month,
                ),
                MetricCard(
                  title: tr.volume,
                  value: '${state.weeklyVolume.round()} kg',
                  icon: Icons.bar_chart,
                ),
                MetricCard(
                  title: tr.proteinToday,
                  value: '${todayTotals.proteinG.round()}/${state.nutritionGoal.proteinG} g',
                  icon: Icons.egg_alt_outlined,
                ),
                MetricCard(
                  title: tr.caloriesToday,
                  value: '${state.nutritionGoal.calories} kcal',
                  icon: Icons.local_fire_department,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Card(
              child: ListTile(
                onTap: () => context.push(AppRoutes.exercises),
                leading: const Icon(Icons.menu_book_outlined, color: AppColors.primaryDark),
                title: Text(tr.exerciseLibrary),
                subtitle: Text(tr.exerciseLibrarySubtitle),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
