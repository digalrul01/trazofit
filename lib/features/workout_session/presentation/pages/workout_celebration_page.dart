import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../core/widgets/muscle_map_widget.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';
import '../../domain/workout_celebration_logic.dart';
import 'workout_pages.dart';

/// Post-workout Hevy-style celebration screen with swipeable neobrutalist
/// share cards, PNG capture, text copy, and weekly streak/PR highlights.
class WorkoutCelebrationPage extends ConsumerStatefulWidget {
  const WorkoutCelebrationPage({
    super.key,
    required this.sessionId,
    this.fallbackSession,
    this.onImageExported,
  });

  final String sessionId;
  final WorkoutSession? fallbackSession;
  final void Function(Uint8List pngBytes)? onImageExported;

  @override
  ConsumerState<WorkoutCelebrationPage> createState() =>
      _WorkoutCelebrationPageState();
}

class _WorkoutCelebrationPageState
    extends ConsumerState<WorkoutCelebrationPage> {
  late final PageController _pageController;
  final Map<int, GlobalKey> _cardKeys = {};
  int _currentPage = 0;
  bool _exportingImage = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.92);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  GlobalKey _keyForIndex(int index) {
    return _cardKeys.putIfAbsent(index, () => GlobalKey());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final tr = context.tr;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final language = state.profile?.exerciseLanguage.code ?? 'es';

    final session =
        state.completedSessions
            .where((item) => item.id == widget.sessionId)
            .firstOrNull ??
        widget.fallbackSession;

    if (session == null) {
      return Scaffold(
        appBar: AppBar(title: Text(tr.celebrationWellDone)),
        body: EmptyState(
          title: tr.workoutNotFoundTitle,
          message: tr.workoutNotFoundMsg,
          action: FilledButton(
            onPressed: () => context.go(AppRoutes.home),
            child: Text(tr.doneBtn),
          ),
        ),
      );
    }

    final workoutNumber = state.completedSessions.isNotEmpty
        ? state.completedSessions.length
        : 1;
    final metrics = computeWorkoutSummaryMetrics(session);
    final prs = sessionPersonalRecordsFor(session, state.completedSessions);
    final streakWeeks = calculateWeeklyWorkoutStreak(
      state.completedSessions.isNotEmpty ? state.completedSessions : [session],
    );
    final equivalence = volumeEquivalenceFor(metrics.totalVolumeKg);
    final volumeText = formatSummaryVolume(
      metrics.totalVolumeKg,
      isEnglish: tr.isEnglish,
    );
    final elapsedText = formatSummaryDuration(session.elapsed);
    final rawUsername = state.profile?.username.trim() ?? '';
    final usernameHandle = rawUsername.isEmpty ? '@atleta' : '@$rawUsername';

    final muscles = _collectPrimaryMuscles(
      metrics: metrics,
      controller: controller,
      isEnglish: tr.isEnglish,
    );
    final secondaryMuscles = _collectSecondaryMuscles(
      metrics: metrics,
      controller: controller,
      primaryMuscles: muscles,
    );

    final cards = <Widget>[
      _CelebrationSummaryCard(
        session: session,
        durationText: elapsedText,
        volumeText: volumeText,
        exercisesCount: metrics.exercisesCount,
        prCount: prs.length,
        usernameHandle: usernameHandle,
      ),
      _CelebrationMuscleMapCard(
        session: session,
        durationText: elapsedText,
        volumeText: volumeText,
        prCount: prs.length,
        primaryMuscles: muscles,
        secondaryMuscles: secondaryMuscles,
        usernameHandle: usernameHandle,
      ),
      _CelebrationBreakdownCard(
        metrics: metrics,
        controller: controller,
        language: language,
        muscles: muscles,
        usernameHandle: usernameHandle,
      ),
      _CelebrationVolumeCard(
        volumeText: volumeText,
        equivalence: equivalence,
        usernameHandle: usernameHandle,
      ),
      _CelebrationStreakCard(
        streakWeeks: streakWeeks,
        usernameHandle: usernameHandle,
      ),
      for (final pr in prs)
        _CelebrationRecordCard(record: pr, usernameHandle: usernameHandle),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Cabecera celebratoria
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: AppDecorations.limePill(context, radius: 999),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.celebration_rounded,
                          size: 16,
                          color: AppDecorations.onLime(context),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          tr.workoutCompletedBadge,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppDecorations.onLime(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr.celebrationWellDone,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr.workoutNumberSubtitle(workoutNumber),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),

            // Carrusel deslizable de tarjetas compartibles
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: cards.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 10,
                    ),
                    child: RepaintBoundary(
                      key: _keyForIndex(index),
                      child: cards[index],
                    ),
                  );
                },
              ),
            ),

            // Indicador de puntos
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(cards.length, (index) {
                final active = index == _currentPage;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 20 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active
                        ? AppDecorations.accentInk(context)
                        : (isDark
                              ? AppColors.darkSurfaceElevated
                              : AppColors.lightProgressTrack),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isDark ? AppColors.darkBorder : AppColors.ink,
                      width: 1.2,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 14),

            // Botones de compartir debajo del carrusel
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _exportingImage
                          ? null
                          : () => _shareCurrentCardImage(session.routineName),
                      icon: _exportingImage
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.image_outlined, size: 18),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(tr.shareImageBtn),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _copySummaryText(
                        session: session,
                        metrics: metrics,
                        durationText: elapsedText,
                        volumeText: volumeText,
                        streakWeeks: streakWeeks,
                        prs: prs,
                        tr: tr,
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(tr.copyTextBtn),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Botón inferior principal "Listo"
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => context.go(AppRoutes.home),
                  child: Text(tr.doneBtn),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<String> _collectPrimaryMuscles({
    required WorkoutSummaryMetrics metrics,
    required TrazofitController controller,
    required bool isEnglish,
  }) {
    final result = <String>{};
    for (final item in metrics.exercises) {
      final ex = controller.exerciseById(item.exerciseId);
      if (ex == null) continue;
      if (ex.primaryMuscles.isNotEmpty) {
        for (final m in ex.primaryMuscles) {
          final clean = m.trim();
          if (clean.isNotEmpty) result.add(clean);
        }
      } else {
        result.add(isEnglish ? ex.muscleGroup.name : ex.muscleGroup.label);
      }
    }
    return result.toList();
  }

  List<String> _collectSecondaryMuscles({
    required WorkoutSummaryMetrics metrics,
    required TrazofitController controller,
    required List<String> primaryMuscles,
  }) {
    final primaryLower = primaryMuscles.map((e) => e.toLowerCase()).toSet();
    final result = <String>{};
    for (final item in metrics.exercises) {
      final ex = controller.exerciseById(item.exerciseId);
      if (ex == null) continue;
      for (final m in ex.secondaryMuscles) {
        final clean = m.trim();
        if (clean.isNotEmpty && !primaryLower.contains(clean.toLowerCase())) {
          result.add(clean);
        }
      }
    }
    return result.toList();
  }

  Future<void> _shareCurrentCardImage(String sessionTitle) async {
    if (_exportingImage) return;
    setState(() => _exportingImage = true);
    final tr = context.tr;
    try {
      final boundary =
          _keyForIndex(_currentPage).currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Card boundary not rendered');
      }
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('Failed to encode PNG bytes');
      }
      final bytes = byteData.buffer.asUint8List();
      widget.onImageExported?.call(bytes);

      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/trazofit_workout_${widget.sessionId}_$_currentPage.png',
      );
      await file.writeAsBytes(bytes);

      try {
        await Share.shareXFiles([
          XFile(file.path),
        ], text: '$sessionTitle — TRAZOFIT');
      } on MissingPluginException {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr.shareImageSaved(file.path))),
          );
        }
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr.shareImageError)));
    } finally {
      if (mounted) {
        setState(() => _exportingImage = false);
      }
    }
  }

  Future<void> _copySummaryText({
    required WorkoutSession session,
    required WorkoutSummaryMetrics metrics,
    required String durationText,
    required String volumeText,
    required int streakWeeks,
    required List<PersonalRecord> prs,
    required AppTranslations tr,
  }) async {
    final buffer = StringBuffer()
      ..writeln('${session.routineName} — TRAZOFIT')
      ..writeln(
        '⏱ $durationText · 🏋️ $volumeText · ${metrics.exercisesCount} ${tr.exUnit}',
      )
      ..writeln(
        '🔥 ${tr.weeklyStreakTitle}: $streakWeeks ${tr.consecutiveWeeksLabel(streakWeeks)}',
      );
    if (prs.isNotEmpty) {
      buffer.writeln('🏆 ${prs.length} PR:');
      for (final pr in prs) {
        buffer.writeln('• ${pr.exerciseName}: ${pr.value} (${pr.highlight})');
      }
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString().trim()));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(tr.workoutSummaryCopied)));
  }
}

