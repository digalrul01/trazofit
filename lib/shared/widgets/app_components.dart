import 'dart:io';

import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../core/localization/app_translations.dart';
import '../../core/models/app_models.dart';

/// Unified clean-stroke rounded icon set across navigation and core actions.
abstract final class AppIcons {
  static const home = Icons.home_outlined;
  static const homeSelected = Icons.home_rounded;
  static const routines = Icons.view_list_outlined;
  static const routinesSelected = Icons.view_list_rounded;
  static const nutrition = Icons.restaurant_outlined;
  static const nutritionSelected = Icons.restaurant_rounded;
  static const history = Icons.bar_chart_outlined;
  static const historySelected = Icons.bar_chart_rounded;
  static const profile = Icons.person_outline_rounded;
  static const profileSelected = Icons.person_rounded;
  static const exercises = Icons.fitness_center_rounded;
  static const edit = Icons.edit_outlined;
  static const units = Icons.straighten_rounded;
}

class PepeMark extends StatelessWidget {
  const PepeMark({
    super.key,
    this.size = 54,
    this.label = 'P',
    this.asset = 'assets/images/pepe.png',
  });

  final double size;
  final String label;
  final String asset;

  @override
  Widget build(BuildContext context) {
    final t = AppDecorations.tokens(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.92, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) {
        return Transform.scale(scale: scale, child: child);
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: t.surfaceElevated,
          shape: BoxShape.circle,
          border: Border.all(color: t.border, width: 1.0),
        ),
        alignment: Alignment.center,
        clipBehavior: Clip.antiAlias,
        child: Image.asset(
          asset,
          width: size * 0.9,
          height: size * 0.9,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return Text(
              label,
              style: TextStyle(
                color: AppDecorations.accentInk(context),
                fontSize: size * 0.46,
                fontWeight: FontWeight.w900,
              ),
            );
          },
        ),
      ),
    );
  }
}

class TrazoFitWordmark extends StatelessWidget {
  const TrazoFitWordmark({super.key, this.fontSize = 18, this.color});

  final double fontSize;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    'TRAZOFIT',
    style: Theme.of(context).textTheme.titleMedium?.copyWith(
      fontSize: fontSize,
      color: color,
      fontWeight: FontWeight.w900,
      letterSpacing: 1.4,
    ),
  );
}

class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.name, this.size = 48});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = AppDecorations.tokens(context);
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty);
    final initials = parts.take(2).map((part) => part.characters.first).join();
    return Semantics(
      label: name.trim().isEmpty ? 'Profile' : name,
      image: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: tokens.surfaceElevated,
          shape: BoxShape.circle,
          border: Border.all(color: tokens.border, width: 1),
        ),
        child: Text(
          initials.isEmpty ? '—' : initials.toUpperCase(),
          style: TextStyle(
            color: tokens.textPrimary,
            fontSize: size * 0.34,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

/// Renders the user's profile photo (local file or remote URL) with an
/// automatic reactive fallback to [InitialsAvatar].
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.imagePathOrUrl,
    required this.displayName,
    this.size = 48,
  });

  final String imagePathOrUrl;
  final String displayName;
  final double size;

  @override
  Widget build(BuildContext context) {
    final image = imagePathOrUrl.trim();
    final borderRadius = BorderRadius.circular(size / 2);

    if (image.isEmpty) {
      return InitialsAvatar(name: displayName, size: size);
    }

    if (image.startsWith('http')) {
      return ClipRRect(
        borderRadius: borderRadius,
        child: Image.network(
          image,
          key: ValueKey('profile_avatar_net_$image'),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) =>
              InitialsAvatar(name: displayName, size: size),
        ),
      );
    }

    final file = File(image);
    if (file.existsSync()) {
      return ClipRRect(
        borderRadius: borderRadius,
        child: Image.file(
          file,
          key: ValueKey('profile_avatar_file_$image'),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) =>
              InitialsAvatar(name: displayName, size: size),
        ),
      );
    }

    return InitialsAvatar(name: displayName, size: size);
  }
}

/// A single, continuous movement line that anchors the TrazoFit wordmark.
class TrazoMark extends StatelessWidget {
  const TrazoMark({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    final color = AppDecorations.accentInk(context);
    return Semantics(
      label: 'TrazoFit',
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _TrazoMarkPainter(color)),
      ),
    );
  }
}

class _TrazoMarkPainter extends CustomPainter {
  const _TrazoMarkPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.08, size.height * 0.72)
      ..cubicTo(
        size.width * 0.22,
        size.height * 0.70,
        size.width * 0.20,
        size.height * 0.27,
        size.width * 0.39,
        size.height * 0.28,
      )
      ..cubicTo(
        size.width * 0.58,
        size.height * 0.29,
        size.width * 0.57,
        size.height * 0.74,
        size.width * 0.75,
        size.height * 0.68,
      )
      ..cubicTo(
        size.width * 0.84,
        size.height * 0.65,
        size.width * 0.84,
        size.height * 0.36,
        size.width * 0.94,
        size.height * 0.30,
      );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.shortestSide * 0.105
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _TrazoMarkPainter oldDelegate) =>
      oldDelegate.color != color;
}

