import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../core/models/app_models.dart';
import 'app_components.dart';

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
    final child = _buildImage();

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: width,
        height: height,
        child: child,
      ),
    );
  }

  Widget _buildImage() {
    if (showAnimation && exercise.hasRemoteAnimation) {
      return Image.network(
        exercise.animationUrl,
        fit: fit,
        errorBuilder: (_, _, _) => _buildStaticImage(),
        loadingBuilder: (context, child, progress) {
          if (progress == null) {
            return child;
          }
          return _buildStaticImage();
        },
      );
    }

    return _buildStaticImage();
  }

  Widget _buildStaticImage() {
    if (exercise.hasRemoteImage) {
      final isCompact = width.isFinite && width <= 72;
      return CachedNetworkImage(
        imageUrl: exercise.imageUrl,
        fit: fit,
        fadeInDuration: const Duration(milliseconds: 120),
        memCacheWidth: isCompact ? 160 : null,
        placeholder: (_, _) =>
            isCompact ? _compactPlaceholder() : _buildLocalAssetFallback(),
        errorWidget: (_, _, _) => _buildLocalAssetFallback(),
      );
    }

    return _buildLocalAssetFallback();
  }

  Widget _buildLocalAssetFallback() {
    return Image.asset(
      exercise.imageAsset,
      fit: fit,
      errorBuilder: (_, _, _) => _fallback(),
    );
  }

  Widget _compactPlaceholder() {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.08),
      alignment: Alignment.center,
      child: const PepeMark(size: 32),
    );
  }

  Widget _fallback() {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.08),
      alignment: Alignment.center,
      child: PepeMark(size: width.isFinite && width <= 72 ? 32 : 58),
    );
  }
}
