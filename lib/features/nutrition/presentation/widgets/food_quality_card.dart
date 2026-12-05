import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/app_number_format.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../home/presentation/controllers/app_controller.dart';
import '../../data/food_quality_scoring_service.dart';

/// Tarjeta compacta y reutilizable que muestra la valoración nutricional (1–10)
/// con selector rápido Normal/Fitness y etiquetas inteligentes.
class FoodQualityCard extends ConsumerStatefulWidget {
  const FoodQualityCard({super.key, required this.product, this.initialMode});

  final FoodProduct product;
  final FoodScoringMode? initialMode;

  @override
  ConsumerState<FoodQualityCard> createState() => _FoodQualityCardState();
}

class _FoodQualityCardState extends ConsumerState<FoodQualityCard> {
  FoodScoringMode? _localMode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final globalMode = ref.watch(trazofitControllerProvider).foodScoringMode;
    final activeMode = _localMode ?? widget.initialMode ?? globalMode;

    const scoringService = FoodQualityScoringService();
    final result = scoringService.score(
      widget.product,
      activeMode,
      isEnglish: context.tr.isEnglish,
    );

    // Estado sin datos suficientes
    if (!result.hasEnoughData) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 2,
        ),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.help_outline_rounded,
                size: 20,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr.foodQualityNoData,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.tr.foodQualityNoDataDesc,
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Colores según el Tier (good / moderate / poor)
    final tierColor = switch (result.tier) {
      FoodQualityTier.good => AppColors.success,
      FoodQualityTier.moderate => AppColors.warning,
      FoodQualityTier.poor => AppColors.error,
      FoodQualityTier.unknown => theme.colorScheme.primary,
    };

    final tierLabel = switch (result.tier) {
      FoodQualityTier.good => context.tr.foodQualityGood,
      FoodQualityTier.moderate => context.tr.foodQualityModerate,
      FoodQualityTier.poor => context.tr.foodQualityPoor,
      FoodQualityTier.unknown => '',
    };

    final scoreStr = result.score == null
        ? '-'
        : formatLocaleDecimal(result.score!, isEnglish: context.tr.isEnglish);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: tierColor.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: tierColor.withValues(alpha: isDark ? 0.08 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Fila superior: Badge de nota + Títulos + Mini selector Normal/Fitness
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Badge de nota 1–10
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: tierColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: tierColor.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      scoreStr,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: tierColor,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '/10',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: tierColor.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 4),

              // Título y Tier
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr.nutritionalQuality,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: tierColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            tierLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: tierColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Mini selector Normal / Fitness al vuelo
              _MiniScoringModeToggle(
                activeMode: activeMode,
                onModeSelected: (newMode) {
                  setState(() => _localMode = newMode);
                  ref
                      .read(trazofitControllerProvider.notifier)
                      .setFoodScoringMode(newMode);
                },
              ),
            ],
          ),

          // Etiquetas rápidas (hasta 3)
          if (result.tags.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: result.tags.map((tag) {
                final isNova = tag.contains('NOVA');
                final isUltra =
                    tag.contains('NOVA 4') ||
                    tag.toLowerCase().contains('ultra');
                final isReal =
                    tag.contains('NOVA 1') ||
                    tag.toLowerCase().contains('real');
                final isProtein =
                    tag.toLowerCase().contains('protein') ||
                    tag.toLowerCase().contains('proteína');

                Color tagBg = theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.6);
                Color tagTextColor = theme.colorScheme.onSurface;

                if (isUltra) {
                  tagBg = AppColors.error.withValues(alpha: 0.1);
                  tagTextColor = AppColors.error;
                } else if (isReal) {
                  tagBg = AppColors.success.withValues(alpha: 0.12);
                  tagTextColor = AppColors.success;
                } else if (isProtein) {
                  tagBg = AppDecorations.tokens(
                    context,
                  ).protein.withValues(alpha: 0.12);
                  tagTextColor = AppDecorations.tokens(context).protein;
                }

                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: tagBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isNova || isProtein
                          ? tagTextColor.withValues(alpha: 0.3)
                          : theme.colorScheme.outlineVariant.withValues(
                              alpha: 0.3,
                            ),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    tag,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: tagTextColor,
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

/// Mini selector compacto para alternar entre Normal y Fitness en la tarjeta
class _MiniScoringModeToggle extends StatelessWidget {
  const _MiniScoringModeToggle({
    required this.activeMode,
    required this.onModeSelected,
  });

  final FoodScoringMode activeMode;
  final ValueChanged<FoodScoringMode> onModeSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkBorder : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      padding: const EdgeInsets.all(2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MiniToggleButton(
            label: 'Normal',
            isSelected: activeMode == FoodScoringMode.normal,
            onTap: () => onModeSelected(FoodScoringMode.normal),
          ),
          _MiniToggleButton(
            label: 'Fitness',
            icon: Icons.fitness_center_rounded,
            isSelected: activeMode == FoodScoringMode.fitness,
            onTap: () => onModeSelected(FoodScoringMode.fitness),
          ),
        ],
      ),
    );
  }
}

class _MiniToggleButton extends StatelessWidget {
  const _MiniToggleButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? theme.colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: theme.colorScheme.primary.withValues(alpha: 0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 11,
                color: isSelected
                    ? Colors.white
                    : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 3),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected
                    ? Colors.white
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
