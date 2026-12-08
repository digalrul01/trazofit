import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_theme.dart';
import '../../features/home/presentation/controllers/app_controller.dart';
import '../localization/app_translations.dart';
import '../models/app_models.dart';
import 'muscle_map_anatomy.dart';

export 'muscle_map_anatomy.dart' show AnatomySlug, MuscleBodyGender, MuscleBodySide;

/// Weekly workload intensity bucket for anatomical muscle heatmap rendering.
enum MuscleHeatLevel { none, low, medium, high }

/// Deep-projection and joint overlay region IDs rendered with dashed strokes
/// and hidden (`fill="none" stroke="none"`) when inactive so surface anatomy
/// stays crisp.
const Set<String> deepMuscleSvgIds = {
  // Front deep & joint overlays
  'front-iliopsoas-projection-r',
  'front-iliopsoas-projection-l',
  'front-vastus-intermedius-projection-r',
  'front-vastus-intermedius-projection-l',
  'front-ankle-region-r',
  'front-ankle-region-l',
  // Back deep & joint overlays
  'back-rhomboid-projection-l',
  'back-rhomboid-projection-r',
  'back-quadratus-lumborum-projection-l',
  'back-quadratus-lumborum-projection-r',
  'back-multifidus-projection-l',
  'back-multifidus-projection-r',
  'back-gluteus-minimus-projection-l',
  'back-gluteus-minimus-projection-r',
  'back-ankle-region-l',
  'back-ankle-region-r',
};

/// All anatomical SVG muscle path IDs present across `regions-front.svg` and
/// `regions-back.svg` (110 paths total).
const List<String> allMuscleSvgIds = [
  // Front surface (50)
  'front-sternocleidomastoid-r',
  'front-sternocleidomastoid-l',
  'front-trapezius-upper-r',
  'front-trapezius-upper-l',
  'front-pectoralis-major-r',
  'front-pectoralis-major-l',
  'front-deltoid-r',
  'front-deltoid-l',
  'front-biceps-brachii-r',
  'front-biceps-brachii-l',
  'front-triceps-edge-r',
  'front-triceps-edge-l',
  'front-brachioradialis-r',
  'front-brachioradialis-l',
  'front-forearm-flexors-r',
  'front-forearm-flexors-l',
  'front-latissimus-edge-r',
  'front-latissimus-edge-l',
  'front-rectus-abdominis-upper-r',
  'front-rectus-abdominis-upper-l',
  'front-rectus-abdominis-middle-r',
  'front-rectus-abdominis-middle-l',
  'front-rectus-abdominis-lower-r',
  'front-rectus-abdominis-lower-l',
  'front-rectus-abdominis-inferior-r',
  'front-rectus-abdominis-inferior-l',
  'front-external-oblique-r',
  'front-external-oblique-l',
  'front-tensor-fasciae-latae-r',
  'front-tensor-fasciae-latae-l',
  'front-rectus-femoris-r',
  'front-rectus-femoris-l',
  'front-vastus-lateralis-r',
  'front-vastus-lateralis-l',
  'front-vastus-medialis-r',
  'front-vastus-medialis-l',
  'front-sartorius-r',
  'front-sartorius-l',
  'front-adductors-r',
  'front-adductors-l',
  'front-gracilis-r',
  'front-gracilis-l',
  'front-tibialis-anterior-r',
  'front-tibialis-anterior-l',
  'front-anterior-extensors-r',
  'front-anterior-extensors-l',
  'front-calf-medial-edge-r',
  'front-calf-medial-edge-l',
  'front-soleus-edge-r',
  'front-soleus-edge-l',
  // Front deep projections & joint overlays (6)
  'front-iliopsoas-projection-r',
  'front-iliopsoas-projection-l',
  'front-vastus-intermedius-projection-r',
  'front-vastus-intermedius-projection-l',
  'front-ankle-region-r',
  'front-ankle-region-l',
  // Back surface (44)
  'back-posterior-neck-l',
  'back-posterior-neck-r',
  'back-trapezius-upper-l',
  'back-trapezius-upper-r',
  'back-trapezius-middle-l',
  'back-trapezius-middle-r',
  'back-trapezius-lower-l',
  'back-trapezius-lower-r',
  'back-deltoid-l',
  'back-deltoid-r',
  'back-triceps-lateral-l',
  'back-triceps-lateral-r',
  'back-triceps-long-l',
  'back-triceps-long-r',
  'back-forearm-extensors-l',
  'back-forearm-extensors-r',
  'back-brachioradialis-edge-l',
  'back-brachioradialis-edge-r',
  'back-latissimus-dorsi-l',
  'back-latissimus-dorsi-r',
  'back-external-oblique-edge-l',
  'back-external-oblique-edge-r',
  'back-lumbar-erectors-l',
  'back-lumbar-erectors-r',
  'back-gluteus-medius-l',
  'back-gluteus-medius-r',
  'back-gluteus-maximus-l',
  'back-gluteus-maximus-r',
  'back-biceps-femoris-l',
  'back-biceps-femoris-r',
  'back-semitendinosus-l',
  'back-semitendinosus-r',
  'back-semimembranosus-l',
  'back-semimembranosus-r',
  'back-adductor-magnus-edge-l',
  'back-adductor-magnus-edge-r',
  'back-gastrocnemius-lateral-l',
  'back-gastrocnemius-lateral-r',
  'back-gastrocnemius-medial-l',
  'back-gastrocnemius-medial-r',
  'back-soleus-lateral-l',
  'back-soleus-lateral-r',
  'back-soleus-medial-l',
  'back-soleus-medial-r',
  // Back deep projections & joint overlays (10)
  'back-rhomboid-projection-l',
  'back-rhomboid-projection-r',
  'back-quadratus-lumborum-projection-l',
  'back-quadratus-lumborum-projection-r',
  'back-multifidus-projection-l',
  'back-multifidus-projection-r',
  'back-gluteus-minimus-projection-l',
  'back-gluteus-minimus-projection-r',
  'back-ankle-region-l',
  'back-ankle-region-r',
];

