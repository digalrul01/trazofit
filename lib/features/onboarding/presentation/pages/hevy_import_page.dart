import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/import/hevy_csv_importer.dart';
import '../../../../core/import/import_file_service.dart';
import '../../../../core/import/incoming_csv_service.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';

/// Prompts for confirmation and deletes all imported Hevy workout sessions,
/// keeping manual workouts and custom user routines intact.
Future<bool> confirmAndDeleteHevyImports(
  BuildContext context,
  WidgetRef ref, {
  VoidCallback? onAfterDelete,
}) async {
  final tr = ref.read(appTranslationsProvider);
  final controller = ref.read(trazofitControllerProvider.notifier);
  final count = controller.hevyImportedSessionsCount;
  if (count <= 0) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(tr.noHevyImportsToDelete)));
    return false;
  }

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(tr.deleteHevyImportsTitle),
      content: Text(tr.deleteHevyImportsConfirmBody(count)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(tr.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(ctx).colorScheme.error,
            foregroundColor: Theme.of(ctx).colorScheme.onError,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(tr.deleteHevyImportsConfirmBtn),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) {
    return false;
  }

  final deleted = await controller.deleteHevyImportedSessions();
  if (!context.mounted) return deleted > 0;
  onAfterDelete?.call();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(tr.hevyImportsDeletedSuccess(deleted))),
  );
  return deleted > 0;
}

