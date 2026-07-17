import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../controllers/app_controller.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trazofitControllerProvider);
    final profile = state.profile;
    final nextRoutine = state.routines.isNotEmpty ? state.routines.first : null;
    final adherence =
        ref.read(trazofitControllerProvider.notifier).habitAdherenceLast7Days();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trazofit'),
        actions: [
          IconButton(
            tooltip: 'Ejercicios',
            onPressed: () => context.push(AppRoutes.exercises),
            icon: const Icon(Icons.search),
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
                        'Hola, ${profile?.displayName ?? 'atleta'}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        profile?.goal.guidance ??
                            'Pepe está listo para tu siguiente entreno.',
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
                        'Entreno en curso',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      LinearProgressIndicator(value: state.activeSession!.progress),
                      const SizedBox(height: AppSpacing.md),
                      FilledButton.icon(
                        onPressed: () => context.push(AppRoutes.activeWorkout),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Volver al entreno'),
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
                  final session = await ref
                      .read(trazofitControllerProvider.notifier)
                      .startWorkout(nextRoutine.id);
                  if (context.mounted && session != null) {
                    context.push(AppRoutes.activeWorkout);
                  }
                },
                icon: const Icon(Icons.timer_outlined),
                label: Text('Iniciar ${nextRoutine.name}'),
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
                  title: 'Entrenos semana',
                  value: '${state.weeklyWorkouts}/${profile?.trainingDaysPerWeek ?? 4}',
                  icon: Icons.calendar_month,
                ),
                MetricCard(
                  title: 'Volumen',
                  value: '${state.weeklyVolume.round()} kg',
                  icon: Icons.bar_chart,
                ),
                MetricCard(
                  title: 'Adherencia',
                  value: '${(adherence * 100).round()}%',
                  icon: Icons.check_circle,
                ),
                MetricCard(
                  title: 'Calorías',
                  value: '${state.nutritionGoal.calories}',
                  icon: Icons.local_fire_department,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            const AppSectionHeader(
              title: 'Accesos rápidos',
              subtitle: 'Lo que más se usa en el gimnasio, a un toque.',
            ),
            const SizedBox(height: AppSpacing.md),
            _QuickAction(
              icon: Icons.fitness_center,
              title: 'Rutinas',
              subtitle: 'Crear, editar o iniciar',
              onTap: () => context.go(AppRoutes.routines),
            ),
            _QuickAction(
              icon: Icons.menu_book,
              title: 'Biblioteca de ejercicios',
              subtitle: 'Técnica, errores y récords',
              onTap: () => context.push(AppRoutes.exercises),
            ),
            _QuickAction(
              icon: Icons.restaurant,
              title: 'Nutrición básica',
              subtitle: 'Macros y peso corporal',
              onTap: () => context.push(AppRoutes.nutrition),
            ),
            _QuickAction(
              icon: Icons.restaurant_menu,
              title: 'Recetas fitness',
              subtitle: 'Ideas rápidas para desayunos, almuerzos y cenas',
              onTap: () => context.go(AppRoutes.recipes),
            ),
            _QuickAction(
              icon: Icons.groups_2_outlined,
              title: 'Feed de entrenos',
              subtitle: 'Lo que compartes tú y la gente que sigues',
              onTap: () => context.push(AppRoutes.feed),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: AppColors.primaryDark),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
