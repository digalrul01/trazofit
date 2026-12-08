import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_theme.dart';
import '../../features/home/presentation/controllers/app_controller.dart';
import '../localization/app_translations.dart';
import 'data_export_service.dart';

/// Opens a neobrutalist modal sheet allowing the user to pick an export format
/// (full JSON backup, workouts CSV, or body weight CSV) and export/share it.
Future<void> showDataExportSheet(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final tr = context.tr;
  final selectedFormat = await showModalBottomSheet<DataExportFormat>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    builder: (ctx) => const _DataExportSheet(),
  );
  if (selectedFormat == null) return;

  try {
    final outcome = await ref.read(dataExportServiceProvider).exportAndShare(
          state: ref.read(trazofitControllerProvider),
          format: selectedFormat,
        );
    final message = outcome.sharedViaSystemSheet
        ? tr.exportSuccessShared(outcome.fileName)
        : tr.exportSuccessClipboard(outcome.fileName);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(SnackBar(content: Text(message)));
  } catch (e) {
    debugPrint('showDataExportSheet error: $e');
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(SnackBar(content: Text(tr.exportFailedMessage)));
  }
}

class _DataExportSheet extends StatelessWidget {
  const _DataExportSheet();

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr.exportSheetTitle,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              decoration: BoxDecoration(
                color: AppDecorations.isDark(context)
                    ? AppDecorations.tokens(context).surface
                    : AppColors.lightBackground,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppDecorations.tokens(context).border,
                  width: 1,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ExportFormatTile(
                      icon: Icons.data_object_rounded,
                      title: tr.exportFormatJsonTitle,
                      subtitle: tr.exportFormatJsonSubtitle,
                      onTap: () => Navigator.of(context).pop(
                        DataExportFormat.fullBackupJson,
                      ),
                    ),
                    const Divider(height: 1),
                    _ExportFormatTile(
                      icon: Icons.fitness_center_rounded,
                      title: tr.exportFormatWorkoutsCsvTitle,
                      subtitle: tr.exportFormatWorkoutsCsvSubtitle,
                      onTap: () => Navigator.of(context).pop(
                        DataExportFormat.workoutsCsv,
                      ),
                    ),
                    const Divider(height: 1),
                    _ExportFormatTile(
                      icon: Icons.monitor_weight_outlined,
                      title: tr.exportFormatWeightsCsvTitle,
                      subtitle: tr.exportFormatWeightsCsvSubtitle,
                      onTap: () => Navigator.of(context).pop(
                        DataExportFormat.bodyWeightsCsv,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExportFormatTile extends StatelessWidget {
  const _ExportFormatTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      leading: Icon(icon, size: 22, color: theme.colorScheme.onSurface),
      title: Text(
        title,
        style: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w700,
          fontSize: 15,
          color: theme.colorScheme.onSurface,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      onTap: onTap,
    );
  }
}
