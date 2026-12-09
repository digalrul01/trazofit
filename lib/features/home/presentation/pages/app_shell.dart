import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../controllers/app_controller.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.currentIndex, required this.child});

  final int currentIndex;
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with WidgetsBindingObserver {
  static const _routes = [
    AppRoutes.home,
    AppRoutes.routines,
    AppRoutes.nutrition,
    AppRoutes.history,
    AppRoutes.profile,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(trazofitControllerProvider).activeSession != null) {
        unawaited(
          ref.read(restTimerProvider.notifier).syncActiveWorkoutNotification(),
        );
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(restTimerProvider.notifier).syncWithClock();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<(WorkoutSession?, ExerciseCatalogLanguage)>(
      trazofitControllerProvider.select(
        (state) => (
          state.activeSession,
          state.profile?.exerciseLanguage ?? state.deviceLanguage,
        ),
      ),
      (previous, next) {
        if (previous == next) return;
        unawaited(
          ref.read(restTimerProvider.notifier).syncActiveWorkoutNotification(),
        );
      },
    );
    ref.listen<(bool, DateTime?)>(
      restTimerProvider.select((rest) => (rest.running, rest.targetEndTime)),
      (previous, next) {
        if (previous == next) return;
        unawaited(
          ref.read(restTimerProvider.notifier).syncActiveWorkoutNotification(),
        );
      },
    );
    final currentIndex = widget.currentIndex;
    final child = widget.child;
    final activeSession = ref.watch(trazofitControllerProvider).activeSession;
    final rest = ref.watch(restTimerProvider);
    final isActiveWorkoutRoute =
        GoRouterState.of(context).matchedLocation == AppRoutes.activeWorkout;
    final tr = ref.watch(appTranslationsProvider);
    final tokens = AppDecorations.tokens(context);

    final navItems = [
      _NavItem(
        icon: AppIcons.home,
        selectedIcon: AppIcons.homeSelected,
        label: tr.tabHome,
      ),
      _NavItem(
        icon: AppIcons.routines,
        selectedIcon: AppIcons.routinesSelected,
        label: tr.tabRoutines,
      ),
      _NavItem(
        icon: AppIcons.nutrition,
        selectedIcon: AppIcons.nutritionSelected,
        label: tr.tabNutrition,
      ),
      _NavItem(
        icon: AppIcons.history,
        selectedIcon: AppIcons.historySelected,
        label: tr.tabHistory,
      ),
      _NavItem(
        icon: AppIcons.profile,
        selectedIcon: AppIcons.profileSelected,
        label: tr.tabProfile,
      ),
    ];

    return Scaffold(
      extendBody: true,
      body: child,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (activeSession != null && !isActiveWorkoutRoute)
              _ActiveWorkoutMiniBar(
                session: activeSession,
                rest: rest,
                onTap: () => context.push(AppRoutes.activeWorkout),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                12,
              ),
              child: Container(
                key: const ValueKey('floating_pill_nav_bar'),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                decoration: BoxDecoration(
                  color: tokens.floatingBarBackground,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: tokens.floatingBarBorder,
                    width: 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: List.generate(navItems.length, (index) {
                    final isSelected = index == currentIndex;
                    final item = navItems[index];
                    return Expanded(
                      child: Semantics(
                        selected: isSelected,
                        button: true,
                        label: item.label,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            key: ValueKey('nav_tab_$index'),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            onTap: () {
                              if (index != currentIndex) {
                                context.go(_routes[index]);
                              }
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOutCubic,
                              constraints: const BoxConstraints(minHeight: 50),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? tokens.floatingBarSelectedBackground
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    isSelected ? item.selectedIcon : item.icon,
                                    color: isSelected
                                        ? tokens.floatingBarSelectedForeground
                                        : tokens
                                              .floatingBarUnselectedForeground,
                                    size: 21,
                                  ),
                                  const SizedBox(height: 2),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      item.label,
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        height: 1.15,
                                        fontWeight: isSelected
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: isSelected
                                            ? tokens
                                                  .floatingBarSelectedForeground
                                            : tokens
                                                  .floatingBarUnselectedForeground,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

class _ActiveWorkoutMiniBar extends ConsumerStatefulWidget {
  const _ActiveWorkoutMiniBar({
    required this.session,
    required this.rest,
    required this.onTap,
  });

  final WorkoutSession session;
  final RestTimerState rest;
  final VoidCallback onTap;

  @override
  ConsumerState<_ActiveWorkoutMiniBar> createState() =>
      _ActiveWorkoutMiniBarState();
}

class _ActiveWorkoutMiniBarState extends ConsumerState<_ActiveWorkoutMiniBar> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppDecorations.tokens(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tr = context.tr;
    final session = widget.session;
    final rest = widget.rest;
    final nextSet = _nextPendingWorkoutSet(session);
    final exerciseName = nextSet?.exerciseName ?? session.routineName;
    final status = rest.active
        ? '${tr.restTime} ${rest.label}'
        : formatDuration(session.elapsed);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Semantics(
        container: true,
        button: true,
        excludeSemantics: true,
        label: tr.openActiveWorkoutLabel,
        value: '$status, $exerciseName',
        onTap: widget.onTap,
        child: Material(
          key: const ValueKey('active_workout_mini_bar'),
          color: isDark ? tokens.surfaceElevated : tokens.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
            side: const BorderSide(color: AppColors.dataLime, width: 2.0),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.card),
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.fitness_center_rounded,
                    size: 28,
                    color: tokens.textPrimary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          status,
                          key: const ValueKey('active_workout_mini_status'),
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          exerciseName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: tokens.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Icon(
                    Icons.keyboard_arrow_up_rounded,
                    color: tokens.textPrimary,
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

WorkoutSetEntry? _nextPendingWorkoutSet(WorkoutSession session) {
  final lastCompletedIndex = session.sets.lastIndexWhere(
    (set) => set.completed,
  );
  final pendingAfterLastCompleted = session.sets
      .skip(lastCompletedIndex + 1)
      .where((set) => !set.completed)
      .firstOrNull;
  return pendingAfterLastCompleted ??
      session.sets.where((set) => !set.completed).firstOrNull;
}
