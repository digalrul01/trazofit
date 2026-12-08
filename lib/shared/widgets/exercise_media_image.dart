import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/models/app_models.dart';

class ExerciseMediaImage extends StatelessWidget {
  const ExerciseMediaImage({
    super.key,
    required this.exercise,
    required this.width,
    required this.height,
    this.borderRadius,
    this.fit = BoxFit.cover,
    this.showAnimation = false,
  });

  final Exercise exercise;
  final double width;
  final double height;
  final double? borderRadius;
  final BoxFit fit;
  final bool showAnimation;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius ?? 16);
    final child = _buildImage(context);

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: width,
        height: height,
        child: child,
      ),
    );
  }

  Widget _buildImage(BuildContext context) {
    if (showAnimation && exercise.hasRemoteAnimation) {
      return Image.network(
        exercise.animationUrl,
        fit: fit,
        errorBuilder: (_, _, _) => _buildStaticImage(context),
        loadingBuilder: (context, child, progress) {
          if (progress == null) {
            return child;
          }
          return _buildStaticImage(context);
        },
      );
    }

    return _buildStaticImage(context);
  }

  Widget _buildStaticImage(BuildContext context) {
    if (exercise.hasRemoteImage) {
      final isCompact = width.isFinite && width <= 72;
      return CachedNetworkImage(
        imageUrl: exercise.imageUrl,
        fit: fit,
        fadeInDuration: const Duration(milliseconds: 120),
        memCacheWidth: isCompact ? 160 : null,
        placeholder: (context, _) => isCompact
            ? _compactPlaceholder(context)
            : _buildLocalAssetFallback(context),
        errorWidget: (_, _, _) => _buildLocalAssetFallback(context),
      );
    }

    return _buildLocalAssetFallback(context);
  }

  Widget _buildLocalAssetFallback(BuildContext context) {
    if (exercise.imageAsset.toLowerCase().contains('pepe')) {
      return _fallback(context);
    }
    return Image.asset(
      exercise.imageAsset,
      fit: fit,
      errorBuilder: (context, _, _) => _fallback(context),
    );
  }

  Widget _compactPlaceholder(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(Icons.fitness_center_rounded,
          size: 22, color: Theme.of(context).colorScheme.onSurfaceVariant),
    );
  }

  Widget _fallback(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        Icons.fitness_center_rounded,
        size: width.isFinite && width <= 72 ? 22 : 36,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}
