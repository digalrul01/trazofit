import 'dart:io';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/ble/okok_scale_service.dart';
import '../../../../core/export/data_export_sheet.dart';
import '../../../../core/formatting/app_number_format.dart';
import '../../../../core/import/hevy_csv_importer.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../core/widgets/muscle_map_widget.dart';
import '../../../../core/workout/muscle_heatmap_logic.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';
import '../../../onboarding/presentation/pages/hevy_import_page.dart';
import '../../../reports/presentation/pages/monthly_report_page.dart';
import '../../../workout_session/domain/workout_celebration_logic.dart';

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _confirmDeleteAllHistory(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final tr = context.tr;
    final sessionsCount =
        ref.read(trazofitControllerProvider).completedSessions.length;
    if (sessionsCount <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr.noHistoryToDelete)));
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr.deleteAllHistoryConfirmTitle),
        content: Text(tr.deleteAllHistoryConfirmBody(sessionsCount)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(tr.cancel),
          ),
          FilledButton(
            key: const ValueKey('confirm_delete_all_history_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(tr.deleteAllHistoryConfirmBtn),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final deleted = await ref
        .read(trazofitControllerProvider.notifier)
        .deleteAllWorkoutHistory();
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(tr.allHistoryDeletedSuccess(deleted))));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr.historyTitle),
        actions: [
          IconButton(
            tooltip: context.tr.monthlyReportTitle,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const MonthlyReportPage(),
              ),
            ),
            icon: const Icon(Icons.assessment_outlined),
          ),
          IconButton(
            tooltip: context.tr.hevyImportTitle,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const HevyImportPage()),
            ),
            icon: const Icon(Icons.upload_file_rounded),
          ),
          IconButton(
            tooltip: context.tr.exportDataTitle,
            onPressed: () => showDataExportSheet(context, ref),
            icon: const Icon(Icons.file_download_outlined),
          ),
          PopupMenuButton<String>(
            key: const ValueKey('history_more_menu'),
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'delete_hevy_imports') {
                confirmAndDeleteHevyImports(context, ref);
              } else if (value == 'delete_all_history') {
                _confirmDeleteAllHistory(context, ref);
              }
            },
            itemBuilder: (ctx) {
              final errorColor = Theme.of(ctx).colorScheme.error;
              return [
                PopupMenuItem<String>(
                  value: 'delete_hevy_imports',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_sweep_outlined,
                        size: 18,
                        color: errorColor,
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          context.tr.deleteHevyImportsAction,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: errorColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuItem<String>(
                  key: const ValueKey('history_delete_all_menu_item'),
                  value: 'delete_all_history',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_forever_outlined,
                        size: 18,
                        color: errorColor,
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          context.tr.deleteAllHistoryAction,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: errorColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ];
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(94),
          child: Container(
            margin: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              10,
              AppSpacing.lg,
              12,
            ),
            decoration: AppDecorations.subtleBox(
              context,
              color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
              radius: 14,
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: AppDecorations.accentInk(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? AppColors.ink : AppColors.ink,
                  width: 1.5,
                ),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              labelColor: AppDecorations.onLime(context),
              unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
              dividerColor: Colors.transparent,
              tabs: [
                Tab(
                  icon: const Icon(Icons.fitness_center_rounded, size: 18),
                  text: context.tr.tabWorkouts,
                ),
                Tab(
                  icon: const Icon(Icons.monitor_weight_rounded, size: 18),
                  text: context.tr.tabBodyWeight,
                ),
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabController,
          children: [
            // TAB 1: Historial de entrenamientos
            const _WorkoutsHistoryView(),

            // TAB 2: Evolución de peso corporal
            const _BodyWeightHistoryView(),
          ],
        ),
      ),
    );
  }
}

/// Vista de Entrenamientos
class _WorkoutsHistoryView extends ConsumerStatefulWidget {
  const _WorkoutsHistoryView();

  @override
  ConsumerState<_WorkoutsHistoryView> createState() =>
      _WorkoutsHistoryViewState();
}

class _WorkoutsHistoryViewState extends ConsumerState<_WorkoutsHistoryView> {
  int _weekOffset = 0;