const Set<String> _chestIds = {
  'front-pectoralis-major-r',
  'front-pectoralis-major-l',
};

const Set<String> _frontDeltsIds = {'front-deltoid-r', 'front-deltoid-l'};

const Set<String> _rearDeltsIds = {'back-deltoid-l', 'back-deltoid-r'};

const Set<String> _allDeltsIds = {..._frontDeltsIds, ..._rearDeltsIds};

const Set<String> _bicepsIds = {
  'front-biceps-brachii-r',
  'front-biceps-brachii-l',
};

const Set<String> _tricepsIds = {
  'back-triceps-lateral-l',
  'back-triceps-lateral-r',
  'back-triceps-long-l',
  'back-triceps-long-r',
  'front-triceps-edge-r',
  'front-triceps-edge-l',
};

const Set<String> _forearmsIds = {
  'front-brachioradialis-r',
  'front-brachioradialis-l',
  'front-forearm-flexors-r',
  'front-forearm-flexors-l',
  'back-forearm-extensors-l',
  'back-forearm-extensors-r',
  'back-brachioradialis-edge-l',
  'back-brachioradialis-edge-r',
};

const Set<String> _absIds = {
  'front-rectus-abdominis-upper-r',
  'front-rectus-abdominis-upper-l',
  'front-rectus-abdominis-middle-r',
  'front-rectus-abdominis-middle-l',
  'front-rectus-abdominis-lower-r',
  'front-rectus-abdominis-lower-l',
  'front-rectus-abdominis-inferior-r',
  'front-rectus-abdominis-inferior-l',
};

const Set<String> _obliquesIds = {
  'front-external-oblique-r',
  'front-external-oblique-l',
  'back-external-oblique-edge-l',
  'back-external-oblique-edge-r',
};

const Set<String> _latsIds = {
  'back-latissimus-dorsi-l',
  'back-latissimus-dorsi-r',
  'front-latissimus-edge-r',
  'front-latissimus-edge-l',
};

const Set<String> _trapsIds = {
  'front-trapezius-upper-r',
  'front-trapezius-upper-l',
  'back-trapezius-upper-l',
  'back-trapezius-upper-r',
  'back-trapezius-middle-l',
  'back-trapezius-middle-r',
  'back-trapezius-lower-l',
  'back-trapezius-lower-r',
};

const Set<String> _upperBackIds = {
  'back-trapezius-middle-l',
  'back-trapezius-middle-r',
  'back-trapezius-lower-l',
  'back-trapezius-lower-r',
  'back-rhomboid-projection-l',
  'back-rhomboid-projection-r',
};

const Set<String> _lowerBackIds = {
  'back-lumbar-erectors-l',
  'back-lumbar-erectors-r',
  'back-quadratus-lumborum-projection-l',
  'back-quadratus-lumborum-projection-r',
  'back-multifidus-projection-l',
  'back-multifidus-projection-r',
};

const Set<String> _genericBackIds = {
  ..._latsIds,
  'back-trapezius-middle-l',
  'back-trapezius-middle-r',
  'back-trapezius-lower-l',
  'back-trapezius-lower-r',
  'back-lumbar-erectors-l',
  'back-lumbar-erectors-r',
};

const Set<String> _glutesIds = {
  'back-gluteus-maximus-l',
  'back-gluteus-maximus-r',
  'back-gluteus-medius-l',
  'back-gluteus-medius-r',
  'back-gluteus-minimus-projection-l',
  'back-gluteus-minimus-projection-r',
};

const Set<String> _abductorsIds = {
  'back-gluteus-medius-l',
  'back-gluteus-medius-r',
  'back-gluteus-minimus-projection-l',
  'back-gluteus-minimus-projection-r',
  'front-tensor-fasciae-latae-r',
  'front-tensor-fasciae-latae-l',
};

const Set<String> _hipFlexorsIds = {
  'front-iliopsoas-projection-r',
  'front-iliopsoas-projection-l',
  'front-tensor-fasciae-latae-r',
  'front-tensor-fasciae-latae-l',
  'front-sartorius-r',
  'front-sartorius-l',
  'front-rectus-femoris-r',
  'front-rectus-femoris-l',
};