class _NeobrutalShareCardFrame extends StatelessWidget {
  const _NeobrutalShareCardFrame({
    required this.badgeLabel,
    required this.usernameHandle,
    required this.child,
  });

  final String badgeLabel;
  final String usernameHandle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = AppDecorations.isDark(context);

    return Container(
      decoration: AppDecorations.primaryCard(context, radius: 22),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: AppDecorations.limePill(context, radius: 999),
                child: Text(
                  badgeLabel.toUpperCase(),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                    color: AppDecorations.onLime(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(child: child),
          const SizedBox(height: 14),
          Divider(
            color: isDark
                ? AppColors.darkBorder
                : AppColors.ink.withValues(alpha: 0.2),
            height: 1,
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TRAZOFIT',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              Text(
                usernameHandle,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CelebrationSummaryCard extends StatelessWidget {
  const _CelebrationSummaryCard({
    required this.session,
    required this.durationText,
    required this.volumeText,
    required this.exercisesCount,
    required this.prCount,
    required this.usernameHandle,
  });

  final WorkoutSession session;
  final String durationText;
  final String volumeText;
  final int exercisesCount;
  final int prCount;
  final String usernameHandle;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);
    return _NeobrutalShareCardFrame(
      badgeLabel: tr.celebrationTabSummary,
      usernameHandle: usernameHandle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            session.routineName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _CelebrationStatTile(
                  icon: Icons.timer_outlined,
                  label: tr.duration,
                  value: durationText,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _CelebrationStatTile(
                  icon: Icons.fitness_center_rounded,
                  label: tr.totalVolumeLabel,
                  value: volumeText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _CelebrationStatTile(
                  icon: Icons.view_list_rounded,
                  label: tr.exercisesCountLabel,
                  value: '$exercisesCount',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _CelebrationStatTile(
                  icon: Icons.emoji_events_rounded,
                  label: tr.personalRecords,
                  value: '$prCount 🏆',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CelebrationMuscleMapCard extends StatelessWidget {
  const _CelebrationMuscleMapCard({
    required this.session,
    required this.durationText,
    required this.volumeText,
    required this.prCount,
    required this.primaryMuscles,
    required this.secondaryMuscles,
    required this.usernameHandle,
  });

  final WorkoutSession session;
  final String durationText;
  final String volumeText;
  final int prCount;
  final List<String> primaryMuscles;
  final List<String> secondaryMuscles;
  final String usernameHandle;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);

    return _NeobrutalShareCardFrame(
      badgeLabel: tr.celebrationTabMuscles,
      usernameHandle: usernameHandle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            session.routineName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.3,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$durationText · $volumeText · $prCount PR 🏆',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final mapHeight = (constraints.maxHeight - 36).clamp(
                  90.0,
                  230.0,
                );
                return Center(
                  child: MuscleMapWidget(
                    primaryMuscles: primaryMuscles,
                    secondaryMuscles: secondaryMuscles,
                    height: mapHeight,
                    showLegend: true,
                    showViewLabels: true,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CelebrationStatTile extends StatelessWidget {
  const _CelebrationStatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: AppDecorations.subtleBox(context, radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: theme.colorScheme.onSurface),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _CelebrationBreakdownCard extends StatelessWidget {
  const _CelebrationBreakdownCard({
    required this.metrics,
    required this.controller,
    required this.language,
    required this.muscles,
    required this.usernameHandle,
  });

  final WorkoutSummaryMetrics metrics;
  final TrazofitController controller;
  final String language;
  final List<String> muscles;
  final String usernameHandle;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);
    return _NeobrutalShareCardFrame(
      badgeLabel: tr.celebrationTabBreakdown,
      usernameHandle: usernameHandle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ListView.separated(
              physics: const ClampingScrollPhysics(),
              itemCount: metrics.exercises.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, idx) {
                final item = metrics.exercises[idx];
                final name =
                    controller
                        .exerciseById(item.exerciseId)
                        ?.nameForLanguage(language) ??
                    item.exerciseName;
                return Text(
                  '${item.completedSets}× $name',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                );
              },
            ),
          ),
          if (muscles.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              tr.musclesWorkedLabel,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: muscles.take(5).map((m) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: AppDecorations.subtleBox(context, radius: 999),
                  child: Text(
                    m,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _CelebrationVolumeCard extends StatelessWidget {
  const _CelebrationVolumeCard({
    required this.volumeText,
    required this.equivalence,
    required this.usernameHandle,
  });

  final String volumeText;
  final VolumeEquivalence equivalence;
  final String usernameHandle;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);
    return _NeobrutalShareCardFrame(
      badgeLabel: tr.celebrationTabVolume,
      usernameHandle: usernameHandle,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: AppDecorations.limePill(context, radius: 24),
            alignment: Alignment.center,
            child: Icon(
              equivalence.icon,
              size: 46,
              color: AppDecorations.onLime(context),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            tr.youLiftedTotal(volumeText),
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.3,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tr.equivalentToLabel(equivalence.label(isEnglish: tr.isEnglish)),
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _CelebrationStreakCard extends StatelessWidget {
  const _CelebrationStreakCard({
    required this.streakWeeks,
    required this.usernameHandle,
  });

  final int streakWeeks;
  final String usernameHandle;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);
    return _NeobrutalShareCardFrame(
      badgeLabel: tr.celebrationTabStreak,
      usernameHandle: usernameHandle,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: AppDecorations.limePill(context, radius: 22),
            alignment: Alignment.center,
            child: Icon(
              Icons.local_fire_department_rounded,
              size: 44,
              color: AppDecorations.onLime(context),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '$streakWeeks',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 48,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: theme.colorScheme.onSurface,
            ),
          ),
          Text(
            tr.consecutiveWeeksLabel(streakWeeks),
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _CelebrationRecordCard extends StatelessWidget {
  const _CelebrationRecordCard({
    required this.record,
    required this.usernameHandle,
  });

  final PersonalRecord record;
  final String usernameHandle;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);
    final categoryLabel = switch (record.type) {
      'weight' => tr.isEnglish ? 'Heaviest weight' : 'Mayor peso',
      'estimated_1rm' =>
        tr.isEnglish ? 'Best estimated 1RM' : 'Mejor 1RM estimado',
      'volume' => tr.isEnglish ? 'Best set volume' : 'Mejor volumen de serie',
      _ => record.highlight,
    };

    return _NeobrutalShareCardFrame(
      badgeLabel: tr.celebrationTabRecord,
      usernameHandle: usernameHandle,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: AppDecorations.limePill(context, radius: 22),
            alignment: Alignment.center,
            child: Icon(
              Icons.emoji_events_rounded,
              size: 42,
              color: AppDecorations.onLime(context),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            categoryLabel,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            record.value,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            record.exerciseName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
