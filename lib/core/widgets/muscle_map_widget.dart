import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_theme.dart';
import '../localization/app_translations.dart';
import '../models/app_models.dart';

/// All anatomical SVG muscle path IDs present across `muscle_front.svg` and
/// `muscle_back.svg`.
const List<String> allMuscleSvgIds = [
  // Front
  'chest',
  'front_delt',
  'side_delt',
  'biceps',
  'forearm_front',
  'abs',
  'obliques',
  'hip_flexors',
  'quads',
  'adductors',
  'tibialis',
  // Back
  'rear_delt',
  'triceps',
  'forearm_back',
  'upper_traps',
  'mid_traps',
  'lats',
  'lower_back',
  'glute_max',
  'glute_med',
  'hamstrings',
  'calves',
];

/// Translates raw ES/EN muscle labels (from `exercises_dataset.json`, UI chips,
/// or `MuscleGroup`) into canonical anatomical SVG muscle IDs.
Set<String> mapMuscleNamesToSvgIds(
  Iterable<String> names, {
  MuscleGroup? fallbackGroup,
}) {
  final ids = <String>{};
  for (final raw in names) {
    ids.addAll(mapSingleMuscleNameToSvgIds(raw));
  }
  if (ids.isEmpty && fallbackGroup != null) {
    ids.addAll(mapMuscleGroupToSvgIds(fallbackGroup));
  }
  return ids;
}

/// Translates a single ES/EN muscle name into SVG muscle path IDs.
Set<String> mapSingleMuscleNameToSvgIds(String rawName) {
  final normalized = _normalizeMuscleToken(rawName);
  if (normalized.isEmpty) return const {};

  // Specific compound terms checked first before broader fallbacks.
  if (normalized.contains('pectoral') ||
      normalized.contains('pecho') ||
      normalized.contains('chest')) {
    return const {'chest'};
  }
  if (normalized.contains('latissimus') ||
      normalized.contains('dorsal') ||
      normalized == 'lats') {
    return const {'lats'};
  }
  if (normalized.contains('upper back') ||
      normalized.contains('espalda superior') ||
      normalized.contains('rhomboid') ||
      normalized.contains('romboides')) {
    return const {'mid_traps'};
  }
  if (normalized.contains('lower back') ||
      normalized.contains('espalda baja') ||
      normalized.contains('lumbar') ||
      normalized.contains('spine') ||
      normalized.contains('columna vertebral') ||
      normalized.contains('erector')) {
    return const {'lower_back'};
  }
  if (normalized == 'back' || normalized == 'espalda') {
    return const {'lats', 'mid_traps', 'lower_back'};
  }
  if (normalized.contains('trap') ||
      normalized.contains('levator scapulae') ||
      normalized.contains('elevador de la escapula')) {
    return const {'upper_traps', 'mid_traps'};
  }
  if (normalized.contains('rear delt') ||
      normalized.contains('posterior delt') ||
      normalized.contains('deltoides posterior') ||
      normalized.contains('rotator cuff') ||
      normalized.contains('manguito rotador')) {
    return const {'rear_delt'};
  }
  if (normalized.contains('front delt') ||
      normalized.contains('anterior delt') ||
      normalized.contains('deltoides anterior')) {
    return const {'front_delt'};
  }
  if (normalized.contains('side delt') ||
      normalized.contains('lateral delt') ||
      normalized.contains('deltoides lateral')) {
    return const {'side_delt'};
  }
  if (normalized.contains('delt') ||
      normalized.contains('shoulder') ||
      normalized.contains('hombro')) {
    return const {'front_delt', 'side_delt', 'rear_delt'};
  }
  if (normalized.contains('bicep') ||
      normalized.contains('brachialis') ||
      normalized.contains('braquial')) {
    return const {'biceps'};
  }
  if (normalized.contains('tricep')) {
    return const {'triceps'};
  }
  if (normalized.contains('forearm') ||
      normalized.contains('antebrazo') ||
      normalized.contains('lower arm') ||
      normalized.contains('wrist') ||
      normalized.contains('muneca') ||
      normalized.contains('grip') ||
      normalized.contains('agarre') ||
      normalized == 'hands' ||
      normalized == 'manos') {
    return const {'forearm_front', 'forearm_back'};
  }
  if (normalized.contains('upper arm') ||
      normalized == 'arms' ||
      normalized == 'brazos') {
    return const {'biceps', 'triceps'};
  }
  if (normalized.contains('oblique') ||
      normalized.contains('oblicuo') ||
      normalized.contains('serratus') ||
      normalized.contains('serrato')) {
    return const {'obliques'};
  }
  if (normalized == 'core') {
    return const {'abs', 'obliques', 'lower_back'};
  }
  if (normalized.contains('abs') ||
      normalized.contains('abdom')) {
    return const {'abs'};
  }
  if (normalized.contains('hip flexor') ||
      normalized.contains('flexores de cadera')) {
    return const {'hip_flexors'};
  }
  if (normalized.contains('adductor') ||
      normalized.contains('aductor') ||
      normalized.contains('inner thigh') ||
      normalized.contains('muslos internos') ||
      normalized.contains('groin') ||
      normalized.contains('ingle')) {
    return const {'adductors'};
  }
  if (normalized.contains('abductor')) {
    return const {'glute_med'};
  }
  if (normalized.contains('glute')) {
    return const {'glute_max', 'glute_med'};
  }
  if (normalized.contains('quad') || normalized.contains('cuadricep')) {
    return const {'quads'};
  }
  if (normalized.contains('hamstring') ||
      normalized.contains('isquiotibial') ||
      normalized.contains('femoral')) {
    return const {'hamstrings'};
  }
  if (normalized.contains('calve') ||
      normalized.contains('calf') ||
      normalized.contains('gemelo') ||
      normalized.contains('soleus') ||
      normalized.contains('soleo')) {
    return const {'calves'};
  }
  if (normalized.contains('shin') ||
      normalized.contains('espinilla') ||
      normalized.contains('tibial')) {
    return const {'tibialis'};
  }
  if (normalized.contains('leg') || normalized.contains('pierna')) {
    return const {'quads', 'hamstrings', 'glute_max', 'calves'};
  }
  if (normalized.contains('full body')) {
    return const {'chest', 'lats', 'quads', 'hamstrings', 'abs', 'front_delt'};
  }
  return const {};
}