const Set<String> _quadsIds = {
  'front-rectus-femoris-r',
  'front-rectus-femoris-l',
  'front-vastus-lateralis-r',
  'front-vastus-lateralis-l',
  'front-vastus-medialis-r',
  'front-vastus-medialis-l',
  'front-vastus-intermedius-projection-r',
  'front-vastus-intermedius-projection-l',
  'front-sartorius-r',
  'front-sartorius-l',
};

const Set<String> _hamstringsIds = {
  'back-biceps-femoris-l',
  'back-biceps-femoris-r',
  'back-semitendinosus-l',
  'back-semitendinosus-r',
  'back-semimembranosus-l',
  'back-semimembranosus-r',
};

const Set<String> _adductorsIds = {
  'front-adductors-r',
  'front-adductors-l',
  'front-gracilis-r',
  'front-gracilis-l',
  'back-adductor-magnus-edge-l',
  'back-adductor-magnus-edge-r',
};

const Set<String> _soleusIds = {
  'back-soleus-lateral-l',
  'back-soleus-lateral-r',
  'back-soleus-medial-l',
  'back-soleus-medial-r',
  'front-soleus-edge-r',
  'front-soleus-edge-l',
};

const Set<String> _calvesIds = {
  'back-gastrocnemius-lateral-l',
  'back-gastrocnemius-lateral-r',
  'back-gastrocnemius-medial-l',
  'back-gastrocnemius-medial-r',
  'front-calf-medial-edge-r',
  'front-calf-medial-edge-l',
  ..._soleusIds,
};

const Set<String> _shinsIds = {
  'front-tibialis-anterior-r',
  'front-tibialis-anterior-l',
  'front-anterior-extensors-r',
  'front-anterior-extensors-l',
};

const Set<String> _neckIds = {
  'front-sternocleidomastoid-r',
  'front-sternocleidomastoid-l',
  'back-posterior-neck-l',
  'back-posterior-neck-r',
};

const Set<String> _ankleIds = {
  'front-ankle-region-r',
  'front-ankle-region-l',
  'back-ankle-region-l',
  'back-ankle-region-r',
};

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
    return _chestIds;
  }
  if (normalized.contains('latissimus') ||
      normalized.contains('dorsal') ||
      normalized == 'lats') {
    return _latsIds;
  }
  if (normalized.contains('upper back') ||
      normalized.contains('espalda superior') ||
      normalized.contains('rhomboid') ||
      normalized.contains('romboides')) {
    return _upperBackIds;
  }
  if (normalized.contains('lower back') ||
      normalized.contains('espalda baja') ||
      normalized.contains('lumbar') ||
      normalized.contains('spine') ||
      normalized.contains('columna vertebral') ||
      normalized.contains('erector')) {
    return _lowerBackIds;
  }
  if (normalized == 'back' || normalized == 'espalda') {
    return _genericBackIds;
  }
  if (normalized.contains('trap') ||
      normalized.contains('levator scapulae') ||
      normalized.contains('elevador de la escapula')) {
    return _trapsIds;
  }
  if (normalized.contains('neck') ||
      normalized.contains('cuello') ||
      normalized.contains('sternocleidomastoid') ||
      normalized.contains('esternocleidomastoideo')) {
    return _neckIds;
  }
  if (normalized.contains('rear delt') ||
      normalized.contains('posterior delt') ||
      normalized.contains('deltoides posterior') ||
      normalized.contains('rotator cuff') ||
      normalized.contains('manguito rotador')) {
    return _rearDeltsIds;
  }
  if (normalized.contains('front delt') ||
      normalized.contains('anterior delt') ||
      normalized.contains('deltoides anterior')) {
    return _frontDeltsIds;
  }
  if (normalized.contains('side delt') ||
      normalized.contains('lateral delt') ||
      normalized.contains('deltoides lateral')) {
    return _frontDeltsIds;
  }
  if (normalized.contains('delt') ||
      normalized.contains('shoulder') ||
      normalized.contains('hombro')) {
    return _allDeltsIds;
  }
  if (normalized.contains('bicep') ||
      normalized.contains('brachialis') ||
      normalized.contains('braquial')) {
    return _bicepsIds;
  }
  if (normalized.contains('tricep')) {
    return _tricepsIds;
  }
  if (normalized.contains('forearm') ||
      normalized.contains('antebrazo') ||
      normalized.contains('brachioradialis') ||
      normalized.contains('braquiorradial') ||
      normalized.contains('lower arm') ||
      normalized.contains('wrist') ||
      normalized.contains('muneca') ||
      normalized.contains('grip') ||
      normalized.contains('agarre') ||
      normalized == 'hands' ||
      normalized == 'manos') {
    return _forearmsIds;
  }
  if (normalized.contains('upper arm') ||
      normalized == 'arms' ||
      normalized == 'brazos') {
    return {..._bicepsIds, ..._tricepsIds};
  }
  if (normalized.contains('oblique') ||
      normalized.contains('oblicuo') ||
      normalized.contains('serratus') ||
      normalized.contains('serrato')) {
    return _obliquesIds;
  }
  if (normalized == 'core') {
    return {..._absIds, ..._obliquesIds, ..._lowerBackIds};
  }
  if (normalized.contains('abs') || normalized.contains('abdom')) {
    return _absIds;
  }
  if (normalized.contains('hip flexor') ||
      normalized.contains('flexores de cadera') ||
      normalized.contains('iliopsoas') ||
      normalized.contains('psoas')) {
    return _hipFlexorsIds;
  }
  if (normalized.contains('adductor') ||
      normalized.contains('aductor') ||
      normalized.contains('gracilis') ||
      normalized.contains('inner thigh') ||
      normalized.contains('muslos internos') ||
      normalized.contains('groin') ||
      normalized.contains('ingle')) {
    return _adductorsIds;
  }
  if (normalized.contains('abductor')) {
    return _abductorsIds;
  }
  if (normalized.contains('glute')) {
    return _glutesIds;
  }
  if (normalized.contains('quad') || normalized.contains('cuadricep')) {
    return _quadsIds;
  }
  if (normalized.contains('hamstring') ||
      normalized.contains('isquiotibial') ||
      normalized.contains('femoral')) {
    return _hamstringsIds;
  }
  if (normalized.contains('soleus') || normalized.contains('soleo')) {
    return _soleusIds;
  }
  if (normalized.contains('calve') ||
      normalized.contains('calf') ||
      normalized.contains('gemelo') ||
      normalized.contains('gastrocnemius')) {
    return _calvesIds;
  }
  if (normalized.contains('shin') ||
      normalized.contains('espinilla') ||
      normalized.contains('tibial')) {
    return _shinsIds;
  }
  if (normalized.contains('ankle') || normalized.contains('tobillo')) {
    return _ankleIds;
  }
  if (normalized.contains('leg') || normalized.contains('pierna')) {
    return {..._quadsIds, ..._hamstringsIds, ..._glutesIds, ..._calvesIds};
  }
  if (normalized.contains('full body')) {
    return {
      ..._chestIds,
      ..._latsIds,
      ..._quadsIds,
      ..._hamstringsIds,
      ..._absIds,
      ..._allDeltsIds,
    };
  }
  return const {};
}

