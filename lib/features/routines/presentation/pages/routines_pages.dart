import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/app_number_format.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../../shared/widgets/exercise_media_image.dart';
import '../../../home/presentation/controllers/app_controller.dart';
import '../../../workout_session/presentation/pages/workout_pages.dart';
import '../../domain/routine_templates.dart';
import 'routine_generator_page.dart';

class RoutinesPage extends ConsumerStatefulWidget {
  const RoutinesPage({super.key});

  @override
  ConsumerState<RoutinesPage> createState() => _RoutinesPageState();
}

class _RoutinesPageState extends ConsumerState<RoutinesPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
    final tr = ref.watch(appTranslationsProvider);
    final routines = state.routines;
    final filtered = routines.where((routine) {
      final query = _query.trim().toLowerCase();
      if (query.isEmpty) return true;
      return '${routine.name} ${routine.notes}'.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(tr.routinesTitle),
        actions: [
          IconButton(
            tooltip: tr.loadTemplateAction,
            onPressed: () => _showRoutineTemplatesSheet(context, ref),
            icon: const Icon(Icons.library_add_outlined),
          ),
          IconButton(
            tooltip: tr.newRoutine,
            onPressed: () => _openRoutineEditor(context),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            120,
          ),
          children: [
            _PremiumSearchField(
              controller: _search,
              hintText: tr.searchRoutineHint,
              onChanged: (value) => setState(() => _query = value),
            ),
            if (state.bootstrapped && routines.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openRoutineEditor(context),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(
                        tr.newRoutine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showRoutineTemplatesSheet(context, ref),
                      icon: const Icon(Icons.library_add_outlined, size: 18),
                      label: Text(
                        tr.templatesTabLabel,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const ValueKey('routines_open_generator_btn'),
                  onPressed: () => _openRoutineGenerator(context),
                  icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                  label: Text(tr.generateAdaptedRoutineAction),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            if (!state.bootstrapped)
              const _RoutineSkeletonList()
            else if (routines.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: EmptyState(
                  title: tr.noRoutinesTitle,
                  message: tr.noRoutinesMsg,
                  action: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320),
                      child: Column(
                        key: const ValueKey('routines_empty_actions_column'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          OutlinedButton.icon(
                            key: const ValueKey('routines_open_generator_btn'),
                            onPressed: () => _openRoutineGenerator(context),
                            icon: const Icon(
                              Icons.auto_fix_high_rounded,
                              size: 18,
                            ),
                            label: Text(tr.generateAdaptedRoutineAction),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          OutlinedButton.icon(
                            key: const ValueKey('routines_load_template_btn'),
                            onPressed: () =>
                                _showRoutineTemplatesSheet(context, ref),
                            icon: const Icon(
                              Icons.library_add_outlined,
                              size: 18,
                            ),
                            label: Text(tr.loadTemplateAction),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          FilledButton(
                            key: const ValueKey('routines_create_empty_btn'),
                            onPressed: () => _openRoutineEditor(context),
                            child: Text(tr.createRoutine),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            else if (filtered.isEmpty)
              EmptyState(title: tr.noResultsTitle, message: tr.noResultsMsg)
            else ...[
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Text(
                  tr.myRoutinesCountLabel(filtered.length),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ...filtered.map((routine) => _RoutineListCard(routine: routine)),
            ],
          ],
        ),
      ),
    );
  }
}

class _RoutineListCard extends ConsumerWidget {
  const _RoutineListCard({required this.routine});

  final Routine routine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = context.tr;
    final theme = Theme.of(context);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final state = ref.watch(trazofitControllerProvider);
    final language = state.profile?.exerciseLanguage.code ?? 'es';
    final previewNames = routine.exercises
        .take(3)
        .map(
          (item) =>
              controller.exerciseById(item.exerciseId)?.nameForLanguage(language) ??
              '',
        )
        .where((name) => name.isNotEmpty)
        .toList();
    final countsLabel = tr.isEnglish
        ? '${routine.exercises.length} exercises · ${routine.totalSets} sets'
        : '${routine.exercises.length} ejercicios · ${routine.totalSets} series';

    return Container(
      key: ValueKey('routine_card_${routine.id}'),
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: _premiumCardDecoration(context),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: () => _openRoutineDetail(context, routine.id),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: AppDecorations.iconTile(context),
                      child: Icon(
                        routine.isTemplate
                            ? Icons.auto_awesome_rounded
                            : AppIcons.routinesSelected,
                        color: theme.colorScheme.onSurfaceVariant,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            routine.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            countsLabel,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: ValueKey('routine_menu_${routine.id}'),
                      tooltip: tr.routineActionsTooltip,
                      onPressed: () {
                        unawaited(HapticFeedback.selectionClick());
                        _showRoutineActionsSheet(context, ref, routine);
                      },
                      icon: Icon(
                        Icons.more_horiz_rounded,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                if (previewNames.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    previewNames.join(', '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      unawaited(HapticFeedback.mediumImpact());
                      final session = await ref
                          .read(trazofitControllerProvider.notifier)
                          .startWorkout(routine.id);
                      if (context.mounted && session != null) {
                        _openActiveWorkout(context);
                      }
                    },
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: Text(tr.startWorkoutAction),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _showRoutineActionsSheet(
  BuildContext context,
  WidgetRef ref,
  Routine routine, {
  VoidCallback? onDeleted,
  VoidCallback? onDuplicated,
}) async {
  final tr = context.tr;
  final theme = Theme.of(context);
  final t = AppDecorations.tokens(context);
  final destructiveColor = AppDecorations.destructiveInk(context);

  final selected = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheetContext) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              routine.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              decoration: BoxDecoration(
                color: AppDecorations.isDark(sheetContext)
                    ? t.surface
                    : t.background,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: t.border, width: 1),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _RoutineActionSheetRow(
                    key: ValueKey('routine_sheet_edit_${routine.id}'),
                    icon: Icons.edit_outlined,
                    label: tr.editRoutineAction,
                    color: t.textPrimary,
                    onTap: () => Navigator.of(sheetContext).pop('edit'),
                  ),
                  Divider(height: 1, thickness: 1, color: t.border),
                  _RoutineActionSheetRow(
                    key: ValueKey('routine_sheet_duplicate_${routine.id}'),
                    icon: Icons.copy_rounded,
                    label: tr.duplicateRoutineAction,
                    color: t.textPrimary,
                    onTap: () => Navigator.of(sheetContext).pop('duplicate'),
                  ),
                  Divider(height: 1, thickness: 1, color: t.border),
                  _RoutineActionSheetRow(
                    key: ValueKey('routine_sheet_delete_${routine.id}'),
                    icon: Icons.close_rounded,
                    label: tr.deleteRoutineAction,
                    color: destructiveColor,
                    isDestructive: true,
                    onTap: () => Navigator.of(sheetContext).pop('delete'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  if (selected == null || !context.mounted) return;
  unawaited(HapticFeedback.selectionClick());
  if (selected == 'edit') {
    _openRoutineEditor(context, routineId: routine.id);
  } else if (selected == 'duplicate') {
    await ref
        .read(trazofitControllerProvider.notifier)
        .duplicateRoutine(routine.id);
    if (context.mounted) {
      onDuplicated?.call();
    }
  } else if (selected == 'delete') {
    final deleted = await _confirmAndDeleteRoutine(context, ref, routine);
    if (deleted && context.mounted) {
      onDeleted?.call();
    }
  }
}

class _RoutineActionSheetRow extends StatelessWidget {
  const _RoutineActionSheetRow({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 15,
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: color,
                  fontWeight: isDestructive ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<bool> _confirmAndDeleteRoutine(
  BuildContext context,
  WidgetRef ref,
  Routine routine,
) async {
  final tr = context.tr;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(tr.deleteRoutineConfirmTitle),
      content: Text(tr.deleteRoutineConfirmBody(routine.name)),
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
          child: Text(tr.delete),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;
  await ref.read(trazofitControllerProvider.notifier).deleteRoutine(routine.id);
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr.routineDeletedSuccess(routine.name))),
    );
  }
  return true;
}

void _openRoutineDetail(BuildContext context, String routineId) {
  if (GoRouter.maybeOf(context) != null) {
    context.push('/routines/$routineId');
  } else {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RoutineDetailPage(routineId: routineId),
      ),
    );
  }
}

void _openRoutineEditor(BuildContext context, {String? routineId}) {
  if (GoRouter.maybeOf(context) != null) {
    if (routineId == null) {
      context.push(AppRoutes.newRoutine);
    } else {
      context.push('/routines/$routineId/edit');
    }
  } else {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RoutineEditorPage(routineId: routineId),
      ),
    );
  }
}

void _openRoutineGenerator(BuildContext context) {
  if (GoRouter.maybeOf(context) != null) {
    context.push(AppRoutes.generateRoutine);
  } else {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const RoutineGeneratorPage(),
      ),
    );
  }
}

void _openActiveWorkout(BuildContext context) {
  if (GoRouter.maybeOf(context) != null) {
    context.push(AppRoutes.activeWorkout);
  } else {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ActiveWorkoutPage()));
  }
}

Future<void> _showRoutineTemplatesSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  final result =
      await showModalBottomSheet<({Routine routine, bool openEditor})>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (ctx) => const _RoutineTemplatesSheet(),
      );
  if (result == null || !context.mounted) return;
  if (result.openEditor) {
    _openRoutineEditor(context, routineId: result.routine.id);
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.tr.templateCreatedBanner(result.routine.name)),
      ),
    );
  }
}

