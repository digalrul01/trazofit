import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../shared/widgets/app_components.dart';
import '../controllers/app_controller.dart';

class AppShell extends ConsumerWidget {
  const AppShell({
    super.key,
    required this.currentIndex,
    required this.child,
  });

  final int currentIndex;
  final Widget child;

  static const _routes = [
    AppRoutes.home,
    AppRoutes.routines,
    AppRoutes.nutrition,
    AppRoutes.history,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeSession = ref.watch(trazofitControllerProvider).activeSession;
    final tr = ref.watch(appTranslationsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeColor = theme.colorScheme.primary;
    final inactiveColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final activeBgColor = isDark
        ? activeColor.withValues(alpha: 0.15)
        : activeColor.withValues(alpha: 0.12);
    final barBg = isDark ? const Color(0xFF131926) : const Color(0xFFFFFFFF);
    final borderColor =
        isDark ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB);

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
              progress: activeSession.progress,
              elapsedLabel: formatDuration(activeSession.elapsed),
              onTap: () => context.push(AppRoutes.activeWorkout),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          decoration: BoxDecoration(
            color: barBg,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(navItems.length, (index) {
                final isSelected = index == currentIndex;
                final item = navItems[index];
                return Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => context.go(_routes[index]),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected ? activeBgColor : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isSelected ? item.selectedIcon : item.icon,
                            color: isSelected ? activeColor : inactiveColor,
                            size: 24,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected ? activeColor : inactiveColor,
                            ),
                          ),
                        ],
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
          color: AppColors.textPrimary,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.lg),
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
