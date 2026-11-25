import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trazofitControllerProvider);
    final sessions = state.completedSessions;
    final language = state.profile?.exerciseLanguage.code ?? 'es';

    return Scaffold(
      appBar: AppBar(title: const Text('Historial')),
      body: SafeArea(
        child: sessions.isEmpty
            ? const EmptyState(
                title: 'Aún no hay entrenamientos',
                message:
                    'Cuando termines tu primera sesión, aquí verás volumen, récords y progresión.',
              )
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: MetricCard(
                          title: 'Entrenos semana',
                          value: '${state.weeklyWorkouts}',
                          icon: Icons.calendar_month_outlined,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: MetricCard(
                          title: 'Volumen semana',
                          value: '${state.weeklyVolume.round()} kg',
                          icon: Icons.bar_chart_outlined,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const AppSectionHeader(
                    title: 'Tus sesiones',
                    subtitle: 'Cada entreno queda guardado con duración, volumen y PRs.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ...sessions.map(
                    (session) => Card(
                      margin: const EdgeInsets.only(bottom: AppSpacing.md),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => context.push('/workout/summary/${session.id}'),
                        child: Column(
                          children: [
                            if (session.photoPath.isNotEmpty)
                              Image.file(
                                File(session.photoPath),
                                height: 140,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                              ),
                            ListTile(
                              title: Text(session.routineName),
                              subtitle: Text(
                                '${session.startedAt.day}/${session.startedAt.month}/${session.startedAt.year} · ${formatDuration(session.elapsed)} · ${session.totalVolume.round()} kg',
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${session.personalRecords.length} PR',
                                    style: const TextStyle(
                                      color: AppColors.primaryDark,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    session.privacy.label,
                                    style: Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                            if (session.comment.trim().isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.md,
                                  0,
                                  AppSpacing.md,
                                  AppSpacing.md,
                                ),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    session.comment,
                                    style: Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const AppSectionHeader(title: 'Récords personales'),
                  const SizedBox(height: AppSpacing.md),
                  ...state.exercises.map((exercise) {
                    final pr = ref
                        .read(trazofitControllerProvider.notifier)
                        .personalRecordForExercise(exercise.id);
                    if (pr == null) {
                      return const SizedBox.shrink();
                    }
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(exercise.nameForLanguage(language)),
                      subtitle: Text(
                        '${pr.weightKg.toStringAsFixed(1)} kg x ${pr.reps}',
                      ),
                      trailing: Text(
                        '${pr.volume.round()} kg',
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    );
                  }),
                ],
              ),
      ),
    );
  }
}