/// Optional post-onboarding (and Profile/History accessible) screen allowing
/// users coming from Hevy (`.csv`) or TrazoFit backups (`.json`) to import
/// history or skip cleanly.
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
  JsonImportPreview? _jsonPreview;
  String? _loadedFilename;
  String? _errorMessage;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    final initialText = widget.initialCsv;
    if (initialText != null && initialText.trim().isNotEmpty) {
      _applyIncomingContent(initialText, filename: widget.initialFilename);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(incomingCsvProvider.notifier).consume();
        }
      });
    } else {
      final pending = ref.read(incomingCsvProvider);
      if (pending != null && pending.isNotEmpty) {
        _applyIncomingContent(pending.csvContent, filename: pending.filename);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ref.read(incomingCsvProvider.notifier).consume();
          }
        });
      }
    }
  }

  void _applyIncomingContent(
    String rawContent, {
    String? filename,
    String? extension,
  }) {
    final normalized = normalizeCsvText(rawContent);
    if (normalized.trim().isEmpty) return;
    _csvCtrl.text = normalized;
    _loadedFilename = (filename != null && filename.trim().isNotEmpty)
        ? filename.trim()
        : null;
    _analyzeContent(extension: extension, filename: _loadedFilename);
  }

  @override
  void dispose() {
    _csvCtrl.dispose();
    super.dispose();
  }

  void _finishNavigation() {
    final router = GoRouter.maybeOf(context);
    final onboardingCompleted =
        ref.read(trazofitControllerProvider).onboardingCompleted;
    if (widget.fromOnboarding) {
      if (!onboardingCompleted) {
        if (router != null && router.canPop()) {
          router.pop();
        } else if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else if (router != null) {
          router.go(AppRoutes.onboarding);
        }
        return;
      }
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

  Future<void> _loadImportFile() async {
    final tr = ref.read(appTranslationsProvider);
    if (widget.onPickCsvText != null) {
      try {
        final content = await widget.onPickCsvText!.call();
        if (content != null && mounted) {
          if (content.trim().isEmpty) {
            setState(() {
              _loadedFilename = null;
              _preview = null;
              _jsonPreview = null;
              _errorMessage = tr.importEmptyFileError;
            });
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(tr.importEmptyFileError)));
            return;
          }
          _csvCtrl.text = normalizeCsvText(content);
          setState(() {
            _loadedFilename = null;
            _analyzeContent();
          });
        }
      } catch (e) {
        debugPrint('HevyImportPage picker error: $e');
        if (mounted) {
          setState(() => _errorMessage = tr.hevyFileReadError);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(tr.hevyFileReadError)));
        }
      }
      return;
    }

    try {
      final picker = ref.read(importFilePickerProvider);
      final picked = await picker(allowedExtensions: const ['csv', 'json']);
      if (picked == null || !mounted) {
        return;
      }
      if (picked.content.trim().isEmpty) {
        setState(() {
          _loadedFilename = picked.filename;
          _preview = null;
          _jsonPreview = null;
          _errorMessage = tr.importEmptyFileError;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr.importEmptyFileError)));
        return;
      }

      _csvCtrl.text = picked.content;
      setState(() {
        _loadedFilename = picked.filename;
        _analyzeContent(extension: picked.extension, filename: picked.filename);
      });
      if (_errorMessage != null && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_errorMessage!)));
      }
    } catch (e) {
      debugPrint('HevyImportPage file read error: $e');
      if (mounted) {
        setState(() => _errorMessage = tr.hevyFileReadError);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr.hevyFileReadError)));
      }
    }
  }

  void _analyzeContent({String? extension, String? filename}) {
    final tr = ref.read(appTranslationsProvider);
    final raw = _csvCtrl.text;
    if (raw.trim().isEmpty) {
      _preview = null;
      _jsonPreview = null;
      _errorMessage = tr.importEmptyFileError;
      return;
    }

    final ext = (extension ?? '').trim().toLowerCase();
    final lowerName = (filename ?? _loadedFilename ?? '').trim().toLowerCase();
    final treatAsJson =
        ext == 'json' ||
        lowerName.endsWith('.json') ||
        looksLikeJsonPayload(raw);

    final state = ref.read(trazofitControllerProvider);
    if (treatAsJson) {
      try {
        final jsonPreview = parseJsonImportPreview(
          rawJson: raw,
          exercises: state.exercises,
          existingSessions: state.completedSessions,
          generateId: _uuid.v4,
        );
        _jsonPreview = jsonPreview;
        _preview = null;
        _errorMessage = null;
      } catch (e) {
        debugPrint('HevyImportPage JSON parse error: $e');
        _jsonPreview = null;
        _preview = null;
        _errorMessage = tr.importInvalidJsonError;
      }
      return;
    }

    final preview = parseHevyWorkoutsCsv(
      rawCsv: raw,
      exercises: state.exercises,
      existingSessions: state.completedSessions,
      generateId: _uuid.v4,
    );
    if (isInvalidCsvImport(raw, preview)) {
      _preview = null;
      _jsonPreview = null;
      _errorMessage = tr.importInvalidCsvError;
      return;
    }

    _preview = preview;
    _jsonPreview = null;
    _errorMessage = null;
  }

  void _analyzeCsv() {
    setState(() {
      _analyzeContent();
    });
  }

  Future<void> _confirmImport() async {
    final csvPreview = _preview;
    final jsonPreview = _jsonPreview;
    final canImportCsv = csvPreview != null && csvPreview.hasSessionsToImport;
    final canImportJson =
        jsonPreview != null && jsonPreview.hasSessionsToImport;
    if ((!canImportCsv && !canImportJson) || _importing) return;

    setState(() => _importing = true);
    final tr = context.tr;
    try {
      final controller = ref.read(trazofitControllerProvider.notifier);
      if (canImportCsv) {
        final imported = await controller.importHevyWorkoutSessions(
          csvPreview.newSessions,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr.hevyImportedSuccess(imported))),
        );
        _finishNavigation();
        return;
      }

      if (jsonPreview!.kind == JsonImportKind.fullBackup) {
        final ok = await controller.importBackupJson(
          jsonPreview.normalizedBackupJson,
        );
        if (!mounted) return;
        if (!ok) {
          setState(() => _errorMessage = tr.importInvalidJsonError);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(tr.importInvalidJsonError)));
          return;
        }
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr.jsonBackupRestoredSuccess)));
        _finishNavigation();
        return;
      }

      final imported = await controller.importHevyWorkoutSessions(
        jsonPreview.newSessions,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr.hevyImportedSuccess(imported))));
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
          _applyIncomingContent(next.csvContent, filename: next.filename);
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ref.read(incomingCsvProvider.notifier).consume();
          }
        });
      }
    });

    final tr = ref.watch(appTranslationsProvider);
    final appState = ref.watch(trazofitControllerProvider);
    final hevyImportedCount = appState.completedSessions
        .where((s) => isHevyImportedSession(s, routines: appState.routines))
        .length;
    final theme = Theme.of(context);
    final preview = _preview;
    final jsonPreview = _jsonPreview;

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
                  const TrazoFitWordmark(fontSize: 16),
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
                  color: AppDecorations.isDark(context)
                      ? AppDecorations.tokens(context).surface
                      : AppColors.lightBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppDecorations.tokens(context).border,
                    width: 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.description_outlined,
                      size: 16,
                      color: Theme.of(context).colorScheme.onSurface,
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
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.errorSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.lightBorder, width: 2),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.error,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (jsonPreview != null) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                decoration: AppDecorations.primaryCard(context),
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      jsonPreview.kind == JsonImportKind.fullBackup
                          ? tr.jsonBackupPreviewTitle
                          : (jsonPreview.hasSessionsToImport
                                ? tr.hevyPreviewSummary(
                                    jsonPreview.newSessions.length,
                                    jsonPreview.totalSetsToImport,
                                    jsonPreview.duplicateSessionsCount,
                                  )
                                : (jsonPreview.duplicateSessionsCount > 0
                                      ? tr.hevyPreviewSummary(
                                          0,
                                          0,
                                          jsonPreview.duplicateSessionsCount,
                                        )
                                      : tr.hevyNothingToImport)),
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    if (jsonPreview.kind == JsonImportKind.fullBackup) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        tr.jsonBackupPreviewSummary(
                          jsonPreview.routinesCount,
                          jsonPreview.sessionsCount,
                          jsonPreview.bodyMetricsCount,
                          jsonPreview.foodLogsCount,
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ] else if (jsonPreview.newSessions.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      ...jsonPreview.newSessions
                          .take(4)
                          .map(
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
                      ...preview.newSessions
                          .take(4)
                          .map(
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
              onPressed: _loadImportFile,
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
                if (_preview != null ||
                    _jsonPreview != null ||
                    _errorMessage != null) {
                  setState(() {
                    _preview = null;
                    _jsonPreview = null;
                    _errorMessage = null;
                  });
                }
              },
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.tonalIcon(
              onPressed: _analyzeCsv,
              icon: const Icon(Icons.search_rounded),
              label: Text(tr.hevyAnalyzeCsvAction),
            ),
            if (!widget.fromOnboarding && hevyImportedCount > 0) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                key: const ValueKey('hevy_page_delete_imports_btn'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.error.withValues(
                      alpha: 0.45,
                    ),
                    width: 1.5,
                  ),
                ),
                onPressed: _importing
                    ? null
                    : () => confirmAndDeleteHevyImports(
                        context,
                        ref,
                        onAfterDelete: () {
                          if (_csvCtrl.text.trim().isNotEmpty && mounted) {
                            setState(() => _analyzeContent());
                          }
                        },
                      ),
                icon: const Icon(Icons.delete_sweep_outlined),
                label: Text(
                  '${tr.deleteHevyImportsAction} ($hevyImportedCount)',
                ),
              ),
            ],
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
                    onPressed:
                        (!_importing &&
                            ((preview != null && preview.hasSessionsToImport) ||
                                (jsonPreview != null &&
                                    jsonPreview.hasSessionsToImport)))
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
