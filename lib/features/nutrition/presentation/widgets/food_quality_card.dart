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
      tr: context.tr,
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

    // Colores según el Tier (good / moderate / poor) con contraste alto en claro y oscuro
    final tierColor = switch (result.tier) {
      FoodQualityTier.good => theme.colorScheme.onSurface,
      FoodQualityTier.moderate => theme.colorScheme.onSurfaceVariant,
      FoodQualityTier.poor => theme.colorScheme.onSurfaceVariant,
      FoodQualityTier.unknown => theme.colorScheme.primary,
    };
    final tierAccentDot = switch (result.tier) {
      FoodQualityTier.good => AppColors.dataLime,
      FoodQualityTier.moderate => theme.colorScheme.onSurfaceVariant,
      FoodQualityTier.poor => theme.colorScheme.error,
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
                width: 54,
                height: 54,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                decoration: BoxDecoration(
                  color: result.tier == FoodQualityTier.good
                      ? AppColors.dataLime.withValues(
                          alpha: isDark ? 0.18 : 0.28,
                        )
                      : tierColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: result.tier == FoodQualityTier.good
                        ? AppColors.dataLime.withValues(
                            alpha: isDark ? 0.55 : 0.85,
                          )
                        : tierColor.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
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
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: tierColor.withValues(alpha: 0.8),
                          height: 1.0,
                        ),
                      ),
                    ],
                  ),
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
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: tierAccentDot,
                            shape: BoxShape.circle,
                            border: result.tier == FoodQualityTier.good
                                ? Border.all(
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.35),
                                    width: 0.8,
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 6),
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
                        if (result.isPartialData || result.isEstimated) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                result.isEstimated && !result.isPartialData
                                    ? context.tr.foodQualityEstimatedBadge
                                    : context.tr.foodQualityPartialBadge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ],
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

          // Desglose de 3 componentes (Nutrición 60%, Procesado 25%, Aditivos 15%)
          if (result.nutritionalComponent != null &&
              result.processingComponent != null &&
              result.additivesComponent != null) ...[
            const SizedBox(height: AppSpacing.sm),
            _FoodQualityComponentsBreakdown(
              nutritional: result.nutritionalComponent!,
              processing: result.processingComponent!,
              additives: result.additivesComponent!,
            ),
          ],

          // Etiquetas rápidas (hasta 3)
          if (result.tags.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: result.tags.map((tag) {
                final lower = tag.toLowerCase();
                final isNova = tag.contains('NOVA');
                final isUltra =
                    tag.contains('NOVA 4') || lower.contains('ultra');
                final isReal =
                    tag.contains('NOVA 1') ||
                    lower.contains('real') ||
                    lower.contains('comida real');
                final isProtein =
                    lower.contains('protein') || lower.contains('proteína');
                final isWarnTag =
                    isUltra ||
                    lower.contains('high sugar') ||
                    lower.contains('alto en azúcar') ||
                    lower.contains('high salt') ||
                    lower.contains('alto en sal');

                Color tagBg = theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.65);
                Color tagTextColor = theme.colorScheme.onSurfaceVariant;
                Color tagBorderColor = theme.colorScheme.outlineVariant
                    .withValues(alpha: 0.4);

                if (isWarnTag) {
                  tagBg = theme.colorScheme.error.withValues(alpha: 0.10);
                  tagTextColor = isDark
                      ? theme.colorScheme.error
                      : theme.colorScheme.onSurface;
                  tagBorderColor = theme.colorScheme.error.withValues(
                    alpha: 0.35,
                  );
                } else if (isReal) {
                  tagBg = AppColors.dataLime.withValues(
                    alpha: isDark ? 0.16 : 0.25,
                  );
                  tagTextColor = theme.colorScheme.onSurface;
                  tagBorderColor = AppColors.dataLime.withValues(
                    alpha: isDark ? 0.45 : 0.70,
                  );
                } else if (isProtein) {
                  final proteinColor = AppDecorations.tokens(context).protein;
                  tagBg = proteinColor.withValues(alpha: 0.14);
                  tagTextColor = theme.colorScheme.onSurface;
                  tagBorderColor = proteinColor.withValues(alpha: 0.40);
                } else if (isNova) {
                  tagBorderColor = theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.55,
                  );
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
                      color: tagBorderColor,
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

          // Motivos breves y claros (qué suma, qué resta o si faltan datos)
          if (result.reasons.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: isDark ? 0.35 : 0.50,
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.35,
                  ),
                  width: 0.8,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr.foodQualityReasonsTitle,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 5),
                  ...result.reasons.map((reason) {
                    final (icon, iconColor) = switch (reason.kind) {
                      FoodQualityReasonKind.positive => (
                        Icons.add_circle_outline_rounded,
                        theme.colorScheme.onSurface,
                      ),
                      FoodQualityReasonKind.negative => (
                        Icons.remove_circle_outline_rounded,
                        theme.colorScheme.error,
                      ),
                      FoodQualityReasonKind.info => (
                        Icons.info_outline_rounded,
                        theme.colorScheme.onSurfaceVariant,
                      ),
                    };

                    return Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 1.5),
                            child: Icon(
                              icon,
                              size: 13,
                              color: iconColor,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              reason.label,
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.25,
                                color: reason.kind == FoodQualityReasonKind.info
                                    ? theme.colorScheme.onSurfaceVariant
                                    : theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FoodQualityComponentsBreakdown extends StatelessWidget {
  const _FoodQualityComponentsBreakdown({
    required this.nutritional,
    required this.processing,
    required this.additives,
  });

  final NutritionalComponent nutritional;
  final ProcessingComponent processing;
  final AdditivesComponent additives;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return Column(
      key: const ValueKey('food_quality_components_breakdown'),
      children: [
        _ComponentProgressBar(
          label: tr.foodComponentNutritionLabel,
          score: nutritional.score,
          suffix: nutritional.isEstimated ? tr.foodQualityEstimatedBadge : null,
        ),
        const SizedBox(height: 6),
        _ComponentProgressBar(
          label: tr.foodComponentProcessingLabel,
          score: processing.score,
        ),
        const SizedBox(height: 6),
        _ComponentProgressBar(
          label: tr.foodComponentAdditivesLabel,
          score: additives.score,
        ),
      ],
    );
  }
}

class _ComponentProgressBar extends StatelessWidget {
  const _ComponentProgressBar({
    required this.label,
    required this.score,
    this.suffix,
  });

  final String label;
  final double score;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppDecorations.tokens(context);
    final barColor = score >= 70
        ? AppColors.dataLime
        : score >= 45
        ? tokens.textPrimary
        : theme.colorScheme.error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                suffix == null ? label : '$label · $suffix',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Text(
              '${score.round()}/100',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: LinearProgressIndicator(
            value: (score / 100.0).clamp(0.0, 1.0),
            minHeight: 5,
            backgroundColor: AppDecorations.progressTrack(context),
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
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