class _RoutineTemplatesSheet extends ConsumerStatefulWidget {
  const _RoutineTemplatesSheet();

  @override
  ConsumerState<_RoutineTemplatesSheet> createState() =>
      _RoutineTemplatesSheetState();
}

class _RoutineTemplatesSheetState
    extends ConsumerState<_RoutineTemplatesSheet> {
  int _selectedTab = 0;
  final _importController = TextEditingController();
  String? _importError;

  @override
  void dispose() {
    _importController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final state = ref.watch(trazofitControllerProvider);
    final language =
        state.profile?.exerciseLanguage.code ?? state.deviceLanguage.code;
    final theme = Theme.of(context);

    return FractionallySizedBox(
      heightFactor: 0.86,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr.templatesSheetTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tr.templatesSubtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: Center(child: Text(tr.templatesTabLabel)),
                    selected: _selectedTab == 0,
                    onSelected: (_) => setState(() => _selectedTab = 0),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: ChoiceChip(
                    label: Center(child: Text(tr.importBlockTabLabel)),
                    selected: _selectedTab == 1,
                    onSelected: (_) => setState(() => _selectedTab = 1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: _selectedTab == 0
                  ? ListView.separated(
                      itemCount: starterRoutineTemplates.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (ctx, index) {
                        final template = starterRoutineTemplates[index];
                        final previewNames = template.slots
                            .map((slot) {
                              final id = resolveExerciseIdForTemplate(
                                state.exercises,
                                slot.preferredNames,
                                fallbackGroup: slot.fallbackGroup,
                              );
                              final match = state.exercises
                                  .where((ex) => ex.id == id)
                                  .firstOrNull;
                              return match?.nameForLanguage(language) ?? '';
                            })
                            .where((name) => name.isNotEmpty)
                            .toList();

                        return Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: _premiumCardDecoration(ctx),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: AppDecorations.iconTile(
                                  ctx,
                                  radius: 8,
                                ),
                                child: Text(
                                  template.tag(isEnglish: tr.isEnglish),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: AppDecorations.accentGreenInk(ctx),
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                template.name(isEnglish: tr.isEnglish),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                template.notes(isEnglish: tr.isEnglish),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              if (previewNames.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  previewNames.join(' · '),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                              const SizedBox(height: AppSpacing.md),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => _createTemplate(
                                        template,
                                        openEditor: false,
                                      ),
                                      child: Text(tr.addTemplateNow),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    flex: 2,
                                    child: FilledButton.icon(
                                      onPressed: () => _createTemplate(
                                        template,
                                        openEditor: true,
                                      ),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 16,
                                      ),
                                      label: Text(tr.useAndEditTemplate),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    )
                  : ListView(
                      children: [
                        Text(
                          tr.importBlockHelper,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextField(
                          controller: _importController,
                          minLines: 6,
                          maxLines: 10,
                          decoration: InputDecoration(
                            hintText: tr.importBlockHint,
                            errorText: _importError,
                            alignLabelWithHint: true,
                          ),
                          onChanged: (_) {
                            if (_importError != null) {
                              setState(() => _importError = null);
                            }
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        FilledButton.icon(
                          onPressed: _importStructured,
                          icon: const Icon(Icons.download_done_rounded),
                          label: Text(tr.importRoutineAction),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createTemplate(
    RoutineTemplatePreset template, {
    required bool openEditor,
  }) async {
    unawaited(HapticFeedback.selectionClick());
    final created = await ref
        .read(trazofitControllerProvider.notifier)
        .createRoutineFromTemplate(template);
    if (!mounted) return;
    Navigator.of(context).pop((routine: created, openEditor: openEditor));
  }

  Future<void> _importStructured() async {
    final created = await ref
        .read(trazofitControllerProvider.notifier)
        .importStructuredRoutine(_importController.text);
    if (!mounted) return;
    if (created == null) {
      setState(() => _importError = context.tr.importRoutineError);
      return;
    }
    Navigator.of(context).pop((routine: created, openEditor: true));
  }
}

class RoutineDetailPage extends ConsumerWidget {
  const RoutineDetailPage({super.key, required this.routineId});

  final String routineId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(appTranslationsProvider);
    final language =
        ref.watch(trazofitControllerProvider).profile?.exerciseLanguage.code ??
        'es';
    final controller = ref.watch(trazofitControllerProvider.notifier);
    final routine = controller.routineById(routineId);
    if (routine == null) {
      return Scaffold(
        appBar: AppBar(
          leading: _BackArrow(fallback: AppRoutes.routines),
          title: Text(tr.isEnglish ? 'Routine' : 'Rutina'),
        ),
        body: EmptyState(
          title: tr.isEnglish ? 'Routine not found' : 'Rutina no encontrada',
          message: tr.isEnglish
              ? 'This routine no longer exists.'
              : 'Esta rutina ya no existe.',
        ),
      );
    }

    final items = [...routine.exercises]
      ..sort((a, b) => a.order.compareTo(b.order));

    return Scaffold(
      appBar: AppBar(
        leading: _BackArrow(fallback: AppRoutes.routines),
        title: Text(tr.isEnglish ? 'Routine' : 'Rutina'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: tr.edit,
            onPressed: () => _openRoutineEditor(context, routineId: routine.id),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: tr.routineActionsTooltip,
            onPressed: () {
              unawaited(HapticFeedback.selectionClick());
              _showRoutineActionsSheet(
                context,
                ref,
                routine,
                onDuplicated: () {
                  if (GoRouter.maybeOf(context) != null) {
                    context.pop();
                  } else {
                    Navigator.of(context).pop();
                  }
                },
                onDeleted: () {
                  if (GoRouter.maybeOf(context) != null) {
                    context.go(AppRoutes.routines);
                  } else {
                    Navigator.of(context).pop();
                  }
                },
              );
            },
            icon: const Icon(Icons.more_horiz_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            120,
          ),
          children: [
            Text(
              routine.name,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            if (routine.notes.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(routine.notes, style: Theme.of(context).textTheme.bodyLarge),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: () async {
                unawaited(HapticFeedback.mediumImpact());
                final session = await controller.startWorkout(routine.id);
                if (context.mounted && session != null) {
                  _openActiveWorkout(context);
                }
              },
              icon: const Icon(Icons.play_arrow),
              label: Text(
                tr.isEnglish ? 'Start workout' : 'Empezar entrenamiento',
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppSectionHeader(
              title: tr.isEnglish ? 'Exercises' : 'Ejercicios',
              subtitle: tr.isEnglish
                  ? '${items.length} exercises · ${routine.totalSets} sets'
                  : '${items.length} ejercicios · ${routine.totalSets} series',
            ),
            const SizedBox(height: AppSpacing.md),
            ...items.map((item) {
              final exercise =
                  controller.exerciseById(item.exerciseId) ??
                  (item.exerciseId.startsWith('hevy_')
                      ? Exercise(
                          id: item.exerciseId,
                          name: item.exerciseId
                              .substring(5)
                              .replaceAll('_', ' '),
                          muscleGroup: MuscleGroup.fullBody,
                          type: ExerciseType.strength,
                          description: '',
                          equipment: 'Hevy',
                          instructions: const [],
                          commonMistakes: const [],
                          mediaLabel: '',
                          imageAsset: '',
                        )
                      : null);
              if (exercise == null) {
                return const SizedBox.shrink();
              }
              final last = controller.lastCompletedSetForExercise(exercise.id);
              final pr = controller.personalRecordForExercise(exercise.id);
              return _RoutineExerciseCard(
                item: item,
                exercise: exercise,
                last: last,
                pr: pr,
                language: language,
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _RoutineExerciseCard extends StatelessWidget {
  const _RoutineExerciseCard({
    required this.item,
    required this.exercise,
    required this.last,
    required this.pr,
    required this.language,
  });

  final RoutineExercise item;
  final Exercise exercise;
  final WorkoutSetEntry? last;
  final WorkoutSetEntry? pr;
  final String language;

  @override
  Widget build(BuildContext context) {
    final totalSets = item.warmupSets + item.workingSets;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      decoration: _premiumCardDecoration(context),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => context.push('/exercises/${exercise.id}'),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _ExerciseAvatar(exercise: exercise, size: 54),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            exercise.nameForLanguage(language),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            exercise.muscleGroup.label,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      color: AppDecorations.accentInk(context),
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        'Temporizador de descanso: ${_formatRest(item.restSeconds)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppDecorations.accentInk(context),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                _SetsTable(
                  totalSets: totalSets,
                  warmupSets: item.warmupSets,
                  repsLabel: item.targetRepsLabel,
                  previousWeight: last?.weightKg,
                  isEnglish: language == 'en',
                ),
                if (last != null || pr != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      if (last != null)
                        Expanded(
                          child: _MiniStat(
                            label: language == 'en' ? 'Last' : 'Última',
                            value:
                                '${formatWeightKg(last!.weightKg, isEnglish: language == 'en', trimWhole: false)} × ${last!.reps}',
                          ),
                        ),
                      if (last != null && pr != null)
                        const SizedBox(width: AppSpacing.sm),
                      if (pr != null)
                        Expanded(
                          child: _MiniStat(
                            label: 'PR',
                            value:
                                '${formatWeightKg(pr!.weightKg, isEnglish: language == 'en')} × ${pr!.reps}',
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SetsTable extends StatelessWidget {
  const _SetsTable({
    required this.totalSets,
    required this.warmupSets,
    required this.repsLabel,
    required this.previousWeight,
    this.isEnglish = false,
  });

  final int totalSets;
  final int warmupSets;
  final String repsLabel;
  final double? previousWeight;
  final bool isEnglish;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Column(
        children: [
          const _TableRow(cells: ['SET', 'KG', 'REPS'], header: true),
          for (var index = 0; index < totalSets; index++)
            _TableRow(
              cells: [
                '${index + 1}',
                _plannedWeight(index),
                index < warmupSets ? '8-12' : repsLabel,
              ],
              shaded: index.isOdd,
            ),
        ],
      ),
    );
  }

  String _plannedWeight(int index) {
    final weight = previousWeight;
    if (weight == null || weight <= 0) {
      return '-';
    }
    final planned = index < warmupSets ? weight * 0.55 : weight;
    return formatCompactLocaleNumber(
      planned,
      decimals: 1,
      isEnglish: isEnglish,
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({
    required this.cells,
    this.header = false,
    this.shaded = false,
  });

  final List<String> cells;
  final bool header;
  final bool shaded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final style = header
        ? TextStyle(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 12,
            fontWeight: FontWeight.w900,
            letterSpacing: 0,
          )
        : TextStyle(
            color: theme.colorScheme.onSurface,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          );
    return Container(
      color: header
          ? theme.scaffoldBackgroundColor
          : shaded
          ? (isDark
                ? AppColors.darkSurface
                : AppColors.lightProgressTrack.withValues(alpha: 0.45))
          : theme.colorScheme.surface,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
      child: Row(
        children: [
          Expanded(child: Text(cells[0], style: style)),
          Expanded(child: Text(cells[1], style: style)),
          Expanded(flex: 2, child: Text(cells[2], style: style)),
        ],
      ),
    );
  }
}

class RoutineEditorPage extends ConsumerStatefulWidget {
  const RoutineEditorPage({super.key, this.routineId});

  final String? routineId;

  @override
  ConsumerState<RoutineEditorPage> createState() => _RoutineEditorPageState();
}

class _RoutineEditorPageState extends ConsumerState<RoutineEditorPage> {
  final _uuid = const Uuid();
  final _name = TextEditingController();
  final _notes = TextEditingController();
  List<RoutineExercise> _items = [];

  @override
  void initState() {
    super.initState();
    final controller = ref.read(trazofitControllerProvider.notifier);
    final existing = widget.routineId == null
        ? null
        : controller.routineById(widget.routineId!);
    _name.text = existing?.name ?? 'Nueva rutina';
    _notes.text = existing?.notes ?? '';
    _items = existing?.exercises.map((item) => item.copyWith()).toList() ?? [];
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
    final language = state.profile?.exerciseLanguage.code ?? 'es';

    return Scaffold(
      appBar: AppBar(
        leading: _BackArrow(fallback: AppRoutes.routines),
        title: Text(
          widget.routineId == null ? 'Crear rutina' : 'Editar rutina',
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            120,
          ),
          children: [
            AppTextField(controller: _name, label: 'Nombre de la rutina'),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _notes,
              label: 'Notas (opcional)',
              maxLines: 2,
            ),
            const SizedBox(height: AppSpacing.xl),
            AppSectionHeader(
              title: context.tr.routineExercisesTitle,
              subtitle: context.tr.routineExercisesSubtitle(_items.length),
              action: _items.isNotEmpty
                  ? FilledButton.tonalIcon(
                      onPressed: () => _openExercisePicker(context),
                      icon: const Icon(Icons.add),
                      label: Text(context.tr.addExercise),
                    )
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
            if (_items.isEmpty)
              Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: AppDecorations.primaryCard(context),
                child: Column(
                  children: [
                    Icon(
                      Icons.fitness_center_outlined,
                      size: 48,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      context.tr.noExercisesAdded,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      context.tr.noExercisesAddedSubtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton.icon(
                      onPressed: () => _openExercisePicker(context),
                      icon: const Icon(Icons.add),
                      label: Text(context.tr.addFirstExercise),
                    ),
                  ],
                ),
              )
            else ...[
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  final exercise = state.exercises
                      .where((exercise) => exercise.id == item.exerciseId)
                      .firstOrNull;
                  return _RoutineEditorItem(
                    key: ValueKey(item.id),
                    item: item,
                    exercise: exercise,
                    language: language,
                    onRemove: () => setState(() => _items.removeAt(index)),
                    onChanged: (next) => _replace(index, next),
                  );
                },
                itemCount: _items.length,
                onReorderItem: (oldIndex, newIndex) {
                  setState(() {
                    final item = _items.removeAt(oldIndex);
                    _items.insert(newIndex, item);
                    _items = [
                      for (var i = 0; i < _items.length; i++)
                        _items[i].copyWith(order: i),
                    ];
                  });
                },
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _openExercisePicker(context),
                  icon: const Icon(Icons.add),
                  label: const Text('+ Añadir otro ejercicio'),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _items.isEmpty ? null : _save,
                child: const Text('Guardar rutina'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openExercisePicker(BuildContext context) async {
    final exercises = ref.read(trazofitControllerProvider).exercises;
    final language =
        ref.read(trazofitControllerProvider).profile?.exerciseLanguage.code ??
        'es';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ExerciseSearchModal(
        exercises: exercises,
        language: language,
        routineExercises: _items,
        onSaveExercise: _saveConfiguredExercise,
        onRemoveExercise: (exerciseId) {
          _removeExerciseById(exerciseId);
        },
      ),
    );
  }

  void _saveConfiguredExercise(
    Exercise exercise,
    int workingSets,
    int warmupSets,
    int repsMin,
    int repsMax,
    int restSeconds,
  ) {
    setState(() {
      final index = _items.indexWhere((it) => it.exerciseId == exercise.id);
      if (index >= 0) {
        _items[index] = _items[index].copyWith(
          warmupSets: warmupSets,
          workingSets: workingSets,
          targetReps: repsMax,
          targetRepsMin: repsMin,
          targetRepsMax: repsMax,
          restSeconds: restSeconds,
        );
      } else {
        _items.add(
          RoutineExercise(
            id: _uuid.v4(),
            exerciseId: exercise.id,
            order: _items.length,
            warmupSets: warmupSets,
            workingSets: workingSets,
            targetReps: repsMax,
            targetRepsMin: repsMin,
            targetRepsMax: repsMax,
            restSeconds: restSeconds,
            notes: '',
          ),
        );
      }
    });
  }

  void _removeExerciseById(String exerciseId) {
    setState(() {
      _items.removeWhere((it) => it.exerciseId == exerciseId);
      for (var i = 0; i < _items.length; i++) {
        _items[i] = _items[i].copyWith(order: i);
      }
    });
  }

  void _replace(int index, RoutineExercise item) {
    setState(() => _items[index] = item);
  }

  Future<void> _save() async {
    unawaited(HapticFeedback.mediumImpact());
    final existing = widget.routineId == null
        ? null
        : ref
              .read(trazofitControllerProvider.notifier)
              .routineById(widget.routineId!);
    final routine = Routine(
      id: existing?.id ?? _uuid.v4(),
      name: _name.text.trim().isEmpty ? 'Rutina' : _name.text.trim(),
      notes: _notes.text.trim(),
      isTemplate: false,
      exercises: _items,
      updatedAt: DateTime.now(),
    );
    await ref.read(trazofitControllerProvider.notifier).saveRoutine(routine);
    if (!mounted) return;
    if (GoRouter.maybeOf(context) != null) {
      context.go('/routines/${routine.id}');
    } else {
      Navigator.of(context).pop();
    }
  }
}

class _ExerciseSearchModal extends StatefulWidget {
  const _ExerciseSearchModal({
    required this.exercises,
    required this.language,
    required this.routineExercises,
    required this.onSaveExercise,
    required this.onRemoveExercise,
  });

  final List<Exercise> exercises;
  final String language;
  final List<RoutineExercise> routineExercises;
  final void Function(
    Exercise exercise,
    int workingSets,
    int warmupSets,
    int repsMin,
    int repsMax,
    int restSeconds,
  )
  onSaveExercise;
  final void Function(String exerciseId) onRemoveExercise;

  @override
  State<_ExerciseSearchModal> createState() => _ExerciseSearchModalState();
}

class _ExerciseSearchModalState extends State<_ExerciseSearchModal> {
  final _searchController = TextEditingController();
  String _query = '';
  MuscleGroup? _selectedGroup;
  String? _selectedEquipment;
  late final Map<String, RoutineExercise> _addedExercises;
  final Set<String> _selectedBatchIds = <String>{};

  @override
  void initState() {
    super.initState();
    _addedExercises = {
      for (final item in widget.routineExercises) item.exerciseId: item,
    };
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleBatchSelection(Exercise exercise) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedBatchIds.contains(exercise.id)) {
        _selectedBatchIds.remove(exercise.id);
      } else {
        _selectedBatchIds.add(exercise.id);
      }
    });
  }

  void _commitBatchSelection() {
    if (_selectedBatchIds.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    HapticFeedback.mediumImpact();
    for (final exercise in widget.exercises) {
      if (_selectedBatchIds.contains(exercise.id) &&
          !_addedExercises.containsKey(exercise.id)) {
        widget.onSaveExercise(exercise, 3, 0, 8, 12, 90);
      }
    }
    Navigator.of(context).pop();
  }

  Future<void> _handleExerciseTap(Exercise exercise) async {
    final current = _addedExercises[exercise.id];
    final result = await showModalBottomSheet<_ExerciseConfigResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ExerciseConfigSheet(
        exercise: exercise,
        language: widget.language,
        initialConfig: current,
      ),
    );

    if (result == null || !mounted) return;

    if (result.action == _ExerciseConfigAction.remove) {
      HapticFeedback.lightImpact();
      widget.onRemoveExercise(exercise.id);
      setState(() {
        _addedExercises.remove(exercise.id);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr.exerciseRemoved),
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } else if (result.action == _ExerciseConfigAction.save) {
      HapticFeedback.lightImpact();
      widget.onSaveExercise(
        exercise,
        result.workingSets,
        result.warmupSets,
        result.repsMin,
        result.repsMax,
        result.restSeconds,
      );
      setState(() {
        _selectedBatchIds.remove(exercise.id);
        final existing = _addedExercises[exercise.id];
        _addedExercises[exercise.id] = RoutineExercise(
          id: existing?.id ?? 'temp_${exercise.id}',
          exerciseId: exercise.id,
          order: existing?.order ?? _addedExercises.length,
          warmupSets: result.warmupSets,
          workingSets: result.workingSets,
          targetReps: result.repsMax,
          targetRepsMin: result.repsMin,
          targetRepsMax: result.repsMax,
          restSeconds: result.restSeconds,
          notes: existing?.notes ?? '',
        );
      });
      if (mounted) {
        final isNew = current == null;
        final msg = isNew
            ? '${exercise.nameForLanguage(widget.language)} ${context.tr.exerciseAdded}'
            : '${exercise.nameForLanguage(widget.language)}: ${context.tr.exerciseUpdated}';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), duration: const Duration(seconds: 1)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppDecorations.tokens(context);
    final tr = context.tr;
    final queryTerms = _query
        .toLowerCase()
        .split(RegExp(r'[^a-záéíóúüñ0-9]+'))
        .where((term) => term.isNotEmpty && term != 'de' && term != 'con')
        .toList();

    final availableGroups = [
      for (final group in MuscleGroup.values)
        if (widget.exercises.any((e) => e.muscleGroup == group)) group,
    ];
    final availableEquipments =
        widget.exercises
            .map((e) => e.equipment.trim())
            .where((eq) => eq.isNotEmpty)
            .toSet()
            .toList()
          ..sort();

    final filtered = widget.exercises.where((exercise) {
      if (_selectedGroup != null && exercise.muscleGroup != _selectedGroup) {
        return false;
      }
      if (_selectedEquipment != null &&
          exercise.equipment.trim().toLowerCase() !=
              _selectedEquipment!.toLowerCase()) {
        return false;
      }
      if (queryTerms.isEmpty) return true;
      final text = [
        ...exercise.searchTermsForLanguage(widget.language),
        exercise.muscleGroup.label,
        exercise.equipment,
        ...exercise.primaryMuscles,
        ...exercise.secondaryMuscles,
      ].join(' ').toLowerCase();
      return queryTerms.every(text.contains);
    }).toList();

    final showBottomBar =
        _selectedBatchIds.isNotEmpty || _addedExercises.isNotEmpty;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: t.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(top: BorderSide(color: t.border, width: 1.0)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: t.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.sm,
                  0,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr.isEnglish ? 'Search exercise' : 'Buscar ejercicio',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: tr.isEnglish
                        ? 'e.g. bench press, squat, pulldown...'
                        : 'Ej: press banca, sentadilla, jalón...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                  ),
                  onChanged: (val) => setState(() => _query = val),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: 2,
                ),
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xs),
                      child: ChoiceChip(
                        label: Text(tr.allMusclesLabel),
                        selected: _selectedGroup == null,
                        onSelected: (_) =>
                            setState(() => _selectedGroup = null),
                      ),
                    ),
                    ...availableGroups.map(
                      (group) => Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.xs),
                        child: ChoiceChip(
                          label: Text(group.label),
                          selected: _selectedGroup == group,
                          onSelected: (_) =>
                              setState(() => _selectedGroup = group),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (availableEquipments.isNotEmpty) ...[
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: 2,
                  ),
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.xs),
                        child: FilterChip(
                          label: Text(tr.allEquipmentLabel),
                          selected: _selectedEquipment == null,
                          onSelected: (_) =>
                              setState(() => _selectedEquipment = null),
                        ),
                      ),
                      ...availableEquipments.map(
                        (equipment) => Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.xs),
                          child: FilterChip(
                            label: Text(equipment),
                            selected: _selectedEquipment == equipment,
                            onSelected: (selected) => setState(
                              () => _selectedEquipment = selected
                                  ? equipment
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: EmptyState(
                          title: tr.noResultsTitle,
                          message: tr.isEnglish
                              ? 'Try another muscle, equipment or search term.'
                              : 'Prueba otro grupo, equipamiento o nombre de ejercicio.',
                        ),
                      )
                    : ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final exercise = filtered[index];
                          final addedItem = _addedExercises[exercise.id];
                          final isBatchSelected = _selectedBatchIds.contains(
                            exercise.id,
                          );
                          return _ExercisePickerTile(
                            exercise: exercise,
                            language: widget.language,
                            addedItem: addedItem,
                            isBatchSelected: isBatchSelected,
                            onConfigure: () => _handleExerciseTap(exercise),
                            onToggleBatchSelect: () =>
                                _toggleBatchSelection(exercise),
                          );
                        },
                      ),
              ),
              // Barra inferior fija con contador de ejercicios seleccionados
              if (showBottomBar)
                Container(
                  key: const ValueKey('exercise_picker_bottom_bar'),
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    MediaQuery.of(context).viewInsets.bottom > 0
                        ? AppSpacing.sm
                        : (MediaQuery.of(context).padding.bottom +
                              AppSpacing.sm),
                  ),
                  decoration: BoxDecoration(
                    color: t.background,
                    border: Border(
                      top: BorderSide(color: t.border, width: 1.0),
                    ),
                  ),
                  child: _selectedBatchIds.isNotEmpty
                      ? SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            key: const ValueKey('batch_add_exercises_btn'),
                            onPressed: _commitBatchSelection,
                            icon: const Icon(Icons.add_rounded),
                            label: Text(
                              tr.addExercisesCount(_selectedBatchIds.length),
                            ),
                          ),
                        )
                      : Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: AppDecorations.limePill(
                                context,
                                radius: 999,
                              ),
                              child: Icon(
                                Icons.fitness_center_rounded,
                                size: 18,
                                color: AppDecorations.onLime(context),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                tr.exercisesAddedCount(_addedExercises.length),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: Text(tr.done),
                            ),
                          ],
                        ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ExercisePickerTile extends StatelessWidget {
  const _ExercisePickerTile({
    required this.exercise,
    required this.language,
    required this.onConfigure,
    required this.onToggleBatchSelect,
    this.addedItem,
    this.isBatchSelected = false,
  });

  final Exercise exercise;
  final String language;
  final VoidCallback onConfigure;
  final VoidCallback onToggleBatchSelect;
  final RoutineExercise? addedItem;
  final bool isBatchSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final t = AppDecorations.tokens(context);
    final isAdded = addedItem != null;
    final isHighlighted = isAdded || isBatchSelected;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: isBatchSelected
            ? t.limeFill.withValues(alpha: isDark ? 0.14 : 0.16)
            : t.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: isHighlighted
                  ? t.limeFill.withValues(alpha: isDark ? 0.6 : 0.9)
                  : t.border,
              width: 1.0,
            ),
          ),
          child: Stack(
            children: [
              InkWell(
                key: ValueKey('exercise_picker_tile_${exercise.id}'),
                onTap: onConfigure,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    isHighlighted ? 17 : 14,
                    12,
                    10,
                    12,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _ExerciseAvatar(exercise: exercise),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              exercise.nameForLanguage(language),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                height: 1.22,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${exercise.muscleGroup.label} · ${exercise.equipment}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 13,
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (isAdded)
                        InkWell(
                          onTap: onConfigure,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: AppDecorations.limePill(
                              context,
                              radius: 999,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_rounded,
                                  size: 15,
                                  color: AppDecorations.onLime(context),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${addedItem!.workingSets}×${addedItem!.targetRepsLabel}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: AppDecorations.onLime(context),
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        IconButton(
                          key: ValueKey('batch_select_${exercise.id}'),
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          onPressed: onToggleBatchSelect,
                          icon: Icon(
                            isBatchSelected
                                ? Icons.check_circle_rounded
                                : Icons.add_circle_outline_rounded,
                            color: isBatchSelected
                                ? AppDecorations.accentGreenInk(context)
                                : t.textSecondary,
                            size: 24,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: AnimatedContainer(
                    key: ValueKey('exercise_accent_bar_${exercise.id}'),
                    duration: const Duration(milliseconds: 160),
                    width: isHighlighted ? 5 : 0,
                    color: isHighlighted ? t.limeFill : Colors.transparent,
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

enum _ExerciseConfigAction { save, remove }

class _ExerciseConfigResult {
  const _ExerciseConfigResult({
    required this.action,
    this.workingSets = 3,
    this.warmupSets = 0,
    this.repsMin = 10,
    this.repsMax = 10,
    this.restSeconds = 90,
  });

  final _ExerciseConfigAction action;
  final int workingSets;
  final int warmupSets;
  final int repsMin;
  final int repsMax;
  final int restSeconds;
}

class _ExerciseConfigSheet extends StatefulWidget {
  const _ExerciseConfigSheet({
    required this.exercise,
    required this.language,
    this.initialConfig,
  });

  final Exercise exercise;
  final String language;
  final RoutineExercise? initialConfig;

  @override
  State<_ExerciseConfigSheet> createState() => _ExerciseConfigSheetState();
}

class _ExerciseConfigSheetState extends State<_ExerciseConfigSheet> {
  late int _sets;
  late int _warmupSets;
  late bool _isRange;
  late int _repsMin;
  late int _repsMax;
  late int _rest;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialConfig;
    _sets = (initial?.workingSets ?? 3).clamp(1, 12);
    _warmupSets = (initial?.warmupSets ?? 0).clamp(0, 6);
    _isRange = initial?.hasRepRange ?? false;
    _repsMin = (initial?.targetRepsMin ?? initial?.targetReps ?? 10).clamp(
      1,
      50,
    );
    _repsMax = (initial?.targetRepsMax ?? initial?.targetReps ?? 10).clamp(
      1,
      50,
    );
    if (_repsMin > _repsMax) {
      _repsMin = _repsMax;
    }
    _rest = (initial?.restSeconds ?? 90).clamp(0, 600);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isEditing = widget.initialConfig != null;
    final surfaceElevated = isDark
        ? AppColors.darkSurfaceElevated
        : AppColors.lightProgressTrack;
    final borderColor = AppDecorations.tokens(context).border;

    return Container(
      decoration: BoxDecoration(
        color: AppDecorations.tokens(context).surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: borderColor, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle superior
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: borderColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Cabecera: Avatar, Nombre y grupo muscular + Cerrar
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ExerciseAvatar(exercise: widget.exercise),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.exercise.nameForLanguage(widget.language),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.exercise.muscleGroup.label} · ${widget.exercise.equipment}',
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // ── Selector de Series ──
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: surfaceElevated,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr.sets,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '1 – 12 series',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: _sets > 1
                          ? () {
                              HapticFeedback.selectionClick();
                              setState(() => _sets--);
                            }
                          : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    SizedBox(
                      width: 56,
                      child: Center(
                        child: Text(
                          '$_sets',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: _sets < 12
                          ? () {
                              HapticFeedback.selectionClick();
                              setState(() => _sets++);
                            }
                          : null,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // ── Selector de Series de calentamiento ──
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: surfaceElevated,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr.warmupSetsLabel,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            context.tr.warmupSetsHint,
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: _warmupSets > 0
                          ? () {
                              HapticFeedback.selectionClick();
                              setState(() => _warmupSets--);
                            }
                          : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    SizedBox(
                      width: 56,
                      child: Center(
                        child: Text(
                          '$_warmupSets',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: _warmupSets < 6
                          ? () {
                              HapticFeedback.selectionClick();
                              setState(() => _warmupSets++);
                            }
                          : null,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // ── Selector de Repeticiones (Fijo o Rango Mín–Máx) ──
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: surfaceElevated,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.tr.reps,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        SegmentedButton<bool>(
                          showSelectedIcon: false,
                          style: const ButtonStyle(
                            visualDensity: VisualDensity.compact,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          segments: [
                            ButtonSegment(
                              value: false,
                              label: Text(context.tr.fixedRepsLabel),
                            ),
                            ButtonSegment(
                              value: true,
                              label: Text(context.tr.rangeRepsLabel),
                            ),
                          ],
                          selected: {_isRange},
                          onSelectionChanged: (selection) {
                            final nextRange = selection.first;
                            HapticFeedback.selectionClick();
                            setState(() {
                              _isRange = nextRange;
                              if (nextRange) {
                                _repsMin = max(1, _repsMax - 2);
                              } else {
                                _repsMin = _repsMax;
                              }
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (!_isRange) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Repeticiones por serie',
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          IconButton.filledTonal(
                            onPressed: _repsMax > 1
                                ? () {
                                    HapticFeedback.selectionClick();
                                    setState(() {
                                      _repsMax--;
                                      _repsMin = _repsMax;
                                    });
                                  }
                                : null,
                            icon: const Icon(Icons.remove_rounded),
                          ),
                          SizedBox(
                            width: 56,
                            child: Center(
                              child: Text(
                                '$_repsMax',
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          IconButton.filledTonal(
                            onPressed: _repsMax < 50
                                ? () {
                                    HapticFeedback.selectionClick();
                                    setState(() {
                                      _repsMax++;
                                      _repsMin = _repsMax;
                                    });
                                  }
                                : null,
                            icon: const Icon(Icons.add_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          for (final chipVal in [8, 10, 12, 15]) ...[
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                child: ChoiceChip(
                                  showCheckmark: false,
                                  label: Center(
                                    child: Text(
                                      '$chipVal',
                                      style: TextStyle(
                                        fontWeight: _repsMax == chipVal
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        fontSize: 13,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                  selected: _repsMax == chipVal,
                                  onSelected: (_) {
                                    HapticFeedback.selectionClick();
                                    setState(() {
                                      _repsMin = chipVal;
                                      _repsMax = chipVal;
                                    });
                                  },
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: _CompactStepper(
                              label: context.tr.minRepsLabel,
                              value: _repsMin,
                              onDecrease: _repsMin > 1
                                  ? () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _repsMin--);
                                    }
                                  : null,
                              onIncrease: _repsMin < _repsMax
                                  ? () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _repsMin++);
                                    }
                                  : null,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: _CompactStepper(
                              label: context.tr.maxRepsLabel,
                              value: _repsMax,
                              onDecrease: _repsMax > _repsMin
                                  ? () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _repsMax--);
                                    }
                                  : null,
                              onIncrease: _repsMax < 50
                                  ? () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _repsMax++);
                                    }
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          for (final pair in const [
                            (6, 8),
                            (8, 12),
                            (10, 15),
                          ]) ...[
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                child: ChoiceChip(
                                  showCheckmark: false,
                                  label: Center(
                                    child: Text(
                                      '${pair.$1}-${pair.$2}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight:
                                            _repsMin == pair.$1 &&
                                                _repsMax == pair.$2
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                  selected:
                                      _repsMin == pair.$1 &&
                                      _repsMax == pair.$2,
                                  onSelected: (_) {
                                    HapticFeedback.selectionClick();
                                    setState(() {
                                      _repsMin = pair.$1;
                                      _repsMax = pair.$2;
                                    });
                                  },
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // ── Selector de Descanso ──
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: surfaceElevated,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.tr.restTime,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 32),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                              ),
                              onPressed: _rest >= 15
                                  ? () {
                                      HapticFeedback.selectionClick();
                                      setState(
                                        () => _rest = max(0, _rest - 15),
                                      );
                                    }
                                  : null,
                              child: const Text(
                                '-15s',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              child: Text(
                                _formatRest(_rest),
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: AppDecorations.accentInk(context),
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 32),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                              ),
                              onPressed: _rest <= 585
                                  ? () {
                                      HapticFeedback.selectionClick();
                                      setState(
                                        () => _rest = min(600, _rest + 15),
                                      );
                                    }
                                  : null,
                              child: const Text(
                                '+15s',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final preset in const [
                          (60, '60s'),
                          (90, '90s'),
                          (120, '2m'),
                          (150, '2m 30s'),
                          (180, '3m'),
                        ])
                          ChoiceChip(
                            showCheckmark: false,
                            label: Text(
                              preset.$2,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: _rest == preset.$1
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                            selected: _rest == preset.$1,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setState(() => _rest = preset.$1);
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // ── Botón Principal ──
              FilledButton(
                onPressed: () {
                  Navigator.of(context).pop(
                    _ExerciseConfigResult(
                      action: _ExerciseConfigAction.save,
                      workingSets: _sets,
                      warmupSets: _warmupSets,
                      repsMin: _isRange ? _repsMin : _repsMax,
                      repsMax: _repsMax,
                      restSeconds: _rest,
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
                child: Text(
                  isEditing
                      ? context.tr.updateInRoutine
                      : context.tr.addToRoutine,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),

              // Botón Quitar de la rutina (si estaba añadido)
              if (isEditing) ...[
                const SizedBox(height: AppSpacing.xs),
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop(
                      const _ExerciseConfigResult(
                        action: _ExerciseConfigAction.remove,
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error,
                    size: 20,
                  ),
                  label: Text(
                    context.tr.removeFromRoutine,
                    style: const TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactStepper extends StatelessWidget {
  const _CompactStepper({
    required this.label,
    required this.value,
    required this.onDecrease,
    required this.onIncrease,
  });

  final String label;
  final int value;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: AppDecorations.subtleBox(
        context,
        color: theme.colorScheme.surface,
        radius: 12,
      ),
      child: Column(
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: onDecrease,
                icon: const Icon(Icons.remove_rounded, size: 18),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  '$value',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: onIncrease,
                icon: const Icon(Icons.add_rounded, size: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoutineEditorItem extends StatelessWidget {
  const _RoutineEditorItem({
    super.key,
    required this.item,
    required this.exercise,
    required this.language,
    required this.onRemove,
    required this.onChanged,
  });

  final RoutineExercise item;
  final Exercise? exercise;
  final String language;
  final VoidCallback onRemove;
  final ValueChanged<RoutineExercise> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: _premiumCardDecoration(context),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (exercise != null) _ExerciseAvatar(exercise: exercise!),
                if (exercise != null) const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    exercise?.nameForLanguage(language) ?? 'Ejercicio',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  onPressed: onRemove,
                  icon: Icon(
                    Icons.delete_outline,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            _RoutineStepper(
              label: 'Calentamiento',
              value: item.warmupSets,
              onChanged: (value) => onChanged(item.copyWith(warmupSets: value)),
            ),
            _RoutineStepper(
              label: 'Efectivas',
              value: item.workingSets,
              onChanged: (value) =>
                  onChanged(item.copyWith(workingSets: value)),
            ),
            _RepTargetEditor(item: item, onChanged: onChanged),
            _RoutineStepper(
              label: 'Descanso',
              value: item.restSeconds,
              displayValue: _formatRest(item.restSeconds),
              step: 15,
              min: 30,
              onChanged: (value) =>
                  onChanged(item.copyWith(restSeconds: value)),
            ),
          ],
        ),
      ),
    );
  }
}

class _RepTargetEditor extends StatelessWidget {
  const _RepTargetEditor({required this.item, required this.onChanged});

  final RoutineExercise item;
  final ValueChanged<RoutineExercise> onChanged;

  @override
  Widget build(BuildContext context) {
    final rangeMode = item.hasRepRange;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(child: Text('Repeticiones')),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                segments: const [
                  ButtonSegment(value: false, label: Text('Fijo')),
                  ButtonSegment(value: true, label: Text('Rango')),
                ],
                selected: {rangeMode},
                onSelectionChanged: (selection) {
                  final nextRange = selection.first;
                  if (nextRange) {
                    final maxReps = max(item.targetRepsMax, item.targetReps);
                    final minReps = max(1, maxReps - 2);
                    onChanged(
                      item.copyWith(
                        targetReps: maxReps,
                        targetRepsMin: minReps,
                        targetRepsMax: maxReps,
                      ),
                    );
                  } else {
                    onChanged(
                      item.copyWith(
                        targetReps: item.targetRepsMax,
                        targetRepsMin: item.targetRepsMax,
                        targetRepsMax: item.targetRepsMax,
                      ),
                    );
                  }
                },
              ),
            ],
          ),
          if (rangeMode) ...[
            _RoutineStepper(
              label: 'Mínimo',
              value: item.targetRepsMin,
              min: 1,
              onChanged: (value) {
                final nextMin = min(value, item.targetRepsMax);
                onChanged(item.copyWith(targetRepsMin: nextMin));
              },
            ),
            _RoutineStepper(
              label: 'Máximo',
              value: item.targetRepsMax,
              min: item.targetRepsMin,
              onChanged: (value) {
                final nextMax = max(value, item.targetRepsMin);
                onChanged(
                  item.copyWith(targetReps: nextMax, targetRepsMax: nextMax),
                );
              },
            ),
          ] else
            _RoutineStepper(
              label: 'Número fijo',
              value: item.targetRepsMax,
              min: 1,
              onChanged: (value) => onChanged(
                item.copyWith(
                  targetReps: value,
                  targetRepsMin: value,
                  targetRepsMax: value,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RoutineStepper extends StatelessWidget {
  const _RoutineStepper({
    required this.label,
    required this.value,
    required this.onChanged,
    this.displayValue,
    this.step = 1,
    this.min = 0,
  });

  final String label;
  final int value;
  final String? displayValue;
  final int step;
  final int min;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        IconButton(
          onPressed: value <= min ? null : () => onChanged(value - step),
          icon: const Icon(Icons.remove_circle_outline),
        ),
        SizedBox(
          width: displayValue == null ? 58 : 92,
          child: Center(
            child: Text(
              displayValue ?? '$value',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ),
        IconButton(
          onPressed: () => onChanged(value + step),
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}

class _PremiumSearchField extends StatelessWidget {
  const _PremiumSearchField({
    required this.controller,
    required this.hintText,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppDecorations.subtleBox(
        context,
        color: Theme.of(context).colorScheme.surface,
        radius: 14,
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: hintText,
          prefixIcon: const Icon(Icons.search),
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 15,
          ),
        ),
      ),
    );
  }
}

class _ExerciseAvatar extends StatelessWidget {
  const _ExerciseAvatar({required this.exercise, this.size = 46});

  final Exercise exercise;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExerciseMediaImage(
      exercise: exercise,
      width: size,
      height: size,
      borderRadius: size * 0.32,
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: AppDecorations.subtleBox(
        context,
        color: AppDecorations.progressTrack(context),
        radius: 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoutineSkeletonList extends StatelessWidget {
  const _RoutineSkeletonList();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < 4; index++)
          Container(
            height: 92,
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            decoration: AppDecorations.subtleBox(
              context,
              color: AppDecorations.progressTrack(context),
              radius: 18,
            ),
          ),
      ],
    );
  }
}

class _BackArrow extends StatelessWidget {
  const _BackArrow({required this.fallback});

  final String fallback;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        final router = GoRouter.maybeOf(context);
        if (router != null) {
          if (router.canPop()) {
            router.pop();
          } else {
            router.go(fallback);
          }
          return;
        }
        Navigator.of(context).maybePop();
      },
    );
  }
}

BoxDecoration _premiumCardDecoration(BuildContext context) {
  return AppDecorations.primaryCard(context);
}

String _formatRest(int seconds) {
  if (seconds < 90) {
    return '${seconds}s';
  }
  final minutes = seconds ~/ 60;
  final restSeconds = seconds % 60;
  if (restSeconds == 0) {
    return '$minutes min';
  }
  return '$minutes min ${restSeconds}s';
}
