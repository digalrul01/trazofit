import 'dart:math' as math;
import 'dart:ui';

import '../../../core/models/app_models.dart';

/// Exercises enabled for the interactive 3D Pepe prototype viewer.
enum Exercise3dType { flatBenchPress, inclineBenchPress, barbellSquat }

/// Camera angle presets available in the 3D viewer.
enum Exercise3dCameraPreset { overview, gripFocus, sideProfile }

/// Minimal immutable 3D vector used for articulated skeleton & equipment poses.
class Vec3 {
  const Vec3(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  Vec3 operator +(Vec3 other) => Vec3(x + other.x, y + other.y, z + other.z);
  Vec3 operator -(Vec3 other) => Vec3(x - other.x, y - other.y, z - other.z);
  Vec3 operator *(double scalar) => Vec3(x * scalar, y * scalar, z * scalar);

  double get length => math.sqrt(x * x + y * y + z * z);

  Vec3 normalized() {
    final len = length;
    if (len < 1e-6) return const Vec3(0, 0, 1);
    return Vec3(x / len, y / len, z / len);
  }

  static Vec3 lerp(Vec3 a, Vec3 b, double t) =>
      Vec3(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t);
}

/// Orbit camera configuration for the 360º 3D viewer.
class Exercise3dCameraState {
  const Exercise3dCameraState({
    required this.yaw,
    required this.pitch,
    required this.zoom,
    required this.target,
    this.preset = Exercise3dCameraPreset.overview,
  });

  final double yaw;
  final double pitch;
  final double zoom;
  final Vec3 target;
  final Exercise3dCameraPreset? preset;

  int get yawDegrees {
    final deg = ((yaw * 180 / math.pi) % 360 + 360) % 360;
    return deg.round() % 360;
  }

  Exercise3dCameraState copyWith({
    double? yaw,
    double? pitch,
    double? zoom,
    Vec3? target,
    Exercise3dCameraPreset? preset,
    bool clearPreset = false,
  }) {
    return Exercise3dCameraState(
      yaw: yaw ?? this.yaw,
      pitch: pitch ?? this.pitch,
      zoom: zoom ?? this.zoom,
      target: target ?? this.target,
      preset: clearPreset ? null : (preset ?? this.preset),
    );
  }