  String _formatWeekRange(DateTime start, DateTime end, AppTranslations tr) {
    final sMonth = tr.shortMonthNames[start.month - 1];
    final eMonth = tr.shortMonthNames[end.month - 1];
    if (start.month == end.month) {
      return tr.isEnglish
          ? '$sMonth ${start.day}–${end.day}'
          : '${start.day}–${end.day} $sMonth';
    }
    return tr.isEnglish
        ? '$sMonth ${start.day} – $eMonth ${end.day}'
        : '${start.day} $sMonth – ${end.day} $eMonth';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
    final tr = ref.watch(appTranslationsProvider);
    final sessions = state.completedSessions;
    final language = state.profile?.exerciseLanguage.code ?? 'es';
    final nowLocal = clock.now().toLocal();
    final selectedRef = DateTime(
      nowLocal.year,
      nowLocal.month,
      nowLocal.day + (_weekOffset * 7),
      12,
    );
    final bounds = calendarWeekBounds(selectedRef);
    final rangeText = _formatWeekRange(bounds.start, bounds.end, tr);
    final weekLabel = _weekOffset == 0
        ? tr.historyWeekCurrentBadge(rangeText)
        : tr.historyWeekPastBadge(rangeText);
    final hasOlderSessions = sessions.any(
      (s) => (s.completedAt ?? s.startedAt).toLocal().isBefore(bounds.start),
    );
    final displayedWorkouts = _weekOffset == 0
        ? state.weeklyWorkouts
        : state.weeklyWorkoutsAt(referenceDate: selectedRef);
    final displayedVolume = _weekOffset == 0
        ? state.weeklyVolume
        : state.weeklyVolumeAt(referenceDate: selectedRef);

    return ListView(
      key: const ValueKey('history_workouts_list'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        120,
      ),
      children: [
        if (sessions.isNotEmpty) ...[
          _HistoryWeekSelector(
            label: weekLabel,
            canGoPrevious: hasOlderSessions,
            canGoNext: _weekOffset < 0,
            onPrevious: () => setState(() => _weekOffset--),
            onNext: () => setState(() => _weekOffset++),
            onResetCurrent: _weekOffset < 0
                ? () => setState(() => _weekOffset = 0)
                : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: MetricCard(
                  title: context.tr.weeklyWorkouts,
                  value: '$displayedWorkouts',
                  icon: Icons.calendar_month_outlined,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: MetricCard(
                  title: tr.weeklyVolumeTitle,
                  value:
                      '${formatGroupedInt(displayedVolume.round(), isEnglish: tr.isEnglish)} kg',
                  icon: Icons.bar_chart_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        WorkoutConsistencyHeatMap(sessions: sessions),
        const SizedBox(height: AppSpacing.sm),
        WeeklyMuscleHeatmapCard(
          sessions: sessions,
          exercises: state.exercises,
          referenceDate: _weekOffset == 0 ? null : selectedRef,
          isPastWeek: _weekOffset < 0,
        ),
        const SizedBox(height: AppSpacing.md),
        if (sessions.isEmpty)
          EmptyState(
            title: context.tr.noWorkoutsTitle,
            message: context.tr.noWorkoutsMsg,
          )
        else ...[
          AppSectionHeader(
            title: tr.yourSessionsTitle,
            subtitle: tr.yourSessionsSubtitle,
            action: Container(
              key: const ValueKey('history_all_sessions_count'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: AppDecorations.subtleBox(
                context,
                color: AppDecorations.progressTrack(context),
                radius: 999,
              ),
              child: Text(
                tr.allSessionsCountLabel(sessions.length),
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...sessions.map((session) {
            final sessionPrs = sessionPersonalRecordsFor(session, sessions);
            final isFromHevy = isHevyImportedSession(
              session,
              routines: state.routines,
            );
            return Card(
              key: ValueKey('history_session_${session.id}'),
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
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ListTile(
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              session.routineName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isFromHevy) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: AppDecorations.subtleBox(
                                context,
                                color: AppDecorations.tokens(
                                  context,
                                ).surfaceElevated,
                                radius: 6,
                              ),
                              child: Text(
                                'Hevy',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      subtitle: Text(
                        '${session.startedAt.toLocal().day}/${session.startedAt.toLocal().month}/${session.startedAt.toLocal().year} · ${formatDuration(session.elapsed)} · ${formatGroupedInt(session.totalVolume.round(), isEnglish: tr.isEnglish)} kg',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: AppColors.dataLime,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface.withValues(alpha: 0.45),
                                    width: 1,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 5),
                              Icon(
                                Icons.emoji_events_outlined,
                                size: 15,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '${sessionPrs.length} PR',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.onSurface,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            key: ValueKey(
                              'delete_history_session_${session.id}',
                            ),
                            tooltip: tr.deleteSessionAction,
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            onPressed: () => _confirmDeleteSingleSession(
                              context,
                              ref,
                              session,
                              tr,
                            ),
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
            );
          }),
          const SizedBox(height: AppSpacing.xl),
          AppSectionHeader(
            title: context.tr.isEnglish
                ? 'Personal records'
                : 'Récords personales',
          ),
          const SizedBox(height: AppSpacing.md),
          ...state.exercises.map((exercise) {
            final pr = ref
                .read(trazofitControllerProvider.notifier)
                .personalRecordForExercise(exercise.id);
            if (pr == null || pr.weightKg <= 0) {
              return const SizedBox.shrink();
            }
            final isEn = context.tr.isEnglish;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(exercise.nameForLanguage(language)),
              subtitle: Text(
                '${context.tr.setVolumeShortLabel}: ${formatGroupedInt(pr.volume.round(), isEnglish: isEn)} kg',
              ),
              trailing: Text(
                '${formatWeightKg(pr.weightKg, isEnglish: isEn)} × ${pr.reps}',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            );
          }),
        ],
      ],
    );
  }

  Future<void> _confirmDeleteSingleSession(
    BuildContext context,
    WidgetRef ref,
    WorkoutSession session,
    AppTranslations tr,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr.deleteSessionConfirmTitle),
        content: Text(tr.deleteSessionConfirmBody(session.routineName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(tr.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(tr.deleteSessionAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final ok = await ref
        .read(trazofitControllerProvider.notifier)
        .deleteWorkoutSession(session.id);
    if (ok && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr.sessionDeletedSuccess)));
    }
  }
}

/// Tarjeta Heat Map de constancia de gimnasio (últimos 3 meses)
Map<String, List<WorkoutSession>> _groupSessionsByLocalDay(
  List<WorkoutSession> sessions,
  DateTime periodStart,
  DateTime periodEnd,
) {
  final sessionsByDay = <String, List<WorkoutSession>>{};
  for (final session in sessions) {
    final d = session.startedAt.toLocal();
    final localDay = DateTime(d.year, d.month, d.day);
    if (!localDay.isBefore(periodStart) && !localDay.isAfter(periodEnd)) {
      final key = dateKey(localDay);
      sessionsByDay.putIfAbsent(key, () => []).add(session);
    }
  }
  return sessionsByDay;
}

class WorkoutConsistencyHeatMap extends StatelessWidget {
  const WorkoutConsistencyHeatMap({
    super.key,
    required this.sessions,
    this.referenceDate,
  });

  final List<WorkoutSession> sessions;
  final DateTime? referenceDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tr = context.tr;
    final now = referenceDate ?? clock.now();
    final today = DateTime(now.year, now.month, now.day);

    // Últimos 3 meses en orden cronológico (izquierda -> derecha)
    final months = List.generate(3, (index) {
      final offset = index - 2;
      return DateTime(today.year, today.month + offset, 1);
    });
    final periodStart = months.first;
    final periodEnd = DateTime(months.last.year, months.last.month + 1, 0);
    final sessionsByDay = _groupSessionsByLocalDay(
      sessions,
      periodStart,
      periodEnd,
    );

    final trainedDaysCount = sessionsByDay.length;
    final restCellColor = isDark
        ? AppColors.darkSurfaceElevated
        : AppColors.lightProgressTrack;
    final futureCellColor = isDark
        ? AppColors.darkSurface
        : AppColors.lightProgressTrack.withValues(alpha: 0.45);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const ValueKey('consistency_heatmap_card'),
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => _WorkoutConsistencyCalendarPage(
                sessions: sessions,
                referenceDate: referenceDate,
              ),
            ),
          );
        },
        child: Container(
          decoration: AppDecorations.primaryCard(context),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      tr.consistencyTitle,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: AppDecorations.limePill(context, radius: 999),
                    child: Text(
                      tr.workoutsIn3Months(trainedDaysCount),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: AppDecorations.onLime(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var m = 0; m < months.length; m++) ...[
                    if (m > 0) const SizedBox(width: 10),
                    Expanded(
                      child: _MonthHeatMapBlock(
                        monthStart: months[m],
                        monthLabel: tr.shortMonthNames[months[m].month - 1],
                        today: today,
                        sessionsByDay: sessionsByDay,
                        trainedColor: AppColors.dataLime,
                        restColor: restCellColor,
                        futureColor: futureCellColor,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _ConsistencyLegendRow(
                      trainedColor: AppColors.dataLime,
                      restColor: restCellColor,
                    ),
                  ),
                  Text(
                    tr.consistencyExploreAction,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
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

class _ConsistencyLegendRow extends StatelessWidget {
  const _ConsistencyLegendRow({
    required this.trainedColor,
    required this.restColor,
  });

  final Color trainedColor;
  final Color restColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tr = context.tr;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: trainedColor,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          tr.trainedLegend,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 14),
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: restColor,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          tr.restLegend,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _WorkoutConsistencyCalendarPage extends StatefulWidget {
  const _WorkoutConsistencyCalendarPage({
    required this.sessions,
    this.referenceDate,
  });

  final List<WorkoutSession> sessions;
  final DateTime? referenceDate;

  @override
  State<_WorkoutConsistencyCalendarPage> createState() =>
      _WorkoutConsistencyCalendarPageState();
}

class _WorkoutConsistencyCalendarPageState
    extends State<_WorkoutConsistencyCalendarPage> {
  late int _selectedYear;
  late int _minYear;
  late int _maxYear;
  late List<int> _yearChips;

  @override
  void initState() {
    super.initState();
    final now = widget.referenceDate ?? clock.now();
    final sessionYears = widget.sessions
        .map((s) => s.startedAt.toLocal().year)
        .toSet();
    final earliestYear = sessionYears.isEmpty
        ? now.year - 2
        : sessionYears.reduce((a, b) => a < b ? a : b);
    final latestYear = sessionYears.isEmpty
        ? now.year
        : sessionYears.reduce((a, b) => a > b ? a : b);

    _maxYear = latestYear > now.year ? latestYear : now.year;
    _minYear = earliestYear < now.year - 5 ? earliestYear : now.year - 5;
    _selectedYear = now.year;
    _yearChips = {...sessionYears, now.year}.toList()
      ..sort((a, b) => b.compareTo(a));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tr = context.tr;
    final now = widget.referenceDate ?? clock.now();
    final today = DateTime(now.year, now.month, now.day);

    final periodStart = DateTime(_selectedYear, 1, 1);
    final periodEnd = DateTime(_selectedYear, 12, 31);
    final sessionsByDay = _groupSessionsByLocalDay(
      widget.sessions,
      periodStart,
      periodEnd,
    );
    final trainedDaysCount = sessionsByDay.length;

    final restCellColor = isDark
        ? AppColors.darkSurfaceElevated
        : AppColors.lightProgressTrack;
    final futureCellColor = isDark
        ? AppColors.darkSurface
        : AppColors.lightProgressTrack.withValues(alpha: 0.45);
    final months = List.generate(
      12,
      (index) => DateTime(_selectedYear, index + 1, 1),
    );

    return Scaffold(
      key: const ValueKey('consistency_calendar_page'),
      appBar: AppBar(title: Text(tr.consistencyTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Container(
            decoration: AppDecorations.primaryCard(context),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      key: const ValueKey('consistency_prev_year'),
                      tooltip: tr.previousYearTooltip,
                      onPressed: _selectedYear > _minYear
                          ? () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedYear--);
                            }
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Text(
                      '$_selectedYear',
                      key: const ValueKey('consistency_selected_year'),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('consistency_next_year'),
                      tooltip: tr.nextYearTooltip,
                      onPressed: _selectedYear < _maxYear
                          ? () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedYear++);
                            }
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: AppDecorations.limePill(context, radius: 999),
                      child: Text(
                        tr.workoutsInYear(trainedDaysCount, _selectedYear),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: AppDecorations.onLime(context),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_yearChips.length > 1) ...[
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var i = 0; i < _yearChips.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          _YearChoiceChip(
                            year: _yearChips[i],
                            selected: _yearChips[i] == _selectedYear,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedYear = _yearChips[i]);
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                _ConsistencyLegendRow(
                  trainedColor: AppColors.dataLime,
                  restColor: restCellColor,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            decoration: AppDecorations.primaryCard(context),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var row = 0; row < 4; row++) ...[
                  if (row > 0) const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var col = 0; col < 3; col++) ...[
                        if (col > 0) const SizedBox(width: 12),
                        Expanded(
                          child: _MonthHeatMapBlock(
                            monthStart: months[row * 3 + col],
                            monthLabel: tr.shortMonthNames[row * 3 + col],
                            today: today,
                            sessionsByDay: sessionsByDay,
                            trainedColor: AppColors.dataLime,
                            restColor: restCellColor,
                            futureColor: futureCellColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
                if (trainedDaysCount == 0) ...[
                  const SizedBox(height: 16),
                  Text(
                    tr.noWorkoutsInYear(_selectedYear),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _YearChoiceChip extends StatelessWidget {
  const _YearChoiceChip({
    required this.year,
    required this.selected,
    required this.onTap,
  });

  final int year;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = selected
        ? (isDark ? AppColors.darkTextPrimary : AppColors.primary)
        : (isDark
              ? AppColors.darkSurfaceElevated
              : theme.colorScheme.surfaceContainerLow);
    final fgColor = selected
        ? (isDark ? AppColors.ink : AppColors.onPrimary)
        : theme.colorScheme.onSurface;
    return InkWell(
      key: ValueKey('consistency_year_chip_$year'),
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? bgColor
                : theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
        child: Text(
          '$year',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: fgColor,
          ),
        ),
      ),
    );
  }
}

class _MonthHeatMapBlock extends StatelessWidget {
  const _MonthHeatMapBlock({
    required this.monthStart,
    required this.monthLabel,
    required this.today,
    required this.sessionsByDay,
    required this.trainedColor,
    required this.restColor,
    required this.futureColor,
  });

  final DateTime monthStart;
  final String monthLabel;
  final DateTime today;
  final Map<String, List<WorkoutSession>> sessionsByDay;
  final Color trainedColor;
  final Color restColor;
  final Color futureColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final daysInMonth = DateTime(monthStart.year, monthStart.month + 1, 0).day;
    final leadingEmpty = monthStart.weekday - 1; // Lun=0 ... Dom=6
    final totalSlots = leadingEmpty + daysInMonth;
    final weekRows = (totalSlots / 7).ceil();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          monthLabel,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        for (var row = 0; row < weekRows; row++) ...[
          if (row > 0) const SizedBox(height: 3),
          Row(
            children: [
              for (var col = 0; col < 7; col++) ...[
                if (col > 0) const SizedBox(width: 3),
                Expanded(
                  child: _buildCell(
                    context,
                    slotIndex: row * 7 + col,
                    leadingEmpty: leadingEmpty,
                    daysInMonth: daysInMonth,
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildCell(
    BuildContext context, {
    required int slotIndex,
    required int leadingEmpty,
    required int daysInMonth,
  }) {
    final dayNumber = slotIndex - leadingEmpty + 1;
    if (dayNumber < 1 || dayNumber > daysInMonth) {
      return const AspectRatio(aspectRatio: 1, child: SizedBox.shrink());
    }

    final cellDate = DateTime(monthStart.year, monthStart.month, dayNumber);
    final key = dateKey(cellDate);
    final daySessions = sessionsByDay[key];
    final hasWorkout = daySessions != null && daySessions.isNotEmpty;
    final isFuture = cellDate.isAfter(today);

    final color = hasWorkout
        ? trainedColor
        : (isFuture ? futureColor : restColor);

    final box = AspectRatio(
      aspectRatio: 1,
      child: Container(
        key: ValueKey('heatmap_day_$key'),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );

    if (!hasWorkout) {
      return box;
    }

    final routineNames = daySessions
        .map((s) => s.routineName)
        .toSet()
        .join(', ');
    final dateText =
        '${cellDate.day.toString().padLeft(2, '0')}/${cellDate.month.toString().padLeft(2, '0')}/${cellDate.year}';
    final message = '$dateText · $routineNames';

    return Tooltip(
      message: message,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          final messenger = ScaffoldMessenger.maybeOf(context);
          messenger?.hideCurrentSnackBar();
          messenger?.showSnackBar(
            SnackBar(
              content: Text(message),
              duration: const Duration(seconds: 2),
            ),
          );
        },
        child: box,
      ),
    );
  }
}

class _HistoryWeekSelector extends StatelessWidget {
  const _HistoryWeekSelector({
    required this.label,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.onPrevious,
    required this.onNext,
    this.onResetCurrent,
  });

  final String label;
  final bool canGoPrevious;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback? onResetCurrent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tr = context.tr;
    return Padding(
      key: const ValueKey('history_week_selector'),
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        children: [
          IconButton(
            key: const ValueKey('history_prev_week_btn'),
            tooltip: tr.previousWeekTooltip,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
            iconSize: 20,
            onPressed: canGoPrevious ? onPrevious : null,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onResetCurrent,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                child: Tooltip(
                  message: onResetCurrent != null
                      ? tr.resetToCurrentWeekTooltip
                      : '',
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('history_next_week_btn'),
            tooltip: tr.nextWeekTooltip,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
            iconSize: 20,
            onPressed: canGoNext ? onNext : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta neobrutalista de mapa de calor muscular semanal (Lun–Dom)
class WeeklyMuscleHeatmapCard extends StatelessWidget {
  const WeeklyMuscleHeatmapCard({
    super.key,
    required this.sessions,
    required this.exercises,
    this.referenceDate,
    this.isPastWeek = false,
  });

  final List<WorkoutSession> sessions;
  final List<Exercise> exercises;
  final DateTime? referenceDate;
  final bool isPastWeek;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tr = context.tr;
    final result = calculateWeeklyMuscleHeatmap(
      sessions,
      exercises: exercises,
      now: referenceDate,
    );

    return Container(
      decoration: AppDecorations.primaryCard(context),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr.weeklyMuscleHeatmapTitle,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: result.hasData
                    ? AppDecorations.limePill(context, radius: 999)
                    : AppDecorations.subtleBox(
                        context,
                        color: AppDecorations.progressTrack(context),
                        radius: 999,
                      ),
                child: Text(
                  tr.effectiveSetsCountLabel(result.effectiveSetsCount),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: result.hasData
                        ? AppDecorations.onLime(context)
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          MuscleMapWidget(
            heatmapLevels: result.regionLevels,
            height: 165,
            showLegend: true,
            showViewLabels: true,
          ),
          const SizedBox(height: AppSpacing.md),
          if (!result.hasData)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm + 2),
              decoration: AppDecorations.subtleBox(
                context,
                color: AppDecorations.progressTrack(context),
                radius: 12,
              ),
              child: Text(
                isPastWeek
                    ? tr.weeklyMuscleHeatmapPastEmpty
                    : tr.weeklyMuscleHeatmapEmpty,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else ...[
            if (result.topGroups.isNotEmpty) ...[
              Text(
                tr.topMusclesThisWeek,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: 6,
                children: result.topGroups.map((summary) {
                  final eqLabel = formatCompactLocaleNumber(
                    summary.equivalentSets,
                    decimals: 1,
                    isEnglish: tr.isEnglish,
                  );
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: AppDecorations.subtleBox(
                      context,
                      color: AppDecorations.progressTrack(context),
                      radius: 10,
                    ),
                    child: Text(
                      '${tr.muscleGroupLocalized(summary.group)} · $eqLabel',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            if (result.underworkedGroups.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${tr.unstimulatedMusclesThisWeek}: ${result.underworkedGroups.take(4).map(tr.muscleGroupLocalized).join(', ')}${result.underworkedGroups.length > 4 ? '…' : ''}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Vista de Evolución de Peso Corporal con fl_chart
class _BodyWeightHistoryView extends ConsumerStatefulWidget {
  const _BodyWeightHistoryView();

  @override
  ConsumerState<_BodyWeightHistoryView> createState() =>
      _BodyWeightHistoryViewState();
}

class _BodyWeightHistoryViewState
    extends ConsumerState<_BodyWeightHistoryView> {
  String _rangeFilter = '1M'; // '1M', '3M', 'Todo'
  late OkokScaleNotifier _scaleNotifier;

  @override
  void initState() {
    super.initState();
    _scaleNotifier = ref.read(okokScaleServiceProvider.notifier);
  }

  @override
  void dispose() {
    try {
      _scaleNotifier.stopListening();
    } catch (_) {}
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final state = ref.watch(trazofitControllerProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final bleState = ref.watch(okokScaleServiceProvider);
    final notificationForeground = theme.colorScheme.onPrimary;
    final notificationBackground = theme.colorScheme.primary;

    // Escuchar lecturas estabilizadas de la báscula BLE para guardado automático
    ref.listen<OkokScaleState>(okokScaleServiceProvider, (prev, next) async {
      if (!mounted) return;
      final tr = context.tr;
      final messenger = ScaffoldMessenger.of(context);

      if (next.status == OkokScaleStatus.stabilized &&
          next.currentReading != null) {
        final weight = next.currentReading!.weightKg;
        await HapticFeedback.heavyImpact();
        await controller.addBodyWeight(
          weight,
          notes: tr.scaleBleNotes,
          date: DateTime.now(),
        );
        if (mounted) {
          _scaleNotifier.markAsSaved();
          messenger.showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: notificationForeground,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    tr.scaleWeightSaved(
                      formatLocaleDecimal(
                        weight,
                        decimals: 2,
                        isEnglish: tr.isEnglish,
                      ),
                    ),
                    style: TextStyle(color: notificationForeground),
                  ),
                ],
              ),
              backgroundColor: notificationBackground,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      } else if (next.status == OkokScaleStatus.bluetoothDisabled &&
          prev?.status != OkokScaleStatus.bluetoothDisabled) {
        if (mounted) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(tr.scaleBluetoothOff),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } else if (next.status == OkokScaleStatus.permissionDenied &&
          prev?.status != OkokScaleStatus.permissionDenied) {
        if (mounted) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(tr.scalePermissionDenied),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    });

    // Métricas ordenadas cronológicamente
    final allMetrics = [...state.bodyMetrics]
      ..sort((a, b) => a.day.compareTo(b.day));

    final double? currentWeight = () {
      if (allMetrics.isNotEmpty) {
        final lastW = allMetrics.last.weightKg;
        if (lastW > 0 && !lastW.isNaN && !lastW.isInfinite) return lastW;
      }
      final profileW = state.profile?.weightKg;
      if (profileW != null &&
          profileW > 0 &&
          !profileW.isNaN &&
          !profileW.isInfinite) {
        return profileW;
      }
      return null;
    }();

    final weeklyChange = _calculateWeeklyChange(allMetrics);

    // Filtrar según el rango seleccionado
    final filteredMetrics = _filterByRange(allMetrics, _rangeFilter);

    return ListView(
      key: const ValueKey('history_workouts_list'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        120,
      ),
      children: [
        // 1. Tarjeta resumen: Peso actual + Cambio semanal + Botón registrar + Botón Báscula BLE
        _WeightHeroCard(
          currentWeight: currentWeight,
          hasRecords: allMetrics.isNotEmpty,
          weeklyChange: weeklyChange,
          onAddWeight: () => _openWeightDialog(context, controller),
          isDark: isDark,
          isBleListening: bleState.isListening,
          onToggleBle: () => _scaleNotifier.toggleListening(),
        ),
        const SizedBox(height: AppSpacing.md),

        // 1.1 Banner de estado activo de la báscula BLE
        if (bleState.isListening) ...[
          _BleScaleBanner(
            bleState: bleState,
            onStop: () => _scaleNotifier.stopListening(),
            isDark: isDark,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],

        // 2. Filtros de rango: 1M, 3M, Todo
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr.weightEvolution,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: [
                  const ButtonSegment(value: '1M', label: Text('1M')),
                  const ButtonSegment(value: '3M', label: Text('3M')),
                  ButtonSegment(
                    value: 'Todo',
                    label: Text(context.tr.isEnglish ? 'All' : 'Todo'),
                  ),
                ],
                selected: {_rangeFilter},
                onSelectionChanged: (val) {
                  setState(() => _rangeFilter = val.first);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // 3. Gráfica de línea suavizada (LineChart)
        Container(
          decoration: AppDecorations.primaryCard(context),
          padding: const EdgeInsets.fromLTRB(10, 24, 20, 16),
          height: 240,
          child: filteredMetrics.length < 2
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.show_chart_rounded,
                        size: 38,
                        color: theme.colorScheme.primary.withValues(alpha: 0.4),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        filteredMetrics.isEmpty
                            ? (context.tr.isEnglish
                                  ? 'No weight records'
                                  : 'No hay registros de peso')
                            : (context.tr.isEnglish
                                  ? 'Log at least 2 weights to see the curve'
                                  : 'Registra al menos 2 pesos para ver la curva'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.tr.isEnglish
                            ? 'Tap "+ Manual" to start.'
                            : 'Pulsa "+ Manual" para empezar.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                )
              : _WeightLineChart(metrics: filteredMetrics, isDark: isDark),
        ),
        const SizedBox(height: AppSpacing.xl),

        // 4. Historial de registros (con opción de editar y borrar)
        Row(
          children: [
            Expanded(
              child: Text(
                '${context.tr.isEnglish ? 'Logged entries' : 'Registros guardados'} (${allMetrics.length})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => _openWeightDialog(context, controller),
              icon: const Icon(Icons.add, size: 16),
              label: Text(context.tr.isEnglish ? 'Add' : 'Añadir'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),

        if (allMetrics.isEmpty)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(child: Text('Aún no has registrado ningún peso.')),
          )
        else
          ...allMetrics.reversed.map((metric) {
            return _WeightRecordTile(
              metric: metric,
              onEdit: () => _openWeightDialog(
                context,
                controller,
                initialWeight: metric.weightKg,
                initialDate: DateTime.tryParse(metric.day),
                initialNotes: metric.notes,
                isEditing: true,
              ),
              onDelete: () => _confirmDeleteWeight(context, controller, metric),
              isDark: isDark,
            );
          }),
      ],
    );
  }

  List<BodyMetric> _filterByRange(List<BodyMetric> metrics, String range) {
    if (range == 'Todo' || metrics.isEmpty) return metrics;
    try {
      final now = DateTime.now();
      final cutoffDays = range == '1M' ? 30 : 90;
      final cutoffDate = now.subtract(Duration(days: cutoffDays));

      return metrics.where((m) {
        final date = DateTime.tryParse(m.day);
        if (date == null) return false;
        return date.isAfter(cutoffDate) || date.isAtSameMomentAs(cutoffDate);
      }).toList();
    } catch (_) {
      return metrics;
    }
  }

  double? _calculateWeeklyChange(List<BodyMetric> sorted) {
    if (sorted.length < 2) return null;
    try {
      final latest = sorted.last;
      final latestDate = DateTime.tryParse(latest.day) ?? DateTime.now();
      final targetPastDate = latestDate.subtract(const Duration(days: 7));

      BodyMetric? bestMatch;
      int minDiff = 999999;
      for (final m in sorted) {
        if (m.day == latest.day) continue;
        final d = DateTime.tryParse(m.day);
        if (d == null) continue;
        final diff = (d.difference(targetPastDate).inDays).abs();
        if (diff < minDiff && diff <= 10) {
          minDiff = diff;
          bestMatch = m;
        }
      }

      if (bestMatch != null) {
        final change = latest.weightKg - bestMatch.weightKg;
        return (change.isNaN || change.isInfinite) ? null : change;
      }
      final change = latest.weightKg - sorted[sorted.length - 2].weightKg;
      return (change.isNaN || change.isInfinite) ? null : change;
    } catch (_) {
      return null;
    }
  }

  Future<void> _openWeightDialog(
    BuildContext context,
    TrazofitController controller, {
    double? initialWeight,
    DateTime? initialDate,
    String initialNotes = '',
    bool isEditing = false,
  }) async {
    final weightCtrl = TextEditingController(
      text: initialWeight == null
          ? ''
          : formatLocaleDecimal(
              initialWeight,
              decimals: 2,
              isEnglish: context.tr.isEnglish,
            ),
    );
    final notesCtrl = TextEditingController(text: initialNotes);
    DateTime selectedDate = initialDate ?? DateTime.now();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final monthNamesEs = [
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
          final monthNamesEn = [
            'Jan',
            'Feb',
            'Mar',
            'Apr',
            'May',
            'Jun',
            'Jul',
            'Aug',
            'Sep',
            'Oct',
            'Nov',
            'Dec',
          ];
          final monthNames = context.tr.isEnglish ? monthNamesEn : monthNamesEs;
          final dateStr =
              '${selectedDate.day} ${monthNames[selectedDate.month - 1]} ${selectedDate.year}';

          return AlertDialog(
            title: Text(
              isEditing
                  ? (context.tr.isEnglish ? 'Edit weight' : 'Editar peso')
                  : (context.tr.isEnglish
                        ? 'Log body weight'
                        : 'Registrar peso corporal'),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: weightCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: context.tr.isEnglish
                          ? 'Body weight *'
                          : 'Peso corporal *',
                      suffixText: 'kg',
                      hintText: 'Ej. 74.5',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                        locale: Locale(context.tr.language.code),
                      );
                      if (picked != null) {
                        setDialogState(() => selectedDate = picked);
                      }
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(ctx).colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.calendar_today, size: 16),
                              const SizedBox(width: 8),
                              Text(
                                dateStr,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const Icon(Icons.edit, size: 16),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: notesCtrl,
                    decoration: InputDecoration(
                      labelText: context.tr.isEnglish
                          ? 'Notes (optional)'
                          : 'Notas (opcional)',
                      hintText: context.tr.isEnglish
                          ? 'E.g. Fasting, post-workout...'
                          : 'Ej. En ayunas, post-entreno...',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(context.tr.cancel),
              ),
              FilledButton(
                onPressed: () async {
                  final weight =
                      double.tryParse(weightCtrl.text.replaceAll(',', '.')) ??
                      0;
                  if (weight <= 20 || weight >= 350) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          context.tr.isEnglish
                              ? 'Please enter a valid weight.'
                              : 'Por favor, indica un peso válido.',
                        ),
                      ),
                    );
                    return;
                  }

                  await HapticFeedback.mediumImpact();
                  await controller.addBodyWeight(
                    weight,
                    notes: notesCtrl.text.trim(),
                    date: selectedDate,
                  );

                  if (ctx.mounted) {
                    final formattedWeight = formatLocaleDecimal(
                      weight,
                      decimals: 2,
                      isEnglish: context.tr.isEnglish,
                    );
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          context.tr.isEnglish
                              ? 'Weight of $formattedWeight kg saved.'
                              : 'Peso de $formattedWeight kg registrado.',
                        ),
                      ),
                    );
                  }
                },
                child: Text(context.tr.isEnglish ? 'Save' : 'Guardar'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmDeleteWeight(
    BuildContext context,
    TrazofitController controller,
    BodyMetric metric,
  ) async {
    final tr = context.tr;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr.deleteWeightTitle),
        content: Text(
          tr.deleteWeightConfirmBody(
            formatWeightKg(
              metric.weightKg,
              isEnglish: tr.isEnglish,
              decimals: 2,
              trimWhole: false,
            ),
            metric.day,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(tr.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(tr.delete),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await HapticFeedback.selectionClick();
      await controller.deleteBodyMetric(metric.day);
    }
  }
}

/// Tarjeta principal de peso actual y cambio respecto a semana pasada
class _WeightHeroCard extends StatelessWidget {
  const _WeightHeroCard({
    required this.currentWeight,
    required this.hasRecords,
    required this.weeklyChange,
    required this.onAddWeight,
    required this.isDark,
    required this.isBleListening,
    required this.onToggleBle,
  });

  final double? currentWeight;
  final bool hasRecords;
  final double? weeklyChange;
  final VoidCallback onAddWeight;
  final bool isDark;
  final bool isBleListening;
  final VoidCallback onToggleBle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    String changeText;
    Color changeColor;
    IconData changeIcon;

    final isEn = context.tr.isEnglish;
    if (!hasRecords) {
      changeText = isEn ? 'No records' : 'Sin registros';
      changeColor = theme.colorScheme.onSurfaceVariant;
      changeIcon = Icons.remove;
    } else if (weeklyChange == null) {
      changeText = isEn ? 'First entry' : 'Primer registro';
      changeColor = theme.colorScheme.onSurfaceVariant;
      changeIcon = Icons.remove;
    } else if (weeklyChange! > 0) {
      final changeStr = formatLocaleDecimal(
        weeklyChange!,
        decimals: 2,
        isEnglish: isEn,
      );
      changeText = isEn ? '+$changeStr kg this wk' : '+$changeStr kg esta sem.';
      changeColor = theme.colorScheme.primary;
      changeIcon = Icons.arrow_upward_rounded;
    } else if (weeklyChange! < 0) {
      final changeStr = formatLocaleDecimal(
        weeklyChange!,
        decimals: 2,
        isEnglish: isEn,
      );
      changeText = isEn ? '$changeStr kg this wk' : '$changeStr kg esta sem.';
      changeColor = theme.colorScheme.primary;
      changeIcon = Icons.arrow_downward_rounded;
    } else {
      changeText = isEn ? 'No weekly change' : 'Sin cambio semanal';
      changeColor = theme.colorScheme.onSurfaceVariant;
      changeIcon = Icons.remove;
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: AppDecorations.primaryCard(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── 1. Etiqueta ──────────────────────────────────────────────────
          Text(
            context.tr.currentWeight,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          // ── 2. Peso grande + badge de tendencia ──────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                currentWeight != null
                    ? formatLocaleDecimal(
                        currentWeight!,
                        decimals: 2,
                        isEnglish: isEn,
                      )
                    : '--',
                style: theme.textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                'kg',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 10),
              // Badge tendencia semanal
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: changeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(changeIcon, size: 14, color: changeColor),
                    const SizedBox(width: 4),
                    Text(
                      changeText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: changeColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // ── 3. Botones de acción ─────────────────────────────────────────
          Row(
            children: [
              // Botón Báscula BLE (izquierda)
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onToggleBle,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    side: BorderSide(
                      color: isBleListening
                          ? AppColors.water
                          : theme.colorScheme.outline,
                    ),
                    backgroundColor: isBleListening
                        ? AppColors.water.withValues(alpha: 0.12)
                        : null,
                  ),
                  icon: Icon(
                    isBleListening
                        ? Icons.bluetooth_connected_rounded
                        : Icons.bluetooth_rounded,
                    size: 18,
                    color: isBleListening
                        ? AppColors.water
                        : theme.colorScheme.onSurface,
                  ),
                  label: Text(
                    context.tr.scaleBle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: isBleListening
                          ? AppColors.water
                          : theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Botón Registrar peso (derecha)
              Expanded(
                child: FilledButton.icon(
                  onPressed: onAddWeight,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(
                    context.tr.logWeight,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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

/// Banner animado / informativo para la báscula BLE activa
class _BleScaleBanner extends StatelessWidget {
  const _BleScaleBanner({
    required this.bleState,
    required this.onStop,
    required this.isDark,
  });

  final OkokScaleState bleState;
  final VoidCallback onStop;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Color statusColor;
    IconData statusIcon;
    String statusTitle;
    String? statusSubtitle;
    bool showProgress = false;

    switch (bleState.status) {
      case OkokScaleStatus.waiting:
        statusColor = AppColors.water;
        statusIcon = Icons.bluetooth_searching_rounded;
        statusTitle = context.tr.scaleWaiting;
        statusSubtitle = context.tr.isEnglish
            ? 'Step onto the scale to weigh in'
            : 'Súbete a la báscula para medirte';
        showProgress = true;
        break;
      case OkokScaleStatus.measuring:
        statusColor = AppColors.warning;
        statusIcon = Icons.scale_rounded;
        final weightStr = bleState.currentReading != null
            ? formatLocaleDecimal(
                bleState.currentReading!.weightKg,
                decimals: 2,
                isEnglish: context.tr.isEnglish,
              )
            : '--';
        statusTitle = context.tr.scaleMeasuring(weightStr);
        statusSubtitle = context.tr.isEnglish
            ? 'Hold still while measuring...'
            : 'Quédate quieto mientras mide...';
        break;
      case OkokScaleStatus.stabilized:
      case OkokScaleStatus.saved:
        statusColor = AppColors.successGreen;
        statusIcon = Icons.check_circle_rounded;
        final weightStr = bleState.currentReading != null
            ? formatLocaleDecimal(
                bleState.currentReading!.weightKg,
                decimals: 2,
                isEnglish: context.tr.isEnglish,
              )
            : '--';
        statusTitle = context.tr.scaleWeightSaved(weightStr);
        statusSubtitle =
            bleState.currentReading?.impedance != null &&
                bleState.currentReading!.impedance > 0
            ? 'Impedancia: ${bleState.currentReading!.impedance} Ω'
            : null;
        break;
      case OkokScaleStatus.bluetoothDisabled:
        statusColor = theme.colorScheme.error;
        statusIcon = Icons.bluetooth_disabled_rounded;
        statusTitle = context.tr.scaleBluetoothOff;
        break;
      case OkokScaleStatus.permissionDenied:
        statusColor = theme.colorScheme.error;
        statusIcon = Icons.security_rounded;
        statusTitle = context.tr.scalePermissionDenied;
        break;
      case OkokScaleStatus.error:
        statusColor = theme.colorScheme.error;
        statusIcon = Icons.error_outline_rounded;
        statusTitle = bleState.errorMessage ?? 'Error de conexión';
        break;
      case OkokScaleStatus.idle:
        statusColor = theme.colorScheme.onSurfaceVariant;
        statusIcon = Icons.bluetooth_rounded;
        statusTitle = context.tr.scaleBle;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: showProgress
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: statusColor,
                    ),
                  )
                : Icon(statusIcon, size: 18, color: statusColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  statusTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AppColors.lightTextPrimary,
                  ),
                ),
                if (statusSubtitle != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    statusSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            onPressed: onStop,
            tooltip: context.tr.cancel,
            icon: Icon(
              Icons.close_rounded,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Gráfica de línea suavizada de peso con fl_chart
class _WeightLineChart extends StatelessWidget {
  const _WeightLineChart({required this.metrics, required this.isDark});

  final List<BodyMetric> metrics;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final lineColor = AppColors.dataLime;
    final weights = metrics
        .map((m) => m.weightKg)
        .where((w) => !w.isNaN && !w.isInfinite && w > 0)
        .toList();
    if (weights.length < 2) {
      return const SizedBox.shrink();
    }
    final minWeight = weights.reduce(min);
    final maxWeight = weights.reduce(max);
    final yMargin = max(0.5, (maxWeight - minWeight) * 0.2);
    final requestedMinY = max(0.0, minWeight - yMargin);
    final requestedMaxY = maxWeight + yMargin;
    final yInterval = _weightChartInterval(requestedMaxY - requestedMinY);
    final minY = max(
      0.0,
      (requestedMinY / yInterval).floorToDouble() * yInterval -
          yInterval / 2,
    );
    final maxY =
        (requestedMaxY / yInterval).ceilToDouble() * yInterval +
        yInterval / 2;

    final spots = metrics.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.weightKg);
    }).toList();

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            tooltipBorderRadius: BorderRadius.circular(8),
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final index = spot.x.toInt();
                if (index < 0 || index >= metrics.length) return null;
                final m = metrics[index];
                return LineTooltipItem(
                  '${m.day}\n',
                  const TextStyle(color: Colors.white70, fontSize: 11),
                  children: [
                    TextSpan(
                      text: formatWeightKg(
                        spot.y,
                        isEnglish: context.tr.isEnglish,
                        decimals: 2,
                        trimWhole: false,
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                  ],
                );
              }).toList();
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 38,
              interval: yInterval,
              getTitlesWidget: (val, meta) {
                return Text(
                  formatLocaleDecimal(
                    val,
                    decimals: 1,
                    isEnglish: context.tr.isEnglish,
                  ),
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: max(1, (metrics.length / 5).floor()).toDouble(),
              getTitlesWidget: (val, meta) {
                final index = val.toInt();
                if (index < 0 || index >= metrics.length) {
                  return const SizedBox.shrink();
                }
                final day = metrics[index].day;
                // Mostrar solo "DD/MM"
                final parts = day.split('-');
                final label = parts.length >= 3
                    ? '${parts[2]}/${parts[1]}'
                    : day;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    label,
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                );
              },
            ),
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: isDark ? Colors.white10 : Colors.black12,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.35,
            color: lineColor,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                return FlDotCirclePainter(
                  radius: 3.5,
                  color: isDark ? AppColors.darkBackground : Colors.white,
                  strokeWidth: 2,
                  strokeColor: lineColor,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  lineColor.withValues(alpha: isDark ? 0.28 : 0.18),
                  lineColor.withValues(alpha: 0.0),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

double _weightChartInterval(double yRange) {
  final targetInterval = max(0.5, yRange / 5);
  final magnitude =
      pow(10, (log(targetInterval) / log(10)).floor()).toDouble();
  for (final factor in [1.0, 2.0, 2.5, 5.0, 10.0]) {
    final interval = magnitude * factor;
    if (interval >= targetInterval) return interval;
  }
  return targetInterval;
}

/// Fila individual de registro de peso
class _WeightRecordTile extends StatelessWidget {
  const _WeightRecordTile({
    required this.metric,
    required this.onEdit,
    required this.onDelete,
    required this.isDark,
  });

  final BodyMetric metric;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = DateTime.tryParse(metric.day);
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
    final formattedDate = date != null
        ? '${date.day} ${monthNames[date.month - 1]} ${date.year}'
        : metric.day;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 10,
      ),
      decoration: AppDecorations.subtleBox(
        context,
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        radius: 12,
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: AppDecorations.limePill(context, radius: 8),
            child: Icon(
              Icons.monitor_weight_outlined,
              size: 18,
              color: AppDecorations.onLime(context),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formattedDate,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                if (metric.notes.trim().isNotEmpty)
                  Text(
                    metric.notes,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            formatWeightKg(
              metric.weightKg,
              isEnglish: context.tr.isEnglish,
              decimals: 2,
              trimWhole: false,
            ),
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 18),
            tooltip: 'Editar',
            onPressed: onEdit,
          ),
          IconButton(
            icon: Icon(
              Icons.delete_outline,
              size: 18,
              color: theme.colorScheme.error,
            ),
            tooltip: context.tr.delete,
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