/// Fallback mapping from high-level [MuscleGroup] to SVG IDs.
Set<String> mapMuscleGroupToSvgIds(MuscleGroup group) {
  return switch (group) {
    MuscleGroup.chest => const {'chest'},
    MuscleGroup.back => const {'lats', 'mid_traps', 'lower_back'},
    MuscleGroup.shoulders => const {'front_delt', 'side_delt', 'rear_delt'},
    MuscleGroup.legs => const {'quads', 'hamstrings', 'glute_max', 'calves'},
    MuscleGroup.biceps => const {'biceps'},
    MuscleGroup.triceps => const {'triceps'},
    MuscleGroup.core => const {'abs', 'obliques'},
    MuscleGroup.calves => const {'calves'},
    MuscleGroup.arms => const {'biceps', 'triceps', 'forearm_front', 'forearm_back'},
    MuscleGroup.fullBody => const {
        'chest',
        'lats',
        'quads',
        'hamstrings',
        'abs',
        'front_delt',
      },
  };
}

String _normalizeMuscleToken(String value) {
  var normalized = value.toLowerCase().trim();
  const accents = {
    'á': 'a',
    'à': 'a',
    'ä': 'a',
    'â': 'a',
    'é': 'e',
    'è': 'e',
    'ë': 'e',
    'ê': 'e',
    'í': 'i',
    'ì': 'i',
    'ï': 'i',
    'î': 'i',
    'ó': 'o',
    'ò': 'o',
    'ö': 'o',
    'ô': 'o',
    'ú': 'u',
    'ù': 'u',
    'ü': 'u',
    'û': 'u',
    'ñ': 'n',
  };
  accents.forEach((k, v) => normalized = normalized.replaceAll(k, v));
  return normalized.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

/// Replaces `#SILHOUETTE_FILL`, `#SILHOUETTE_STROKE`, `#MUSCLE_STROKE` and every
/// `#M_<ID>` token in [svgTemplate] according to primary/secondary highlight sets
/// and [isDark] theme palette.
String applyMuscleMapColors({
  required String svgTemplate,
  required Set<String> primaryIds,
  required Set<String> secondaryIds,
  required bool isDark,
}) {
  const primaryHex = '#B4F72E';
  final secondaryHex = isDark ? '#4D6B14' : '#D9F99D';
  final inactiveHex = isDark ? '#242424' : '#E5E2D9';
  final silhouetteFill = isDark ? '#141414' : '#F7F4EB';
  final silhouetteStroke = isDark ? '#424242' : '#111111';
  final muscleStroke = isDark ? '#424242' : '#111111';

  var svg = svgTemplate
      .replaceAll('#SILHOUETTE_FILL', silhouetteFill)
      .replaceAll('#SILHOUETTE_STROKE', silhouetteStroke)
      .replaceAll('#MUSCLE_STROKE', muscleStroke);

  for (final id in allMuscleSvgIds) {
    final token = '#M_${id.toUpperCase()}';
    final String colorHex;
    if (primaryIds.contains(id)) {
      colorHex = primaryHex;
    } else if (secondaryIds.contains(id)) {
      colorHex = secondaryHex;
    } else {
      colorHex = inactiveHex;
    }
    svg = svg.replaceAll(token, colorHex);
  }
  return svg;
}

/// Reusable neobrutalist side-by-side anatomical front & back SVG muscle map.
class MuscleMapWidget extends StatefulWidget {
  const MuscleMapWidget({
    super.key,
    required this.primaryMuscles,
    this.secondaryMuscles = const [],
    this.fallbackMuscleGroup,
    this.height = 175,
    this.showLegend = true,
    this.showViewLabels = true,
  });

  final List<String> primaryMuscles;
  final List<String> secondaryMuscles;
  final MuscleGroup? fallbackMuscleGroup;
  final double height;
  final bool showLegend;
  final bool showViewLabels;

  static const String frontAssetPath = 'assets/svg/muscle_front.svg';
  static const String backAssetPath = 'assets/svg/muscle_back.svg';

  static Future<({String front, String back})>? _cachedTemplatesFuture;
  static ({String front, String back})? _memoryTemplates;

  /// Preloads and caches raw SVG templates in memory so subsequent renders and
  /// share-card captures stay instant without async flicker.
  static Future<({String front, String back})> loadTemplates() {
    return _cachedTemplatesFuture ??= Future.wait([
      rootBundle.loadString(frontAssetPath),
      rootBundle.loadString(backAssetPath),
    ]).then((values) {
      final loaded = (front: values[0], back: values[1]);
      _memoryTemplates = loaded;
      return loaded;
    });
  }

  @override
  State<MuscleMapWidget> createState() => _MuscleMapWidgetState();
}

class _MuscleMapWidgetState extends State<MuscleMapWidget> {
  ({String front, String back})? _templates;

  @override
  void initState() {
    super.initState();
    _templates = MuscleMapWidget._memoryTemplates;
    if (_templates == null) {
      MuscleMapWidget.loadTemplates().then((loaded) {
        if (mounted) {
          setState(() => _templates = loaded);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = AppDecorations.isDark(context);
    final tr = context.tr;

    final primaryIds = mapMuscleNamesToSvgIds(
      widget.primaryMuscles,
      fallbackGroup: widget.fallbackMuscleGroup,
    );
    final rawSecondaryIds = mapMuscleNamesToSvgIds(widget.secondaryMuscles);
    final secondaryIds = rawSecondaryIds.difference(primaryIds);

    final templates = _templates;
    if (templates == null) {
      return SizedBox(
        height: widget.height + (widget.showLegend ? 32 : 0),
      );
    }

    final frontSvg = applyMuscleMapColors(
      svgTemplate: templates.front,
      primaryIds: primaryIds,
      secondaryIds: secondaryIds,
      isDark: isDark,
    );
    final backSvg = applyMuscleMapColors(
      svgTemplate: templates.back,
      primaryIds: primaryIds,
      secondaryIds: secondaryIds,
      isDark: isDark,
    );

    final secondaryColor =
        isDark ? const Color(0xFF4D6B14) : const Color(0xFFD9F99D);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: widget.height,
                    child: SvgPicture.string(
                      frontSvg,
                      fit: BoxFit.contain,
                    ),
                  ),
                  if (widget.showViewLabels) ...[
                    const SizedBox(height: 4),
                    Text(
                      tr.muscleViewFront,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: widget.height,
                    child: SvgPicture.string(
                      backSvg,
                      fit: BoxFit.contain,
                    ),
                  ),
                  if (widget.showViewLabels) ...[
                    const SizedBox(height: 4),
                    Text(
                      tr.muscleViewBack,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (widget.showLegend) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            children: [
              _LegendDot(
                color: AppColors.primary,
                label: tr.muscleLegendPrimary,
                isDark: isDark,
              ),
              _LegendDot(
                color: secondaryColor,
                label: tr.muscleLegendSecondary,
                isDark: isDark,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    required this.isDark,
  });

  final Color color;
  final String label;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: isDark ? AppColors.darkHardShadow : AppColors.ink,
              width: 1.2,
            ),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
