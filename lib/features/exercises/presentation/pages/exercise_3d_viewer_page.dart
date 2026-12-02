import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';
import '../../domain/exercise_3d_pose.dart';
import '../widgets/pepe_3d_viewport.dart';

/// Interactive prototype 360º 3D viewer showing Pepe's posture, bench/barbell
/// setup and highlighted grip on white (`#FFFFFF`) background with Play/Pause.
class Exercise3dViewerPage extends ConsumerStatefulWidget {
  const Exercise3dViewerPage({
    super.key,
    required this.exercise,
    this.initialPreset = Exercise3dCameraPreset.overview,
  });

  final Exercise exercise;
  final Exercise3dCameraPreset initialPreset;

  @override
  ConsumerState<Exercise3dViewerPage> createState() =>
      _Exercise3dViewerPageState();
}

class _Exercise3dViewerPageState extends ConsumerState<Exercise3dViewerPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Exercise3dType? _modelType;
  late Exercise3dCameraState _camera;
  bool _isPlaying = true;

  @override
  void initState() {
    super.initState();
    _modelType = resolveExercise3dPrototype(widget.exercise);
    _camera = Exercise3dCameraState.forPreset(
      _modelType ?? Exercise3dType.inclineBenchPress,
      widget.initialPreset,
    );
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    if (_modelType != null) {
      _animController.repeat();
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _togglePlayPause() {
    setState(() {
      _isPlaying = !_isPlaying;
      if (_isPlaying) {
        _animController.repeat();
      } else {
        _animController.stop();
      }
    });
  }

  void _selectPreset(Exercise3dCameraPreset preset) {
    final type = _modelType;
    if (type == null) return;
    setState(() {
      _camera = Exercise3dCameraState.forPreset(type, preset);
    });
  }

  void _adjustZoom(double delta) {
    setState(() {
      _camera = _camera.copyWith(
        zoom: (_camera.zoom + delta).clamp(0.70, 2.60),
        clearPreset: true,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(appTranslationsProvider);
    final state = ref.watch(trazofitControllerProvider);
    final language =
        state.profile?.exerciseLanguage.code ?? state.deviceLanguage.code;
    final exerciseTitle = widget.exercise.nameForLanguage(language);
    final modelType = _modelType;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          tr.viewer3dTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: modelType == null
            ? _Unavailable3dFallback(
                exerciseTitle: exerciseTitle,
                tr: tr,
              )
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFB4F72E),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFF424242),
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          tr.viewer3dBadge,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF0D0D0D),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          exerciseTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AnimatedBuilder(
                    animation: _animController,
                    builder: (context, _) {
                      final snapshot = buildPepe3dSceneSnapshot(
                        type: modelType,
                        phase: _animController.value,
                      );
                      return Pepe3dViewport(
                        snapshot: snapshot,
                        camera: _camera,
                        hintLabel: tr.viewer3dHint,
                        onCameraChanged: (next) =>
                            setState(() => _camera = next),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    decoration: AppDecorations.primaryCard(context),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: FilledButton.icon(
                                key: const ValueKey('viewer_3d_play_pause'),
                                onPressed: _togglePlayPause,
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFB4F72E),
                                  foregroundColor: const Color(0xFF0D0D0D),
                                  minimumSize: const Size(0, 44),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                ),
                                icon: Icon(
                                  _isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                ),
                                label: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    _isPlaying
                                        ? tr.pause3dAction
                                        : tr.play3dAction,
                                    maxLines: 1,
                                    softWrap: false,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            IconButton.outlined(
                              key: const ValueKey('viewer_3d_zoom_out'),
                              onPressed: () => _adjustZoom(-0.25),
                              tooltip: 'Zoom -',
                              icon: const Icon(Icons.zoom_out_rounded),
                            ),
                            IconButton.outlined(
                              key: const ValueKey('viewer_3d_zoom_in'),
                              onPressed: () => _adjustZoom(0.25),
                              tooltip: 'Zoom +',
                              icon: const Icon(Icons.zoom_in_rounded),
                            ),
                            IconButton.outlined(
                              key: const ValueKey('viewer_3d_reset'),
                              onPressed: () => _selectPreset(
                                Exercise3dCameraPreset.overview,
                              ),
                              tooltip: tr.resetCamera3dAction,
                              icon: const Icon(Icons.restart_alt_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            _CameraPresetChip(
                              key: const ValueKey('preset_overview'),
                              label: tr.presetOverview3d,
                              icon: Icons.threesixty_rounded,
                              selected: _camera.preset ==
                                  Exercise3dCameraPreset.overview,
                              onTap: () => _selectPreset(
                                Exercise3dCameraPreset.overview,
                              ),
                            ),
                            _CameraPresetChip(
                              key: const ValueKey('preset_grip_focus'),
                              label: tr.presetGripFocus3d,
                              icon: Icons.pan_tool_alt_outlined,
                              selected: _camera.preset ==
                                  Exercise3dCameraPreset.gripFocus,
                              onTap: () => _selectPreset(
                                Exercise3dCameraPreset.gripFocus,
                              ),
                            ),
                            _CameraPresetChip(
                              key: const ValueKey('preset_side_profile'),
                              label: tr.presetSideProfile3d,
                              icon: Icons.straighten_rounded,
                              selected: _camera.preset ==
                                  Exercise3dCameraPreset.sideProfile,
                              onTap: () => _selectPreset(
                                Exercise3dCameraPreset.sideProfile,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    decoration: AppDecorations.primaryCard(context),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: AppDecorations.limePill(
                                context,
                                radius: 8,
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.center_focus_strong_rounded,
                                size: 16,
                                color: AppDecorations.onLime(context),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                tr.viewer3dGripCueTitle,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          switch (modelType) {
                            Exercise3dType.flatBenchPress =>
                              tr.viewer3dFlatBenchCue,
                            Exercise3dType.inclineBenchPress =>
                              tr.viewer3dInclineCue,
                            Exercise3dType.barbellSquat => tr.viewer3dSquatCue,
                          },
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _CameraPresetChip extends StatelessWidget {
  const _CameraPresetChip({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      showCheckmark: false,
      selected: selected,
      onSelected: (_) => onTap(),
      avatar: Icon(
        icon,
        size: 16,
        color: selected
            ? const Color(0xFF0D0D0D)
            : Theme.of(context).colorScheme.onSurface,
      ),
      label: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: selected
              ? const Color(0xFF0D0D0D)
              : Theme.of(context).colorScheme.onSurface,
        ),
      ),
      selectedColor: const Color(0xFFB4F72E),
    );
  }
}

class _Unavailable3dFallback extends StatelessWidget {
  const _Unavailable3dFallback({
    required this.exerciseTitle,
    required this.tr,
  });

  final String exerciseTitle;
  final AppTranslations tr;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Container(
          decoration: AppDecorations.primaryCard(context),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const PepeMark(size: 64),
              const SizedBox(height: AppSpacing.md),
              Text(
                exerciseTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                tr.viewer3dUnavailableTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                tr.viewer3dUnavailableBody,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text(tr.backToExerciseAction),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