/// Fallback mapping from high-level [MuscleGroup] to SVG IDs.
Set<String> mapMuscleGroupToSvgIds(MuscleGroup group) {
  return switch (group) {
    MuscleGroup.chest => _chestIds,
    MuscleGroup.back => _genericBackIds,
    MuscleGroup.shoulders => _allDeltsIds,
    MuscleGroup.legs => {
      ..._quadsIds,
      ..._hamstringsIds,
      ..._glutesIds,
      ..._calvesIds,
    },
    MuscleGroup.biceps => _bicepsIds,
    MuscleGroup.triceps => _tricepsIds,
    MuscleGroup.core => {..._absIds, ..._obliquesIds},
    MuscleGroup.calves => _calvesIds,
    MuscleGroup.arms => {..._bicepsIds, ..._tricepsIds, ..._forearmsIds},
    MuscleGroup.fullBody => {
      ..._chestIds,
      ..._latsIds,
      ..._quadsIds,
      ..._hamstringsIds,
      ..._absIds,
      ..._allDeltsIds,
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

String _svgTokenSuffix(String id) => id.toUpperCase().replaceAll('-', '_');

String _svgColorHex(Color color) {
  final hex = color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2);
  return '#${hex.toUpperCase()}';
}

/// Three single-hue `dataLime` intensity colors for heatmap levels (`<4`, `4–9`, `>=10` sets).
Color muscleHeatColorForLevel(
  MuscleHeatLevel level, {
  required bool isDark,
}) {
  return switch (level) {
    MuscleHeatLevel.low =>
      isDark ? const Color(0xFF4B610D) : const Color(0xFFE6FA9C),
    MuscleHeatLevel.medium =>
      isDark ? const Color(0xFF7FA808) : const Color(0xFFCEF542),
    MuscleHeatLevel.high => AppColors.dataLime,
    MuscleHeatLevel.none =>
      isDark ? const Color(0xFF333333) : AppColors.lightProgressTrack,
  };
}

Color muscleSecondaryColor({required bool isDark}) =>
    isDark ? const Color(0xFF7FA808) : const Color(0xFFCEF542);

Color muscleOutlineColor({required bool isDark}) =>
    isDark ? AppColors.darkTextSecondary : AppColors.ink;

Color muscleSilhouetteStrokeColor({required bool isDark}) =>
    isDark ? AppColors.darkTextSecondary : AppColors.ink;

/// Replaces `#SILHOUETTE_FILL`, `#SILHOUETTE_STROKE`, `#MUSCLE_STROKE`, every
/// `#M_<UPPER_SNAKE_ID>`, and every `#S_<UPPER_SNAKE_ID>` token in [svgTemplate]
/// according to primary/secondary highlight sets and [isDark] theme palette.
String applyMuscleMapColors({
  required String svgTemplate,
  required Set<String> primaryIds,
  required Set<String> secondaryIds,
  required bool isDark,
}) {
  final primaryHex = _svgColorHex(AppColors.dataLime);
  final secondaryHex = _svgColorHex(muscleSecondaryColor(isDark: isDark));
  final inactiveHex = _svgColorHex(
    muscleHeatColorForLevel(MuscleHeatLevel.none, isDark: isDark),
  );
  final silhouetteFill = _svgColorHex(
    isDark ? AppColors.darkSurface : AppColors.lightBackground,
  );
  final silhouetteStroke = _svgColorHex(
    muscleSilhouetteStrokeColor(isDark: isDark),
  );
  final muscleStroke = _svgColorHex(muscleOutlineColor(isDark: isDark));

  var svg = svgTemplate
      .replaceAll('#SILHOUETTE_FILL', silhouetteFill)
      .replaceAll('#SILHOUETTE_STROKE', silhouetteStroke)
      .replaceAll('#MUSCLE_STROKE', muscleStroke);

  for (final id in allMuscleSvgIds) {
    final tokenSuffix = _svgTokenSuffix(id);
    final fillToken = '#M_$tokenSuffix';
    final isPrimary = primaryIds.contains(id);
    final isSecondary = !isPrimary && secondaryIds.contains(id);
    final isDeep = deepMuscleSvgIds.contains(id);

    final String colorHex;
    if (isPrimary) {
      colorHex = primaryHex;
    } else if (isSecondary) {
      colorHex = secondaryHex;
    } else {
      colorHex = isDeep ? 'none' : inactiveHex;
    }
    svg = svg.replaceAll(fillToken, colorHex);

    if (isDeep) {
      final strokeToken = '#S_$tokenSuffix';
      svg = svg.replaceAll(
        strokeToken,
        (isPrimary || isSecondary) ? muscleStroke : 'none',
      );
    }
  }
  return svg;
}

/// Replaces SVG fill/stroke placeholders using a 3-tier `dataLime` heatmap
/// scale ([MuscleHeatLevel.low], [MuscleHeatLevel.medium],
/// [MuscleHeatLevel.high]) for light and dark themes.
String applyMuscleHeatmapColors({
  required String svgTemplate,
  required Map<String, MuscleHeatLevel> heatmapLevels,
  required bool isDark,
}) {
  final lowHex = _svgColorHex(
    muscleHeatColorForLevel(MuscleHeatLevel.low, isDark: isDark),
  );
  final mediumHex = _svgColorHex(
    muscleHeatColorForLevel(MuscleHeatLevel.medium, isDark: isDark),
  );
  final highHex = _svgColorHex(
    muscleHeatColorForLevel(MuscleHeatLevel.high, isDark: isDark),
  );
  final inactiveHex = _svgColorHex(
    muscleHeatColorForLevel(MuscleHeatLevel.none, isDark: isDark),
  );
  final silhouetteFill = _svgColorHex(
    isDark ? AppColors.darkSurface : AppColors.lightBackground,
  );
  final silhouetteStroke = _svgColorHex(
    muscleSilhouetteStrokeColor(isDark: isDark),
  );
  final muscleStroke = _svgColorHex(muscleOutlineColor(isDark: isDark));

  var svg = svgTemplate
      .replaceAll('#SILHOUETTE_FILL', silhouetteFill)
      .replaceAll('#SILHOUETTE_STROKE', silhouetteStroke)
      .replaceAll('#MUSCLE_STROKE', muscleStroke);

  for (final id in allMuscleSvgIds) {
    final tokenSuffix = _svgTokenSuffix(id);
    final fillToken = '#M_$tokenSuffix';
    final level = heatmapLevels[id] ?? MuscleHeatLevel.none;
    final isDeep = deepMuscleSvgIds.contains(id);

    final String colorHex = switch (level) {
      MuscleHeatLevel.low => lowHex,
      MuscleHeatLevel.medium => mediumHex,
      MuscleHeatLevel.high => highHex,
      MuscleHeatLevel.none => isDeep ? 'none' : inactiveHex,
    };
    svg = svg.replaceAll(fillToken, colorHex);

    if (isDeep) {
      final strokeToken = '#S_$tokenSuffix';
      svg = svg.replaceAll(
        strokeToken,
        level == MuscleHeatLevel.none ? 'none' : muscleStroke,
      );
    }
  }
  return svg;
}

const Set<AnatomySlug> _hiddenSubGroupSlugs = {
  AnatomySlug.hipFlexors,
  AnatomySlug.upperChest,
  AnatomySlug.lowerChest,
  AnatomySlug.innerQuad,
  AnatomySlug.outerQuad,
  AnatomySlug.upperAbs,
  AnatomySlug.lowerAbs,
  AnatomySlug.frontDeltoid,
  AnatomySlug.rearDeltoid,
  AnatomySlug.upperTrapezius,
  AnatomySlug.lowerTrapezius,
  AnatomySlug.serratus,
};

const Set<AnatomySlug> _overlayRegionSlugs = {AnatomySlug.rhomboids};

/// Maps user profile [Sex] onto the anatomical [MuscleBodyGender] silhouette.
MuscleBodyGender muscleBodyGenderForSex(Sex? sex) =>
    sex == Sex.female ? MuscleBodyGender.female : MuscleBodyGender.male;

/// Maps any TrazoFit SVG region ID (`front-*` / `back-*`) to the matching
/// [AnatomySlug] from `assets/muscles`.
AnatomySlug? anatomySlugForSvgId(String svgId) {
  if (svgId.contains('sternocleidomastoid') || svgId.contains('posterior-neck')) {
    return AnatomySlug.neck;
  }
  if (svgId.contains('trapezius')) return AnatomySlug.trapezius;
  if (svgId.contains('pectoralis')) return AnatomySlug.chest;
  if (svgId.contains('deltoid')) return AnatomySlug.deltoids;
  if (svgId.contains('biceps-brachii')) return AnatomySlug.biceps;
  if (svgId.contains('triceps')) return AnatomySlug.triceps;
  if (svgId.contains('brachioradialis') || svgId.contains('forearm')) {
    return AnatomySlug.forearm;
  }
  if (svgId.contains('latissimus')) return AnatomySlug.upperBack;
  if (svgId.contains('rhomboid')) return AnatomySlug.rhomboids;
  if (svgId.contains('rectus-abdominis')) return AnatomySlug.abs;
  if (svgId.contains('external-oblique')) return AnatomySlug.obliques;
  if (svgId.contains('lumbar') ||
      svgId.contains('quadratus') ||
      svgId.contains('multifidus')) {
    return AnatomySlug.lowerBack;
  }
  if (svgId.contains('rectus-femoris') ||
      svgId.contains('vastus-') ||
      svgId.contains('sartorius') ||
      svgId.contains('tensor-fasciae') ||
      svgId.contains('iliopsoas')) {
    return AnatomySlug.quadriceps;
  }
  if (svgId.contains('adductor') || svgId.contains('gracilis')) {
    return AnatomySlug.adductors;
  }
  if (svgId.contains('gluteus')) return AnatomySlug.gluteal;
  if (svgId.contains('biceps-femoris') ||
      svgId.contains('semitendinosus') ||
      svgId.contains('semimembranosus')) {
    return AnatomySlug.hamstring;
  }
  if (svgId.contains('tibialis') || svgId.contains('anterior-extensors')) {
    return AnatomySlug.tibialis;
  }
  if (svgId.contains('calf') ||
      svgId.contains('soleus') ||
      svgId.contains('gastrocnemius')) {
    return AnatomySlug.calves;
  }
  if (svgId.contains('ankle')) return AnatomySlug.ankles;
  return null;
}

/// Collapses region-level [MuscleHeatLevel]s into [AnatomySlug] buckets using the
/// strongest intensity recorded for each muscle group.
Map<AnatomySlug, MuscleHeatLevel> anatomyHeatmapLevelsFromSvgLevels(
  Map<String, MuscleHeatLevel> svgLevels,
) {
  final result = <AnatomySlug, MuscleHeatLevel>{};
  for (final entry in svgLevels.entries) {
    final slug = anatomySlugForSvgId(entry.key);
    if (slug == null) continue;
    final prev = result[slug] ?? MuscleHeatLevel.none;
    if (entry.value.index > prev.index) {
      result[slug] = entry.value;
    }
  }
  return result;
}

/// Converts a set of SVG region IDs into anatomical [AnatomySlug]s.
Set<AnatomySlug> anatomySlugsFromSvgIds(Set<String> svgIds) {
  final result = <AnatomySlug>{};
  for (final id in svgIds) {
    final slug = anatomySlugForSvgId(id);
    if (slug != null) {
      result.add(slug);
    }
  }
  return result;
}

/// Builds an SVG document for the selected [gender] and [side] using the
/// anatomical vector paths ported from `assets/muscles`, painting worked muscles
/// in TrazoFit green (`AppColors.dataLime`).
String buildAnatomyMuscleSvg({
  required MuscleBodyGender gender,
  required MuscleBodySide side,
  required bool isDark,
  Map<AnatomySlug, MuscleHeatLevel>? heatmapLevels,
  Set<AnatomySlug> primarySlugs = const {},
  Set<AnatomySlug> secondarySlugs = const {},
}) {
  final viewBox =
      anatomyViewBoxes[(gender, side)] ?? anatomyViewBoxes.values.first;
  final parts = anatomyPartsFor(gender, side);

  final primaryHex = _svgColorHex(AppColors.dataLime);
  final secondaryHex = _svgColorHex(muscleSecondaryColor(isDark: isDark));
  final inactiveHex = _svgColorHex(
    muscleHeatColorForLevel(MuscleHeatLevel.none, isDark: isDark),
  );
  final outlineHex = _svgColorHex(muscleOutlineColor(isDark: isDark));
  final headHex = _svgColorHex(
    isDark ? const Color(0xFF2A2A2A) : const Color(0xFFE5E5E4),
  );
  final hairHex = _svgColorHex(
    isDark ? const Color(0xFF141414) : const Color(0xFF292524),
  );

  final buffer = StringBuffer()
    ..write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="$viewBox">');

  for (final part in parts) {
    final slug = part.slug;
    if (_hiddenSubGroupSlugs.contains(slug)) continue;

    String? highlightHex;
    if (heatmapLevels != null) {
      final level = heatmapLevels[slug] ?? MuscleHeatLevel.none;
      if (level != MuscleHeatLevel.none) {
        highlightHex = _svgColorHex(
          muscleHeatColorForLevel(level, isDark: isDark),
        );
      } else if (slug == AnatomySlug.rotatorCuff) {
        final hostLevel =
            heatmapLevels[AnatomySlug.upperBack] ?? MuscleHeatLevel.none;
        if (hostLevel != MuscleHeatLevel.none) {
          highlightHex = _svgColorHex(
            muscleHeatColorForLevel(hostLevel, isDark: isDark),
          );
        }
      }
    } else {
      if (primarySlugs.contains(slug)) {
        highlightHex = primaryHex;
      } else if (secondarySlugs.contains(slug)) {
        highlightHex = secondaryHex;
      } else if (slug == AnatomySlug.rotatorCuff) {
        if (primarySlugs.contains(AnatomySlug.upperBack)) {
          highlightHex = primaryHex;
        } else if (secondarySlugs.contains(AnatomySlug.upperBack)) {
          highlightHex = secondaryHex;
        }
      }
    }

    if (_overlayRegionSlugs.contains(slug) && highlightHex == null) {
      continue;
    }

    final String fillHex;
    final String strokeAttr;
    if (slug == AnatomySlug.hair) {
      fillHex = hairHex;
      strokeAttr = 'stroke="none"';
    } else if (slug == AnatomySlug.head) {
      fillHex = headHex;
      strokeAttr =
          'stroke="$outlineHex" stroke-width="1.6" stroke-linejoin="round"';
    } else {
      fillHex = highlightHex ?? inactiveHex;
      strokeAttr =
          'stroke="$outlineHex" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"';
    }

    for (final pathData in part.paths) {
      buffer.write('<path d="$pathData" fill="$fillHex" $strokeAttr/>');
    }
  }

  buffer.write('</svg>');
  return buffer.toString();
}

/// Reusable anatomical front & back muscle map adapted from `assets/muscles`
/// (male & female silhouettes) highlighted in TrazoFit green.
class MuscleMapWidget extends StatefulWidget {
  const MuscleMapWidget({
    super.key,
    this.primaryMuscles = const [],
    this.secondaryMuscles = const [],
    this.fallbackMuscleGroup,
    this.heatmapLevels,
    this.height = 175,
    this.showLegend = true,
    this.showViewLabels = true,
    this.bodyGender,
    this.showGenderToggle,
  });

  final List<String> primaryMuscles;
  final List<String> secondaryMuscles;
  final MuscleGroup? fallbackMuscleGroup;
  final Map<String, MuscleHeatLevel>? heatmapLevels;
  final double height;
  final bool showLegend;
  final bool showViewLabels;
  final MuscleBodyGender? bodyGender;
  final bool? showGenderToggle;

  static const String frontAssetPath = 'assets/svg/regions-front.svg';
  static const String backAssetPath = 'assets/svg/regions-back.svg';

  static ({String front, String back})? _memoryTemplates;

  /// Preloads and caches raw legacy SVG templates in memory for tests or
  /// callers inspecting legacy region IDs.
  static Future<({String front, String back})> loadTemplates() {
    final cached = _memoryTemplates;
    if (cached != null) {
      return Future.value(cached);
    }
    return Future.wait([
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
  MuscleBodyGender? _manualGender;

  bool _canWatchController(BuildContext context) {
    final hasScope = context
            .getElementForInheritedWidgetOfExactType<
              UncontrolledProviderScope
            >() !=
        null;
    if (!hasScope) return false;
    try {
      ProviderScope.containerOf(context, listen: false)
          .read(trazofitControllerProvider);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  void didUpdateWidget(covariant MuscleMapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bodyGender != widget.bodyGender) {
      _manualGender = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.bodyGender == null && _canWatchController(context)) {
      return Consumer(
        builder: (context, ref, _) {
          final profileSex = ref.watch(
            trazofitControllerProvider.select((s) => s.profile?.sex),
          );
          return _buildContent(
            context,
            profileGender: muscleBodyGenderForSex(profileSex),
          );
        },
      );
    }
    return _buildContent(
      context,
      profileGender: widget.bodyGender ?? MuscleBodyGender.male,
    );
  }

  Widget _buildContent(
    BuildContext context, {
    required MuscleBodyGender profileGender,
  }) {
    final theme = Theme.of(context);
    final isDark = AppDecorations.isDark(context);
    final tr = context.tr;
    final effectiveGender =
        widget.bodyGender ?? _manualGender ?? profileGender;
    final showToggle =
        widget.showGenderToggle ??
        (widget.showLegend && widget.showViewLabels);

    final heatmap = widget.heatmapLevels;
    final isHeatmap = heatmap != null;

    final String frontSvg;
    final String backSvg;
    if (isHeatmap) {
      final slugLevels = anatomyHeatmapLevelsFromSvgLevels(heatmap);
      frontSvg = buildAnatomyMuscleSvg(
        gender: effectiveGender,
        side: MuscleBodySide.front,
        isDark: isDark,
        heatmapLevels: slugLevels,
      );
      backSvg = buildAnatomyMuscleSvg(
        gender: effectiveGender,
        side: MuscleBodySide.back,
        isDark: isDark,
        heatmapLevels: slugLevels,
      );
    } else {
      final primaryIds = mapMuscleNamesToSvgIds(
        widget.primaryMuscles,
        fallbackGroup: widget.fallbackMuscleGroup,
      );
      final rawSecondaryIds = mapMuscleNamesToSvgIds(widget.secondaryMuscles);
      final secondaryIds = rawSecondaryIds.difference(primaryIds);
      final primarySlugs = anatomySlugsFromSvgIds(primaryIds);
      final secondarySlugs =
          anatomySlugsFromSvgIds(secondaryIds).difference(primarySlugs);
      frontSvg = buildAnatomyMuscleSvg(
        gender: effectiveGender,
        side: MuscleBodySide.front,
        isDark: isDark,
        primarySlugs: primarySlugs,
        secondarySlugs: secondarySlugs,
      );
      backSvg = buildAnatomyMuscleSvg(
        gender: effectiveGender,
        side: MuscleBodySide.back,
        isDark: isDark,
        primarySlugs: primarySlugs,
        secondarySlugs: secondarySlugs,
      );
    }

    final secondaryColor = muscleSecondaryColor(isDark: isDark);
    final heatLowColor = muscleHeatColorForLevel(
      MuscleHeatLevel.low,
      isDark: isDark,
    );
    final heatMediumColor = muscleHeatColorForLevel(
      MuscleHeatLevel.medium,
      isDark: isDark,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          children: [
            Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: widget.height,
                    child: Semantics(
                      image: true,
                      label: tr.muscleViewFront,
                      child: SvgPicture.string(
                        frontSvg,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),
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
                    child: Semantics(
                      image: true,
                      label: tr.muscleViewBack,
                      child: SvgPicture.string(
                        backSvg,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),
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
            if (showToggle && widget.bodyGender == null)
              Positioned(
                top: 0,
                right: 0,
                child: _GenderSilhouetteToggle(
                  selectedGender: effectiveGender,
                  maleLabel: tr.muscleViewMale,
                  femaleLabel: tr.muscleViewFemale,
                  onSelect: (g) => setState(() => _manualGender = g),
                ),
              ),
          ],
        ),
        if (widget.showLegend) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: isHeatmap
                ? [
                    _LegendDot(
                      color: heatLowColor,
                      label: tr.muscleHeatLow,
                      detailLabel: '<4',
                      intensityBars: 1,
                      isDark: isDark,
                    ),
                    _LegendDot(
                      color: heatMediumColor,
                      label: tr.muscleHeatMedium,
                      detailLabel: '4–9',
                      intensityBars: 2,
                      isDark: isDark,
                    ),
                    _LegendDot(
                      color: AppColors.dataLime,
                      label: tr.muscleHeatHigh,
                      detailLabel: '≥10',
                      intensityBars: 3,
                      isDark: isDark,
                    ),
                  ]
                : [
                    _LegendDot(
                      color: AppColors.dataLime,
                      label: tr.muscleLegendPrimary,
                      detailLabel: '100%',
                      isPrimaryRole: true,
                      isDark: isDark,
                    ),
                    _LegendDot(
                      color: secondaryColor,
                      label: tr.muscleLegendSecondary,
                      detailLabel: '50%',
                      isPrimaryRole: false,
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
    required this.detailLabel,
    required this.isDark,
    this.intensityBars,
    this.isPrimaryRole,
  });

  final Color color;
  final String label;
  final String detailLabel;
  final bool isDark;
  final int? intensityBars;
  final bool? isPrimaryRole;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final outlineColor = muscleOutlineColor(isDark: isDark);
    return Semantics(
      label: '$label ($detailLabel)',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (intensityBars != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var bar = 1; bar <= 3; bar++)
                  Container(
                    width: 4,
                    height: 5.0 + (bar * 2.5),
                    margin: const EdgeInsets.only(right: 1.5),
                    decoration: BoxDecoration(
                      color: bar <= intensityBars!
                          ? color
                          : theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(1.5),
                      border: Border.all(
                        color: bar <= intensityBars!
                            ? outlineColor
                            : theme.colorScheme.outlineVariant,
                        width: 0.8,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 4),
          ] else ...[
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: isPrimaryRole == false
                    ? color.withValues(alpha: 0.7)
                    : color,
                shape: isPrimaryRole == true
                    ? BoxShape.rectangle
                    : BoxShape.circle,
                borderRadius: isPrimaryRole == true
                    ? BorderRadius.circular(3)
                    : null,
                border: Border.all(
                  color: outlineColor,
                  width: isPrimaryRole == true ? 1.5 : 1.2,
                ),
              ),
              child: isPrimaryRole == false
                  ? Center(
                      child: Container(
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          color: outlineColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(width: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.7,
              ),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              detailLabel,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GenderSilhouetteToggle extends StatelessWidget {
  const _GenderSilhouetteToggle({
    required this.selectedGender,
    required this.maleLabel,
    required this.femaleLabel,
    required this.onSelect,
  });

  final MuscleBodyGender selectedGender;
  final String maleLabel;
  final String femaleLabel;
  final ValueChanged<MuscleBodyGender> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppDecorations.tokens(context);
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final g in MuscleBodyGender.values)
            Tooltip(
              message: g == MuscleBodyGender.male ? maleLabel : femaleLabel,
              child: GestureDetector(
                key: ValueKey('muscle_map_gender_${g.name}'),
                onTap: () => onSelect(g),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: selectedGender == g
                        ? theme.colorScheme.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    g == MuscleBodyGender.male ? '♂' : '♀',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: selectedGender == g
                          ? theme.colorScheme.onPrimary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
