import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/app_number_format.dart';
import '../../domain/exercise_3d_pose.dart';

/// Interactive 360º 3D viewport rendering Pepe and equipment with touch orbit
/// and zoom.
class Pepe3dViewport extends StatefulWidget {
  const Pepe3dViewport({
    super.key,
    required this.snapshot,
    required this.camera,
    required this.onCameraChanged,
    required this.hintLabel,
    this.height = 330,
  });

  final Pepe3dSceneSnapshot snapshot;
  final Exercise3dCameraState camera;
  final ValueChanged<Exercise3dCameraState> onCameraChanged;
  final String hintLabel;
  final double height;

  @override
  State<Pepe3dViewport> createState() => _Pepe3dViewportState();
}

class _Pepe3dViewportState extends State<Pepe3dViewport> {
  double _zoomAtScaleStart = 1.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppDecorations.tokens(context);
    return Container(
      height: widget.height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.border, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onScaleStart: (_) {
                        _zoomAtScaleStart = widget.camera.zoom;
                      },
                      onScaleUpdate: (details) {
                        final nextYaw =
                            widget.camera.yaw +
                            details.focalPointDelta.dx * 0.012;
                        final nextPitch =
                            (widget.camera.pitch +
                                    details.focalPointDelta.dy * 0.010)
                                .clamp(-0.20, 1.25);
                        final nextZoom = details.pointerCount >= 2
                            ? (_zoomAtScaleStart * details.scale).clamp(
                                0.70,
                                2.60,
                              )
                            : widget.camera.zoom;
                        widget.onCameraChanged(
                          widget.camera.copyWith(
                            yaw: nextYaw,
                            pitch: nextPitch,
                            zoom: nextZoom,
                            clearPreset: true,
                          ),
                        );
                      },
                      child: CustomPaint(
                        key: const ValueKey('pepe_3d_canvas'),
                        painter: _Pepe3dScenePainter(
                          snapshot: widget.snapshot,
                          camera: widget.camera,
                          canvasBackground: tokens.surface,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surfaceElevated,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: tokens.border, width: 1.5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.threesixty_rounded,
                            size: 15,
                            color: theme.colorScheme.onSurface,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${widget.camera.yawDegrees}° · ${formatLocaleDecimal(widget.camera.zoom, decimals: 1, isEnglish: Localizations.localeOf(context).languageCode == 'en')}×',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: theme.colorScheme.onSurface,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: tokens.surface,
                border: Border(
                  top: BorderSide(color: tokens.border, width: 1.2),
                ),
              ),
              child: Text(
                widget.hintLabel,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProjectedPoint {
  const _ProjectedPoint({
    required this.screen,
    required this.view,
    required this.scale,
  });

  final Offset screen;
  final Vec3 view;
  final double scale;
}

class _DrawablePrimitive {
  const _DrawablePrimitive({
    required this.depth,
    required this.priority,
    required this.draw,
  });

  final double depth;
  final int priority;
  final void Function(Canvas canvas) draw;
}

class _Pepe3dScenePainter extends CustomPainter {
  const _Pepe3dScenePainter({
    required this.snapshot,
    required this.camera,
    required this.canvasBackground,
  });

  final Pepe3dSceneSnapshot snapshot;
  final Exercise3dCameraState camera;
  final Color canvasBackground;

  Vec3 _toView(Vec3 world) {
    final p = world - camera.target;
    final cosY = math.cos(camera.yaw);
    final sinY = math.sin(camera.yaw);
    // Rotate around Y (yaw)
    final rx = p.x * cosY - p.z * sinY;
    final rz = p.x * sinY + p.z * cosY;
    final ry = p.y;

    // Rotate around X (pitch)
    final cosP = math.cos(camera.pitch);
    final sinP = math.sin(camera.pitch);
    final vx = rx;
    final vy = ry * cosP - rz * sinP;
    final vz = ry * sinP + rz * cosP;
    return Vec3(vx, vy, vz);
  }

  Vec3 _dirToView(Vec3 dir) {
    final cosY = math.cos(camera.yaw);
    final sinY = math.sin(camera.yaw);
    final rx = dir.x * cosY - dir.z * sinY;
    final rz = dir.x * sinY + dir.z * cosY;
    final ry = dir.y;
    final cosP = math.cos(camera.pitch);
    final sinP = math.sin(camera.pitch);
    return Vec3(rx, ry * cosP - rz * sinP, ry * sinP + rz * cosP);
  }

  _ProjectedPoint _project(Vec3 world, Size size) {
    final view = _toView(world);
    final camDist = 3.1 / camera.zoom;
    final zFromCam = math.max(0.45, camDist - view.z);
    final focal = math.min(size.width, size.height) * 0.95;
    final scale = focal / zFromCam;
    final screen = Offset(
      size.width * 0.5 + view.x * scale,
      size.height * 0.52 - view.y * scale,
    );
    return _ProjectedPoint(screen: screen, view: view, scale: scale);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = canvasBackground);

    final primitives = <_DrawablePrimitive>[];

    // 1. Quads (floor mat + bench pads)
    for (var i = 0; i < snapshot.quads.length; i++) {
      final quad = snapshot.quads[i];
      final pts = quad.corners.map((c) => _project(c, size)).toList();
      final avgDepth =
          pts.fold<double>(0, (sum, p) => sum + p.view.z) / pts.length;
      final isFloorMat = i == 0;
      primitives.add(
        _DrawablePrimitive(
          depth: isFloorMat ? -100.0 : avgDepth,
          priority: isFloorMat ? 0 : 1,
          draw: (canvas) {
            final path = Path()
              ..moveTo(pts.first.screen.dx, pts.first.screen.dy);
            for (final pt in pts.skip(1)) {
              path.lineTo(pt.screen.dx, pt.screen.dy);
            }
            path.close();
            canvas.drawPath(
              path,
              Paint()
                ..color = quad.color
                ..style = PaintingStyle.fill,
            );
            canvas.drawPath(
              path,
              Paint()
                ..color = quad.outline
                ..style = PaintingStyle.stroke
                ..strokeWidth = isFloorMat ? 1.5 : 2.0
                ..strokeJoin = StrokeJoin.round,
            );
          },
        ),
      );
    }

    // 2. Cylinders (limbs, torso, bench support, barbell shaft, grip rings, plates)
    for (final cyl in snapshot.cylinders) {
      final pA = _project(cyl.a, size);
      final pB = _project(cyl.b, size);
      final depth = (pA.view.z + pB.view.z) * 0.5;
      primitives.add(
        _DrawablePrimitive(
          depth: depth,
          priority: 1,
          draw: (canvas) => _drawCylinder(canvas, cyl, pA, pB),
        ),
      );
    }

    // 3. Spheres (joints & Pepe's head with headband/eyes)
    for (final sphere in snapshot.spheres) {
      final pC = _project(sphere.center, size);
      primitives.add(
        _DrawablePrimitive(
          depth: pC.view.z,
          priority: 1,
          draw: (canvas) => _drawSphere(canvas, sphere, pC),
        ),
      );
    }

    primitives.sort((a, b) {
      final pCmp = a.priority.compareTo(b.priority);
      if (pCmp != 0) return pCmp;
      return a.depth.compareTo(b.depth);
    });

    for (final item in primitives) {
      item.draw(canvas);
    }
  }

  void _drawCylinder(
    Canvas canvas,
    SceneCylinder3d cyl,
    _ProjectedPoint pA,
    _ProjectedPoint pB,
  ) {
    final rA = cyl.radius * pA.scale;
    final rB = cyl.radius * pB.scale;
    final strokeW = math.max(2.0, rA + rB);
    final cap = cyl.roundCaps ? StrokeCap.round : StrokeCap.butt;

    // Ink outline
    canvas.drawLine(
      pA.screen,
      pB.screen,
      Paint()
        ..color = cyl.outline
        ..strokeWidth = strokeW + 3.6
        ..strokeCap = cap,
    );

    // Fill body
    canvas.drawLine(
      pA.screen,
      pB.screen,
      Paint()
        ..color = cyl.color
        ..strokeWidth = strokeW
        ..strokeCap = cap,
    );

    // Subtle highlight strip to convey 3D curvature
    if (strokeW > 8) {
      final dir = pB.screen - pA.screen;
      final len = dir.distance;
      final normal = len > 0.5
          ? Offset(-dir.dy / len, dir.dx / len)
          : const Offset(0, -1);
      final shift = normal * (strokeW * 0.16);
      canvas.drawLine(
        pA.screen + shift,
        pB.screen + shift,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.16)
          ..strokeWidth = math.max(1.5, strokeW * 0.22)
          ..strokeCap = cap,
      );
    }

    // Disc caps when roundCaps == false and viewed side-on (barbell plates / bench pad)
    if (!cyl.roundCaps && (pB.screen - pA.screen).distance < rB * 1.5) {
      canvas.drawCircle(pB.screen, rB, Paint()..color = cyl.color);
      canvas.drawCircle(
        pB.screen,
        rB,
        Paint()
          ..color = cyl.outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }
  }

  void _drawSphere(Canvas canvas, SceneSphere3d sphere, _ProjectedPoint pC) {
    final radius = math.max(3.0, sphere.radius * pC.scale);
    canvas.drawCircle(pC.screen, radius, Paint()..color = sphere.color);
    canvas.drawCircle(
      pC.screen,
      radius,
      Paint()
        ..color = sphere.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    if (!sphere.isPepeHead) return;

    // Signature monochrome headband.
    final bandRect = Rect.fromCenter(
      center: pC.screen - Offset(0, radius * 0.26),
      width: radius * 1.92,
      height: radius * 0.42,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bandRect, Radius.circular(radius * 0.2)),
      Paint()..color = ExercisePosePalette.highlight,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bandRect, Radius.circular(radius * 0.2)),
      Paint()
        ..color = ExercisePosePalette.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Orient Pepe's eyes along world +Z so 360º back view naturally shows back of head
    final faceView = _dirToView(const Vec3(0, 0, 1));
    if (faceView.z > 0.12) {
      final eyeCenter =
          pC.screen +
          Offset(faceView.x * radius * 0.42, -faceView.y * radius * 0.24);
      final eyeOffset = radius * 0.26;
      final eyeRadius = math.max(1.8, radius * 0.12);
      final eyePaint = Paint()..color = ExercisePosePalette.outline;
      canvas.drawCircle(
        eyeCenter + Offset(-eyeOffset, radius * 0.08),
        eyeRadius,
        eyePaint,
      );
      canvas.drawCircle(
        eyeCenter + Offset(eyeOffset, radius * 0.08),
        eyeRadius,
        eyePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _Pepe3dScenePainter oldDelegate) {
    return oldDelegate.snapshot != snapshot ||
        oldDelegate.camera != camera ||
        oldDelegate.canvasBackground != canvasBackground;
  }
}
