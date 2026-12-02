import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/import/hevy_csv_importer.dart';
import '../../../../core/import/incoming_csv_service.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';

/// Optional post-onboarding (and Profile/History accessible) screen allowing
/// users coming from Hevy to import their workout CSV history or skip cleanly.
class HevyImportPage extends ConsumerStatefulWidget {
  const HevyImportPage({
    super.key,
    this.fromOnboarding = false,
    this.onPickCsvText,
    this.initialCsv,
    this.initialFilename,
  });

  final bool fromOnboarding;
  final Future<String?> Function()? onPickCsvText;
  final String? initialCsv;
  final String? initialFilename;

  @override
  ConsumerState<HevyImportPage> createState() => _HevyImportPageState();
}

class _HevyImportPageState extends ConsumerState<HevyImportPage> {
  final _csvCtrl = TextEditingController();
  final _uuid = const Uuid();
  HevyImportPreview? _preview;
  String? _loadedFilename;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    final initialText = widget.initialCsv;
    if (initialText != null && initialText.trim().isNotEmpty) {
      _applyIncomingCsv(initialText, filename: widget.initialFilename);
    } else {
      final pending = ref.read(incomingCsvProvider);
      if (pending != null && pending.isNotEmpty) {
        _applyIncomingCsv(pending.csvContent, filename: pending.filename);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ref.read(incomingCsvProvider.notifier).consume();
          }
        });
      }
    }
  }

  void _applyIncomingCsv(String rawCsv, {String? filename}) {
    final normalized = normalizeCsvText(rawCsv);
    if (normalized.trim().isEmpty) return;
    _csvCtrl.text = normalized;
    _loadedFilename =
        (filename != null && filename.trim().isNotEmpty) ? filename.trim() : null;
    final state = ref.read(trazofitControllerProvider);
    _preview = parseHevyWorkoutsCsv(
      rawCsv: normalized,
      exercises: state.exercises,
      existingSessions: state.completedSessions,
      generateId: _uuid.v4,
    );
  }

  @override
  void dispose() {
    _csvCtrl.dispose();
    super.dispose();
  }

  void _finishNavigation() {
    final router = GoRouter.maybeOf(context);
    if (widget.fromOnboarding) {
      if (router != null) {
        router.go(AppRoutes.home);
      } else {
        Navigator.of(context).maybePop();
      }
      return;
    }
    if (router != null && router.canPop()) {
      router.pop();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _loadCsvFile() async {
    final tr = context.tr;
    if (widget.onPickCsvText != null) {
      try {
        final content = await widget.onPickCsvText!.call();
        if (content != null && mounted) {
          setState(() {
            _loadedFilename = null;
          });
          _csvCtrl.text = normalizeCsvText(content);
          _analyzeCsv();
        }
      } catch (e) {
        debugPrint('HevyImportPage picker error: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr.hevyFileReadError)),
          );
        }
      }
      return;
    }

    final pathCtrl = TextEditingController();
    final path = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr.hevyFilePathPromptTitle),
        content: TextField(
          controller: pathCtrl,
          decoration: const InputDecoration(
            hintText: '/storage/emulated/0/Download/workouts.csv',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(tr.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(pathCtrl.text.trim()),
            child: Text(tr.hevyLoadCsvFileAction),
          ),
        ],
      ),
    );
    pathCtrl.dispose();

    if (path == null || path.isEmpty || !mounted) return;
    try {
      final raw = await readCsvFileSafely(File(path));
      if (!mounted) return;
      final fileName = path.split(RegExp(r'[/\\]')).last;
      setState(() {
        _loadedFilename = fileName.isNotEmpty ? fileName : null;
      });
      _csvCtrl.text = raw;
      _analyzeCsv();
    } catch (e) {
      debugPrint('HevyImportPage file read error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr.hevyFileReadError)),
        );
      }
    }
  }

  void _analyzeCsv() {
    final state = ref.read(trazofitControllerProvider);
    final preview = parseHevyWorkoutsCsv(
      rawCsv: _csvCtrl.text,
      exercises: state.exercises,
      existingSessions: state.completedSessions,
      generateId: _uuid.v4,
    );
    setState(() => _preview = preview);
  }

  Future<void> _confirmImport() async {
    final preview = _preview;
    if (preview == null || !preview.hasSessionsToImport || _importing) return;

    setState(() => _importing = true);
    final tr = context.tr;
    try {
      final imported = await ref
          .read(trazofitControllerProvider.notifier)
          .importHevyWorkoutSessions(preview.newSessions);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr.hevyImportedSuccess(imported))),
      );
      _finishNavigation();
    } finally {
      if (mounted) {
        setState(() => _importing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<IncomingCsvPayload?>(incomingCsvProvider, (prev, next) {
      if (next != null && next.isNotEmpty && mounted) {
        setState(() {
          _applyIncomingCsv(next.csvContent, filename: next.filename);
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ref.read(incomingCsvProvider.notifier).consume();
          }
        });
      }
    });

    final tr = ref.watch(appTranslationsProvider);
    final theme = Theme.of(context);
    final preview = _preview;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr.hevyImportTitle),
        actions: [
          TextButton(
            onPressed: _finishNavigation,
            child: Text(tr.hevySkipAction),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Container(
              decoration: AppDecorations.primaryCard(context),
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  const PepeMark(size: 54),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr.hevyImportTitle,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr.hevyImportSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_loadedFilename != null) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFB4F72E),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFF424242),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.description_outlined,
                      size: 16,
                      color: Color(0xFF0D0D0D),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tr.hevyLoadedFileBadge(_loadedFilename!),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0D0D0D),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (preview != null) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                decoration: AppDecorations.primaryCard(context),
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      preview.hasSessionsToImport
                          ? tr.hevyPreviewSummary(
                              preview.newSessions.length,
                              preview.totalSetsToImport,
                              preview.duplicateSessionsCount,
                            )
                          : (preview.duplicateSessionsCount > 0
                              ? tr.hevyPreviewSummary(
                                  0,
                                  0,
                                  preview.duplicateSessionsCount,
                                )
                              : tr.hevyNothingToImport),
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    if (preview.hasSessionsToImport) ...[
                      const SizedBox(height: AppSpacing.sm),
                      ...preview.newSessions.take(4).map(
                            (session) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '• ${session.routineName} (${tr.effectiveSetsCountLabel(session.totalSets)})',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: _loadCsvFile,
              icon: const Icon(Icons.upload_file_rounded),
              label: Text(tr.hevyLoadCsvFileAction),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _csvCtrl,
              minLines: 6,
              maxLines: 10,
              decoration: InputDecoration(
                labelText: tr.hevyPasteCsvLabel,
                hintText: tr.hevyPasteCsvHint,
                alignLabelWithHint: true,
              ),
              onChanged: (_) {
                if (_preview != null) {
                  setState(() => _preview = null);
                }
              },
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.tonalIcon(
              onPressed: _analyzeCsv,
              icon: const Icon(Icons.search_rounded),
              label: Text(tr.hevyAnalyzeCsvAction),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                    ),
                    onPressed: _finishNavigation,
                    child: Text(
                      tr.hevySkipAction,
                      maxLines: 1,
                      softWrap: false,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 48,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                    ),
                    onPressed: (preview != null &&
                            preview.hasSessionsToImport &&
                            !_importing)
                        ? _confirmImport
                        : null,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.check_circle_outline, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            tr.hevyConfirmImportAction,
                            maxLines: 1,
                            softWrap: false,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
