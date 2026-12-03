import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../shared/widgets/app_components.dart';
import '../controllers/app_controller.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({
    super.key,
    required this.currentIndex,
    required this.child,
  });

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
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
    final currentIndex = widget.currentIndex;
    final child = widget.child;
    final activeSession = ref.watch(trazofitControllerProvider).activeSession;
    final tr = ref.watch(appTranslationsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeFg = AppColors.ink;
    final inactiveFg = isDark
        ? AppColors.darkTextSecondary
        : AppColors.ink.withValues(alpha: 0.60);
    final activeBgColor = AppColors.primary;
    final barBg = isDark ? const Color(0xFF141414) : AppColors.lightSurface;
    final borderColor = isDark ? const Color(0xFF2A2A2A) : AppColors.ink;

    final navItems = [
      _NavItem(
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard,
        label: tr.tabHome,
      ),
      _NavItem(
        icon: Icons.fitness_center_outlined,
        selectedIcon: Icons.fitness_center,
        label: tr.tabRoutines,
      ),
      _NavItem(
        icon: Icons.restaurant_outlined,
        selectedIcon: Icons.restaurant,
        label: tr.tabNutrition,
      ),
      _NavItem(
        icon: Icons.insights_outlined,
        selectedIcon: Icons.insights,
        label: tr.tabHistory,
      ),
    ];

    return Scaffold(
      body: Column(
        children: [
          Expanded(child: child),
          if (activeSession != null)
            _ActiveWorkoutMiniBar(
              routineName: activeSession.routineName,
              progress: activeSession.effectiveProgress,
              elapsedLabel: formatDuration(activeSession.elapsed),
              onTap: () => context.push(AppRoutes.activeWorkout),
            ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: barBg,
          border: Border(
            top: BorderSide(
              color: borderColor,
              width: 1.5,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(navItems.length, (index) {
                final isSelected = index == currentIndex;
                final item = navItems[index];
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => context.go(_routes[index]),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeInOut,
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        decoration: BoxDecoration(
                          color: isSelected ? activeBgColor : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                          border: isSelected
                              ? Border.all(
                                  color: isDark
                                      ? const Color(0xFF000000)
                                      : AppColors.ink,
                                  width: 1.5,
                                )
                              : null,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isSelected ? item.selectedIcon : item.icon,
                              color: isSelected ? activeFg : inactiveFg,
                              size: 23,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: isSelected ? activeFg : inactiveFg,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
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

class _ActiveWorkoutMiniBar extends StatelessWidget {
  const _ActiveWorkoutMiniBar({
    required this.routineName,
    required this.progress,
    required this.elapsedLabel,
    required this.onTap,
  });

  final String routineName;
  final double progress;
  final String elapsedLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          0,
        ),
        child: Material(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  const PepeMark(size: 44),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          routineName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$elapsedLabel · ${(progress * 100).round()}% completado',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            minHeight: 6,
                            value: progress,
                            backgroundColor: Colors.white.withValues(alpha: 0.14),
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  const Icon(Icons.open_in_new, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