class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: MediaQuery.sizeOf(context).width < 360 ? 2 : null,
          overflow: MediaQuery.sizeOf(context).width < 360
              ? TextOverflow.ellipsis
              : TextOverflow.visible,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontSize: MediaQuery.sizeOf(context).width < 360 ? 18 : null,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(subtitle!, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (action == null) return titleBlock;
        if (constraints.maxWidth < 440) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              titleBlock,
              const SizedBox(height: AppSpacing.xs),
              Align(alignment: Alignment.centerRight, child: action!),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: titleBlock),
            action!,
          ],
        );
      },
    );
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.subtitle,
    this.onTap,
    this.showEditIcon = false,
  });

  final String title;
  final String value;
  final IconData icon;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool showEditIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = Container(
      decoration: AppDecorations.primaryCard(context),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: AppDecorations.iconTile(context),
                  alignment: Alignment.center,
                  child: Icon(
                    icon,
                    color: theme.colorScheme.onSurfaceVariant,
                    size: 18,
                  ),
                ),
                const Spacer(),
                if (showEditIcon || onTap != null)
                  Icon(
                    AppIcons.edit,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                softWrap: false,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(title, style: theme.textTheme.bodyMedium),
            if (subtitle != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(subtitle!, style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
    if (onTap == null) {
      return content;
    }
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: content,
      ),
    );
  }
}

/// Reusable segmented unit preference selector (`kg`/`lbs` and optional `km`/`mi`).
class UnitsSegmentedSelector extends StatelessWidget {
  const UnitsSegmentedSelector({
    super.key,
    required this.weightUnit,
    required this.onWeightUnitChanged,
    this.distanceUnit,
    this.onDistanceUnitChanged,
    this.compact = false,
  });

  final WeightUnit weightUnit;
  final ValueChanged<WeightUnit> onWeightUnitChanged;
  final DistanceUnit? distanceUnit;
  final ValueChanged<DistanceUnit>? onDistanceUnitChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);
    final showDistance = distanceUnit != null && onDistanceUnitChanged != null;

    if (compact) {
      return Row(
        children: [
          Expanded(
            child: SegmentedButton<WeightUnit>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: WeightUnit.kg,
                  label: Text(tr.weightUnitKgOption),
                ),
                ButtonSegment(
                  value: WeightUnit.lbs,
                  label: Text(tr.weightUnitLbsOption),
                ),
              ],
              selected: {weightUnit},
              onSelectionChanged: (sel) => onWeightUnitChanged(sel.first),
            ),
          ),
          if (showDistance) ...[
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: SegmentedButton<DistanceUnit>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: DistanceUnit.km,
                    label: Text(tr.distanceUnitKmOption),
                  ),
                  ButtonSegment(
                    value: DistanceUnit.mi,
                    label: Text(tr.distanceUnitMiOption),
                  ),
                ],
                selected: {distanceUnit!},
                onSelectionChanged: (sel) => onDistanceUnitChanged!(sel.first),
              ),
            ),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr.weightUnitLabel, style: theme.textTheme.labelMedium),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<WeightUnit>(
            segments: [
              ButtonSegment(
                value: WeightUnit.kg,
                icon: const Icon(Icons.monitor_weight_outlined, size: 16),
                label: Text(
                  '${tr.weightUnitKgOption} · ${tr.isEnglish ? 'Kilograms' : 'Kilogramos'}',
                ),
              ),
              ButtonSegment(
                value: WeightUnit.lbs,
                icon: const Icon(Icons.fitness_center_outlined, size: 16),
                label: Text(
                  '${tr.weightUnitLbsOption} · ${tr.isEnglish ? 'Pounds' : 'Libras'}',
                ),
              ),
            ],
            selected: {weightUnit},
            onSelectionChanged: (sel) => onWeightUnitChanged(sel.first),
          ),
        ),
        if (showDistance) ...[
          const SizedBox(height: AppSpacing.md),
          Text(tr.distanceUnitLabel, style: theme.textTheme.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<DistanceUnit>(
              segments: [
                ButtonSegment(
                  value: DistanceUnit.km,
                  icon: const Icon(Icons.route_outlined, size: 16),
                  label: Text(
                    '${tr.distanceUnitKmOption} · ${tr.isEnglish ? 'Kilometers' : 'Kilómetros'}',
                  ),
                ),
                ButtonSegment(
                  value: DistanceUnit.mi,
                  icon: const Icon(Icons.directions_run_outlined, size: 16),
                  label: Text(
                    '${tr.distanceUnitMiOption} · ${tr.isEnglish ? 'Miles' : 'Millas'}',
                  ),
                ),
              ],
              selected: {distanceUnit!},
              onSelectionChanged: (sel) => onDistanceUnitChanged!(sel.first),
            ),
          ),
        ],
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.action,
  });

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.fitness_center_rounded,
              size: 56,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (action != null) ...[
              const SizedBox(height: AppSpacing.lg),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.keyboardType,
    this.obscureText = false,
    this.maxLines = 1,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;
  final bool obscureText;
  final int maxLines;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      maxLines: maxLines,
      onChanged: onChanged,
      decoration: InputDecoration(labelText: label),
    );
  }
}

String formatDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  if (hours > 0) {
    return '$hours:$minutes:$seconds';
  }
  return '$minutes:$seconds';
}