  static Exercise3dCameraState forPreset(
    Exercise3dType type,
    Exercise3dCameraPreset preset,
  ) {
    return switch ((type, preset)) {
      (Exercise3dType.flatBenchPress, Exercise3dCameraPreset.overview) =>
        const Exercise3dCameraState(
          yaw: 0.68,
          pitch: 0.34,
          zoom: 1.05,
          target: Vec3(0, 0.62, 0),
          preset: Exercise3dCameraPreset.overview,
        ),
      (Exercise3dType.flatBenchPress, Exercise3dCameraPreset.gripFocus) =>
        const Exercise3dCameraState(
          yaw: 0.34,
          pitch: 0.58,
          zoom: 1.95,
          target: Vec3(0.0, 0.88, -0.18),
          preset: Exercise3dCameraPreset.gripFocus,
        ),
      (Exercise3dType.flatBenchPress, Exercise3dCameraPreset.sideProfile) =>
        const Exercise3dCameraState(
          yaw: 1.57,
          pitch: 0.14,
          zoom: 1.15,
          target: Vec3(0, 0.62, 0),
          preset: Exercise3dCameraPreset.sideProfile,
        ),
      (Exercise3dType.inclineBenchPress, Exercise3dCameraPreset.overview) =>
        const Exercise3dCameraState(
          yaw: 0.68,
          pitch: 0.30,
          zoom: 1.05,
          target: Vec3(0, 0.72, 0),
          preset: Exercise3dCameraPreset.overview,
        ),
      (Exercise3dType.inclineBenchPress, Exercise3dCameraPreset.gripFocus) =>
        const Exercise3dCameraState(
          yaw: 0.34,
          pitch: 0.56,
          zoom: 1.95,
          target: Vec3(0.0, 1.10, 0.14),
          preset: Exercise3dCameraPreset.gripFocus,
        ),
      (Exercise3dType.inclineBenchPress, Exercise3dCameraPreset.sideProfile) =>
        const Exercise3dCameraState(
          yaw: 1.57,
          pitch: 0.14,
          zoom: 1.15,
          target: Vec3(0, 0.72, 0),
          preset: Exercise3dCameraPreset.sideProfile,
        ),
      (Exercise3dType.barbellSquat, Exercise3dCameraPreset.overview) =>
        const Exercise3dCameraState(
          yaw: 0.64,
          pitch: 0.24,
          zoom: 1.0,
          target: Vec3(0, 0.90, 0),
          preset: Exercise3dCameraPreset.overview,
        ),
      (Exercise3dType.barbellSquat, Exercise3dCameraPreset.gripFocus) =>
        const Exercise3dCameraState(
          yaw: 2.72,
          pitch: 0.28,
          zoom: 1.95,
          target: Vec3(0.0, 1.28, -0.08),
          preset: Exercise3dCameraPreset.gripFocus,
        ),
      (Exercise3dType.barbellSquat, Exercise3dCameraPreset.sideProfile) =>
        const Exercise3dCameraState(
          yaw: 1.57,
          pitch: 0.10,
          zoom: 1.12,
          target: Vec3(0, 0.85, 0),
          preset: Exercise3dCameraPreset.sideProfile,
        ),
    };
  }
}

/// Resolves whether [exercise] has a 3D prototype model available.
///
/// Scoped to Barbell Bench Press, Incline Barbell Bench Press, and Barbell Squat.
Exercise3dType? resolveExercise3dPrototype(Exercise exercise) {
  final id = exercise.id.trim().toLowerCase();
  if (id == 'bench_press' || id == 'barbell_bench_press') {
    return Exercise3dType.flatBenchPress;
  }
  if (id == 'incline_barbell_press') {
    return Exercise3dType.inclineBenchPress;
  }
  if (id == 'squat' || id == 'barbell_squat') {
    return Exercise3dType.barbellSquat;
  }

  final hay = [
    exercise.name,
    ...exercise.nameTranslations.values,
    ...exercise.searchAliases,
  ].join(' ').toLowerCase();

  final isInclineBench =
      (hay.contains('press inclinado con barra') ||
          hay.contains('press de banca inclinado') ||
          hay.contains('incline bench press') ||
          hay.contains('incline barbell press')) &&
      !hay.contains('mancuerna') &&
      !hay.contains('dumbbell');
  if (isInclineBench) {
    return Exercise3dType.inclineBenchPress;
  }

  final isFlatBenchExcluded =
      hay.contains('mancuerna') ||
      hay.contains('dumbbell') ||
      hay.contains('inclinad') ||
      hay.contains('incline') ||
      hay.contains('declin') ||
      hay.contains('agarre cerrado') ||
      hay.contains('close grip') ||
      hay.contains('close-grip') ||
      hay.contains('smith') ||
      hay.contains('maquina') ||
      hay.contains('máquina');
  final isFlatBench =
      !isFlatBenchExcluded &&
      (hay.contains('press de banca con barra') ||
          hay.contains('press de banca') ||
          hay.contains('barbell bench press') ||
          hay.contains('flat bench press'));
  if (isFlatBench) {
    return Exercise3dType.flatBenchPress;
  }

  final isSquatVariantExcluded =
      hay.contains('frontal') ||
      hay.contains('front squat') ||
      hay.contains('hack') ||
      hay.contains('bulgarian') ||
      hay.contains('split') ||
      hay.contains('jump') ||
      hay.contains('goblet') ||
      hay.contains('box squat');
  final isBarbellSquat =
      !isSquatVariantExcluded &&
      (hay.contains('sentadilla con barra') ||
          hay.contains('sentadilla trasera') ||
          hay.contains('barbell full squat') ||
          hay.contains('barbell squat') ||
          hay.contains('back squat'));
  if (isBarbellSquat) {
    return Exercise3dType.barbellSquat;
  }

  return null;
}

/// Depth-sortable 3D cylinder / capsule primitive.
class SceneCylinder3d {
  const SceneCylinder3d({
    required this.a,
    required this.b,
    required this.radius,
    required this.color,
    this.outline = ExercisePosePalette.outline,
    this.roundCaps = true,
  });

  final Vec3 a;
  final Vec3 b;
  final double radius;
  final Color color;
  final Color outline;
  final bool roundCaps;
}

/// Depth-sortable 3D sphere primitive.
class SceneSphere3d {
  const SceneSphere3d({
    required this.center,
    required this.radius,
    required this.color,
    this.outline = ExercisePosePalette.outline,
    this.isPepeHead = false,
  });

