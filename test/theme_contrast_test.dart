import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/widgets/muscle_map_widget.dart';

double _channelLuminance(double channel) {
  return channel <= 0.03928
      ? channel / 12.92
      : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
}

double _relativeLuminance(Color color) {
  final r = _channelLuminance(color.r);
  final g = _channelLuminance(color.g);
  final b = _channelLuminance(color.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double _contrastRatio(Color a, Color b) {
  final l1 = _relativeLuminance(a);
  final l2 = _relativeLuminance(b);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WCAG contrast for Light & Dark theme tokens', () {
    for (final entry in [
      ('light', AppTheme.light, false),
      ('dark', AppTheme.dark, true),
    ]) {
      final modeName = entry.$1;
      final buildTheme = entry.$2;
      final isDark = entry.$3;

      testWidgets('$modeName text tokens meet WCAG AA >= 4.5:1', (
        tester,
      ) async {
        late ThemeData theme;
        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(),
            home: Builder(
              builder: (context) {
                theme = Theme.of(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        final tokens = theme.extension<AppThemeTokens>()!;
        final scheme = theme.colorScheme;

        expect(
          _contrastRatio(scheme.onSurface, tokens.background),
          greaterThanOrEqualTo(4.5),
          reason: '$modeName onSurface on background',
        );
        expect(
          _contrastRatio(scheme.onSurface, tokens.surface),
          greaterThanOrEqualTo(4.5),
          reason: '$modeName onSurface on surface',
        );
        expect(
          _contrastRatio(scheme.onSurface, tokens.surfaceElevated),
          greaterThanOrEqualTo(4.5),
          reason: '$modeName onSurface on surfaceElevated',
        );
        expect(
          _contrastRatio(tokens.textSecondary, tokens.background),
          greaterThanOrEqualTo(4.5),
          reason: '$modeName textSecondary on background',
        );
        expect(
          _contrastRatio(tokens.textSecondary, tokens.surface),
          greaterThanOrEqualTo(4.5),
          reason: '$modeName textSecondary on surface',
        );
        expect(
          _contrastRatio(tokens.textSecondary, tokens.surfaceElevated),
          greaterThanOrEqualTo(4.5),
          reason: '$modeName textSecondary on surfaceElevated',
        );
        expect(
          _contrastRatio(scheme.onPrimary, scheme.primary),
          greaterThanOrEqualTo(4.5),
          reason: '$modeName onPrimary on primary',
        );
        expect(
          _contrastRatio(tokens.onLime, tokens.limeFill),
          greaterThanOrEqualTo(4.5),
          reason: '$modeName onLime on limeFill',
        );
        expect(
          _contrastRatio(tokens.limeTextAccent, tokens.surface),
          greaterThanOrEqualTo(4.5),
          reason: '$modeName limeTextAccent on surface',
        );
      });

      testWidgets(
        '$modeName interactive controls and muscle outlines meet >= 3:1',
        (tester) async {
          late ThemeData theme;
          await tester.pumpWidget(
            MaterialApp(
              theme: buildTheme(),
              home: Builder(
                builder: (context) {
                  theme = Theme.of(context);
                  return const SizedBox.shrink();
                },
              ),
            ),
          );
          final tokens = theme.extension<AppThemeTokens>()!;
          final switchTheme = theme.switchTheme;
          final selectedThumb = switchTheme.thumbColor!.resolve({
            WidgetState.selected,
          })!;
          final selectedTrack = switchTheme.trackColor!.resolve({
            WidgetState.selected,
          })!;
          final offThumb = switchTheme.thumbColor!.resolve({})!;
          final offTrack = switchTheme.trackColor!.resolve({})!;
          final offOutline = switchTheme.trackOutlineColor!.resolve({})!;

          expect(
            _contrastRatio(selectedThumb, selectedTrack),
            greaterThanOrEqualTo(3.0),
            reason: '$modeName selected switch thumb vs track',
          );
          expect(
            _contrastRatio(offThumb, offTrack),
            greaterThanOrEqualTo(3.0),
            reason: '$modeName unselected switch thumb vs track',
          );
          expect(
            _contrastRatio(offOutline, tokens.surface),
            greaterThanOrEqualTo(3.0),
            reason: '$modeName unselected switch track outline vs card surface',
          );

          final silhouetteFill = isDark ? AppColors.darkSurface : Colors.white;
          final inactiveFill = muscleHeatColorForLevel(
            MuscleHeatLevel.none,
            isDark: isDark,
          );
          final silhouetteStroke = muscleSilhouetteStrokeColor(isDark: isDark);
          final muscleStroke = muscleOutlineColor(isDark: isDark);

          expect(
            _contrastRatio(silhouetteStroke, silhouetteFill),
            greaterThanOrEqualTo(3.0),
            reason: '$modeName muscle silhouette outline vs body fill',
          );
          expect(
            _contrastRatio(muscleStroke, inactiveFill),
            greaterThanOrEqualTo(3.0),
            reason: '$modeName muscle outline vs inactive muscle fill',
          );
        },
      );
    }
  });
}