  final Vec3 center;
  final double radius;
  final Color color;
  final Color outline;
  final bool isPepeHead;
}

/// Depth-sortable 3D flat polygon quad (bench pads, floor mat, plates accent).
class SceneQuad3d {
  const SceneQuad3d({
    required this.corners,
    required this.color,
    this.outline = ExercisePosePalette.outline,
  });

  final List<Vec3> corners;
  final Color color;
  final Color outline;
}

/// Complete articulated 3D scene for an animation phase `phase` in `[0, 1]`.
class Pepe3dSceneSnapshot {
  const Pepe3dSceneSnapshot({
    required this.type,
    required this.phase,
    required this.repFactor,
    required this.cylinders,
    required this.spheres,
    required this.quads,
    required this.gripMidpoint,
  });

  final Exercise3dType type;
  final double phase;

  /// `0.0` at lockout / top position, `1.0` at lowest eccentric position.
  final double repFactor;
  final List<SceneCylinder3d> cylinders;
  final List<SceneSphere3d> spheres;
  final List<SceneQuad3d> quads;
  final Vec3 gripMidpoint;
}

abstract final class ExercisePosePalette {
  static const outline = Color(0xFF0A0A0A);
  static const highlight = Color(0xFF57534E);
  static const skin = Color(0xFFD6D3D1);
  static const shirt = Color(0xFF262626);
  static const shorts = Color(0xFF57534E);
  static const sneaker = Color(0xFF0A0A0A);
  static const benchPad = Color(0xFF171717);
  static const steel = Color(0xFFA8A29E);
  static const plate = Color(0xFF262626);
  static const floor = Color(0xFFF5F5F4);
  static const floorOutline = Color(0xFFE7E5E4);
}

/// Builds a smooth 3D pose snapshot for [type] at cyclic animation [phase].
Pepe3dSceneSnapshot buildPepe3dSceneSnapshot({
  required Exercise3dType type,
  required double phase,
}) {
  final clampedPhase = phase.clamp(0.0, 1.0);
  // Smooth continuous repetition curve: top -> bottom -> top.
  final repFactor = 0.5 - 0.5 * math.cos(clampedPhase * 2 * math.pi);
  return switch (type) {
    Exercise3dType.flatBenchPress => _buildBenchPressSnapshot(
      clampedPhase,
      repFactor,
      type: Exercise3dType.flatBenchPress,
      inclineDegrees: 0,
    ),
    Exercise3dType.inclineBenchPress => _buildBenchPressSnapshot(
      clampedPhase,
      repFactor,
      type: Exercise3dType.inclineBenchPress,
      inclineDegrees: 36,
    ),
    Exercise3dType.barbellSquat => _buildBarbellSquatSnapshot(
      clampedPhase,
      repFactor,
    ),
  };
}

Pepe3dSceneSnapshot _buildBenchPressSnapshot(
  double phase,
  double rep, {
  required Exercise3dType type,
  required double inclineDegrees,
}) {
  const highlight = ExercisePosePalette.highlight;
  const pepeSkin = ExercisePosePalette.skin;
  const teeColor = ExercisePosePalette.shirt;
  const shortsColor = ExercisePosePalette.shorts;
  const sneakerColor = ExercisePosePalette.sneaker;
  const benchPadColor = ExercisePosePalette.benchPad;
  const steelColor = ExercisePosePalette.steel;
  const plateColor = ExercisePosePalette.plate;

  final cylinders = <SceneCylinder3d>[];
  final spheres = <SceneSphere3d>[];
  final quads = <SceneQuad3d>[];

  // Floor mat subtle rectangle.
  quads.add(
    const SceneQuad3d(
      corners: [
        Vec3(-0.75, 0.0, -0.75),
        Vec3(0.75, 0.0, -0.75),
        Vec3(0.75, 0.0, 0.75),
        Vec3(-0.75, 0.0, 0.75),
      ],
      color: ExercisePosePalette.floor,
      outline: ExercisePosePalette.floorOutline,
    ),
  );

  // Bench geometry (0° flat bench or 36° incline bench).
  final inclineAngle = inclineDegrees * math.pi / 180;
  final cosI = math.cos(inclineAngle);
  final sinI = math.sin(inclineAngle);

  // Seat cushion horizontal at y = 0.44, z from 0.14 to 0.48
  _addBox(
    quads,
    center: const Vec3(0, 0.44, 0.28),
    halfW: 0.14,
    halfH: 0.035,
    halfD: 0.16,
    color: benchPadColor,
  );
  // Inclined backrest from pivot (0, 0.44, 0.10) upward-back along (-Z, +Y).
  const backLen = 0.66;
  const pivot = Vec3(0, 0.45, 0.11);
  final backDir = Vec3(0, sinI, -cosI);
  final backTop = pivot + backDir * backLen;
  cylinders.add(
    SceneCylinder3d(
      a: pivot + backDir * 0.04,
      b: backTop,
      radius: 0.135,
      color: benchPadColor,
      roundCaps: false,
    ),
  );
  // Bench steel legs & incline support strut.
  cylinders.addAll([
    const SceneCylinder3d(
      a: Vec3(0, 0.03, 0.36),
      b: Vec3(0, 0.42, 0.30),
      radius: 0.025,
      color: steelColor,
    ),
    const SceneCylinder3d(
      a: Vec3(-0.18, 0.02, 0.36),
      b: Vec3(0.18, 0.02, 0.36),
      radius: 0.022,
      color: steelColor,
    ),
    SceneCylinder3d(
      a: const Vec3(0, 0.03, -0.40),
      b: Vec3(0, backTop.y - 0.06, backTop.z + 0.02),
      radius: 0.024,
      color: steelColor,
    ),
    const SceneCylinder3d(
      a: Vec3(-0.20, 0.02, -0.40),
      b: Vec3(0.20, 0.02, -0.40),
      radius: 0.022,
      color: steelColor,
    ),
    // Rack uprights behind bench
    const SceneCylinder3d(
      a: Vec3(-0.46, 0.02, -0.34),
      b: Vec3(-0.46, 1.30, -0.34),
      radius: 0.024,
      color: steelColor,
    ),
    const SceneCylinder3d(
      a: Vec3(0.46, 0.02, -0.34),
      b: Vec3(0.46, 1.30, -0.34),
      radius: 0.024,
      color: steelColor,
    ),
  ]);

  // Pepe lying on the 36-degree inclined backrest.
  final pelvis = const Vec3(0, 0.52, 0.18);
  final chest = pivot + backDir * 0.41 + const Vec3(0, 0.11, 0.06);
  final head = pivot + backDir * 0.62 + const Vec3(0, 0.12, 0.07);

  // Legs planted wide on the floor for leg drive.
  const hipL = Vec3(-0.11, 0.50, 0.24);
  const hipR = Vec3(0.11, 0.50, 0.24);
  const kneeL = Vec3(-0.19, 0.44, 0.52);
  const kneeR = Vec3(0.19, 0.44, 0.52);
  const ankleL = Vec3(-0.21, 0.06, 0.58);
  const ankleR = Vec3(0.21, 0.06, 0.58);

  cylinders.addAll([
    SceneCylinder3d(a: pelvis, b: chest, radius: 0.145, color: teeColor),
    const SceneCylinder3d(a: hipL, b: kneeL, radius: 0.072, color: shortsColor),
    const SceneCylinder3d(a: hipR, b: kneeR, radius: 0.072, color: shortsColor),
    const SceneCylinder3d(a: kneeL, b: ankleL, radius: 0.056, color: pepeSkin),
    const SceneCylinder3d(a: kneeR, b: ankleR, radius: 0.056, color: pepeSkin),
    const SceneCylinder3d(
      a: ankleL,
      b: Vec3(-0.22, 0.04, 0.68),
      radius: 0.05,
      color: sneakerColor,
    ),
    const SceneCylinder3d(
      a: ankleR,
      b: Vec3(0.22, 0.04, 0.68),
      radius: 0.05,
      color: sneakerColor,
    ),
  ]);

  // Shoulders & Barbell movement (from lockout vertically above upper chest down to chest touch).
  final shoulderL = chest + const Vec3(-0.20, 0.02, 0.01);
  final shoulderR = chest + const Vec3(0.20, 0.02, 0.01);

  final barTop = chest + const Vec3(0, 0.46, 0.08);
  final barBottom = chest + const Vec3(0, 0.15, 0.07);
  final barCenter = Vec3.lerp(barTop, barBottom, rep);

  // Pronated medium-wide grip (~1.4x shoulder width) highlighted in gray.
  final handL = barCenter + const Vec3(-0.31, 0, 0);
  final handR = barCenter + const Vec3(0.31, 0, 0);

  // Elbows tuck ~45 degrees relative to torso (natural healthy bench mechanics).
  final elbowTopL =
      Vec3.lerp(shoulderL, handL, 0.52) + const Vec3(-0.07, -0.04, 0.04);
  final elbowBottomL = chest + const Vec3(-0.34, -0.05, 0.16);
  final elbowL = Vec3.lerp(elbowTopL, elbowBottomL, rep);

  final elbowTopR =
      Vec3.lerp(shoulderR, handR, 0.52) + const Vec3(0.07, -0.04, 0.04);
  final elbowBottomR = chest + const Vec3(0.34, -0.05, 0.16);
  final elbowR = Vec3.lerp(elbowTopR, elbowBottomR, rep);

  cylinders.addAll([
    SceneCylinder3d(a: shoulderL, b: elbowL, radius: 0.058, color: pepeSkin),
    SceneCylinder3d(a: elbowL, b: handL, radius: 0.050, color: pepeSkin),
    SceneCylinder3d(a: shoulderR, b: elbowR, radius: 0.058, color: pepeSkin),
    SceneCylinder3d(a: elbowR, b: handR, radius: 0.050, color: pepeSkin),
    // Barbell bar shaft
    SceneCylinder3d(
      a: barCenter + const Vec3(-0.76, 0, 0),
      b: barCenter + const Vec3(0.76, 0, 0),
      radius: 0.020,
      color: ExercisePosePalette.steel,
      roundCaps: false,
    ),
    // Lime grip rings showing exact hand grip width
    SceneCylinder3d(
      a: handL + const Vec3(-0.045, 0, 0),
      b: handL + const Vec3(0.045, 0, 0),
      radius: 0.028,
      color: highlight,
      roundCaps: false,
    ),
    SceneCylinder3d(
      a: handR + const Vec3(-0.045, 0, 0),
      b: handR + const Vec3(0.045, 0, 0),
      radius: 0.028,
      color: highlight,
      roundCaps: false,
    ),
    // Olympic weight plates + highlighted collars
    SceneCylinder3d(
      a: barCenter + const Vec3(-0.63, 0, 0),
      b: barCenter + const Vec3(-0.57, 0, 0),
      radius: 0.165,
      color: plateColor,
      roundCaps: false,
    ),
    SceneCylinder3d(
      a: barCenter + const Vec3(-0.68, 0, 0),
      b: barCenter + const Vec3(-0.65, 0, 0),
      radius: 0.135,
      color: plateColor,
      roundCaps: false,
    ),
    SceneCylinder3d(
      a: barCenter + const Vec3(-0.565, 0, 0),
      b: barCenter + const Vec3(-0.545, 0, 0),
      radius: 0.042,
      color: highlight,
      roundCaps: false,
    ),
    SceneCylinder3d(
      a: barCenter + const Vec3(0.57, 0, 0),
      b: barCenter + const Vec3(0.63, 0, 0),
      radius: 0.165,
      color: plateColor,
      roundCaps: false,
    ),
    SceneCylinder3d(
      a: barCenter + const Vec3(0.65, 0, 0),
      b: barCenter + const Vec3(0.68, 0, 0),
      radius: 0.135,
      color: plateColor,
      roundCaps: false,
    ),
    SceneCylinder3d(
      a: barCenter + const Vec3(0.545, 0, 0),
      b: barCenter + const Vec3(0.565, 0, 0),
      radius: 0.042,
      color: highlight,
      roundCaps: false,
    ),
  ]);

  spheres.addAll([
    SceneSphere3d(
      center: head,
      radius: 0.125,
      color: pepeSkin,
      isPepeHead: true,
    ),
    SceneSphere3d(center: handL, radius: 0.045, color: pepeSkin),
    SceneSphere3d(center: handR, radius: 0.045, color: pepeSkin),
    SceneSphere3d(center: shoulderL, radius: 0.068, color: teeColor),
    SceneSphere3d(center: shoulderR, radius: 0.068, color: teeColor),
  ]);

  return Pepe3dSceneSnapshot(
    type: type,
    phase: phase,
    repFactor: rep,
    cylinders: cylinders,
    spheres: spheres,
    quads: quads,
    gripMidpoint: barCenter,
  );
}

Pepe3dSceneSnapshot _buildBarbellSquatSnapshot(double phase, double rep) {
  const highlight = ExercisePosePalette.highlight;
  const pepeSkin = ExercisePosePalette.skin;
  const teeColor = ExercisePosePalette.shirt;
  const shortsColor = ExercisePosePalette.shorts;
  const sneakerColor = ExercisePosePalette.sneaker;
  const plateColor = ExercisePosePalette.plate;

  final cylinders = <SceneCylinder3d>[];
  final spheres = <SceneSphere3d>[];
  final quads = <SceneQuad3d>[];

  quads.add(
    const SceneQuad3d(
      corners: [
        Vec3(-0.75, 0.0, -0.75),
        Vec3(0.75, 0.0, -0.75),
        Vec3(0.75, 0.0, 0.75),
        Vec3(-0.75, 0.0, 0.75),
      ],
      color: ExercisePosePalette.floor,
      outline: ExercisePosePalette.floorOutline,
    ),
  );

  // Feet planted hip-width slightly flared.
  const ankleL = Vec3(-0.18, 0.07, 0.02);
  const ankleR = Vec3(0.18, 0.07, 0.02);
  const toeL = Vec3(-0.22, 0.03, 0.16);
  const toeR = Vec3(0.22, 0.03, 0.16);

  // Knees track forward slightly over toes during descent.
  final kneeL = Vec3.lerp(
    const Vec3(-0.17, 0.48, 0.03),
    const Vec3(-0.24, 0.44, 0.22),
    rep,
  );
  final kneeR = Vec3.lerp(
    const Vec3(0.17, 0.48, 0.03),
    const Vec3(0.24, 0.44, 0.22),
    rep,
  );

  // Pelvis hinges backward and down below knee height at parallel/deep squat.
  final pelvis = Vec3.lerp(
    const Vec3(0, 0.86, -0.01),
    const Vec3(0, 0.46, -0.22),
    rep,
  );
  final hipL = pelvis + const Vec3(-0.12, 0, 0);
  final hipR = pelvis + const Vec3(0.12, 0, 0);

  // Natural athletic torso brace (~28 deg forward lean at bottom) keeping bar over midfoot!
  final chest = Vec3.lerp(
    const Vec3(0, 1.28, 0.0),
    const Vec3(0, 0.82, 0.01),
    rep,
  );
  final head =
      chest +
      Vec3.lerp(const Vec3(0, 0.23, 0.02), const Vec3(0, 0.21, 0.09), rep);

  // Barbell rests on upper traps/rear delts, keeping vertical bar path over midfoot (z ~ -0.02).
  final barCenter = chest + const Vec3(0, 0.05, -0.06);
  final shoulderL = chest + const Vec3(-0.19, 0.02, 0.02);
  final shoulderR = chest + const Vec3(0.19, 0.02, 0.02);
  final handL = barCenter + const Vec3(-0.34, 0, 0);
  final handR = barCenter + const Vec3(0.34, 0, 0);
  final elbowL = shoulderL + const Vec3(-0.14, -0.18, -0.14);
  final elbowR = shoulderR + const Vec3(0.14, -0.18, -0.14);

  cylinders.addAll([
    SceneCylinder3d(a: pelvis, b: chest, radius: 0.145, color: teeColor),
    SceneCylinder3d(a: hipL, b: kneeL, radius: 0.078, color: shortsColor),
    SceneCylinder3d(a: hipR, b: kneeR, radius: 0.078, color: shortsColor),
    SceneCylinder3d(a: kneeL, b: ankleL, radius: 0.058, color: pepeSkin),
    SceneCylinder3d(a: kneeR, b: ankleR, radius: 0.058, color: pepeSkin),
    const SceneCylinder3d(
      a: ankleL,
      b: toeL,
      radius: 0.048,
      color: sneakerColor,
    ),
    const SceneCylinder3d(
      a: ankleR,
      b: toeR,
      radius: 0.048,
      color: sneakerColor,
    ),
    SceneCylinder3d(a: shoulderL, b: elbowL, radius: 0.056, color: pepeSkin),
    SceneCylinder3d(a: elbowL, b: handL, radius: 0.048, color: pepeSkin),
    SceneCylinder3d(a: shoulderR, b: elbowR, radius: 0.056, color: pepeSkin),
    SceneCylinder3d(a: elbowR, b: handR, radius: 0.048, color: pepeSkin),
    // Barbell shaft
    SceneCylinder3d(
      a: barCenter + const Vec3(-0.82, 0, 0),
      b: barCenter + const Vec3(0.82, 0, 0),
      radius: 0.020,
      color: ExercisePosePalette.steel,
      roundCaps: false,
    ),
    // Grip rings beside shoulders
    SceneCylinder3d(
      a: handL + const Vec3(-0.045, 0, 0),
      b: handL + const Vec3(0.045, 0, 0),
      radius: 0.028,
      color: highlight,
      roundCaps: false,
    ),
    SceneCylinder3d(
      a: handR + const Vec3(-0.045, 0, 0),
      b: handR + const Vec3(0.045, 0, 0),
      radius: 0.028,
      color: highlight,
      roundCaps: false,
    ),
    // Olympic weight plates + lime collars
    SceneCylinder3d(
      a: barCenter + const Vec3(-0.68, 0, 0),
      b: barCenter + const Vec3(-0.61, 0, 0),
      radius: 0.175,
      color: plateColor,
      roundCaps: false,
    ),
    SceneCylinder3d(
      a: barCenter + const Vec3(-0.73, 0, 0),
      b: barCenter + const Vec3(-0.70, 0, 0),
      radius: 0.14,
      color: plateColor,
      roundCaps: false,
    ),
    SceneCylinder3d(
      a: barCenter + const Vec3(-0.60, 0, 0),
      b: barCenter + const Vec3(-0.58, 0, 0),
      radius: 0.042,
      color: highlight,
      roundCaps: false,
    ),
    SceneCylinder3d(
      a: barCenter + const Vec3(0.61, 0, 0),
      b: barCenter + const Vec3(0.68, 0, 0),
      radius: 0.175,
      color: plateColor,
      roundCaps: false,
    ),
    SceneCylinder3d(
      a: barCenter + const Vec3(0.70, 0, 0),
      b: barCenter + const Vec3(0.73, 0, 0),
      radius: 0.14,
      color: plateColor,
      roundCaps: false,
    ),
    SceneCylinder3d(
      a: barCenter + const Vec3(0.58, 0, 0),
      b: barCenter + const Vec3(0.60, 0, 0),
      radius: 0.042,
      color: highlight,
      roundCaps: false,
    ),
  ]);

  spheres.addAll([
    SceneSphere3d(
      center: head,
      radius: 0.125,
      color: pepeSkin,
      isPepeHead: true,
    ),
    SceneSphere3d(center: handL, radius: 0.045, color: pepeSkin),
    SceneSphere3d(center: handR, radius: 0.045, color: pepeSkin),
    SceneSphere3d(center: shoulderL, radius: 0.068, color: teeColor),
    SceneSphere3d(center: shoulderR, radius: 0.068, color: teeColor),
  ]);

  return Pepe3dSceneSnapshot(
    type: Exercise3dType.barbellSquat,
    phase: phase,
    repFactor: rep,
    cylinders: cylinders,
    spheres: spheres,
    quads: quads,
    gripMidpoint: barCenter,
  );
}

void _addBox(
  List<SceneQuad3d> quads, {
  required Vec3 center,
  required double halfW,
  required double halfH,
  required double halfD,
  required Color color,
}) {
  final topY = center.y + halfH;
  final botY = center.y - halfH;
  final x0 = center.x - halfW;
  final x1 = center.x + halfW;
  final z0 = center.z - halfD;
  final z1 = center.z + halfD;
  // Top face & front/side faces for solid pad appearance
  quads.addAll([
    SceneQuad3d(
      corners: [
        Vec3(x0, topY, z0),
        Vec3(x1, topY, z0),
        Vec3(x1, topY, z1),
        Vec3(x0, topY, z1),
      ],
      color: color,
    ),
    SceneQuad3d(
      corners: [
        Vec3(x0, botY, z1),
        Vec3(x1, botY, z1),
        Vec3(x1, topY, z1),
        Vec3(x0, topY, z1),
      ],
      color: color,
    ),
    SceneQuad3d(
      corners: [
        Vec3(x1, botY, z0),
        Vec3(x1, botY, z1),
        Vec3(x1, topY, z1),
        Vec3(x1, topY, z0),
      ],
      color: color,
    ),
    SceneQuad3d(
      corners: [
        Vec3(x0, botY, z0),
        Vec3(x0, botY, z1),
        Vec3(x0, topY, z1),
        Vec3(x0, topY, z0),
      ],
      color: color,
    ),
  ]);
}
