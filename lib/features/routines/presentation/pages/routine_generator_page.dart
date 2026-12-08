import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/app_number_format.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';
import '../../domain/routine_generator.dart';

class RoutineGeneratorPage extends ConsumerStatefulWidget {
  const RoutineGeneratorPage({super.key});

  @override
  ConsumerState<RoutineGeneratorPage> createState() =>
      _RoutineGeneratorPageState();
}

class _RoutineGeneratorPageState extends ConsumerState<RoutineGeneratorPage> {
  static const List<int> _dayOptions = [2, 3, 4, 5, 6];
  static const List<int> _minuteOptions = [30, 45, 60, 75, 90];

  final _uuid = const Uuid();
  late int _daysPerWeek;
  late int _sessionMinutes;
  late TrainingLevel _level;
  late TrainingExperience _experience;
  late FitnessGoal _goal;
  late Set<RoutineEquipmentOption> _equipment;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(trazofitControllerProvider).profile;
    final rawDays = profile?.trainingDaysPerWeek ?? 2;
    _daysPerWeek = rawDays.clamp(2, 6);
    _sessionMinutes = 60;
    _level = profile?.level ?? TrainingLevel.intermediate;
    _experience = switch (_level) {
      TrainingLevel.beginner => TrainingExperience.lessThan6Months,
      TrainingLevel.intermediate => TrainingExperience.sixTo24Months,
      TrainingLevel.advanced => TrainingExperience.moreThan2Years,
    };
    _goal = profile?.goal ?? FitnessGoal.recomposition;
    _equipment = {
      RoutineEquipmentOption.bodyweight,
      RoutineEquipmentOption.dumbbells,
      RoutineEquipmentOption.barbell,
      RoutineEquipmentOption.machinesAndCables,
    };
  }

  void _toggleEquipment(RoutineEquipmentOption option) {
    setState(() {
      final next = {..._equipment};
      if (next.contains(option)) {
        if (next.length > 1) {
          next.remove(option);
        }
      } else {
        next.add(option);
      }
      _equipment = next;
    });
  }

  String _experienceLabel(AppTranslations tr, TrainingExperience exp) {
    return switch (exp) {
      TrainingExperience.lessThan6Months => tr.generatorExpLt6m,
      TrainingExperience.sixTo24Months => tr.generatorExp6to24m,
      TrainingExperience.moreThan2Years => tr.generatorExpGt2y,
    };
  }

  String _equipmentLabel(AppTranslations tr, RoutineEquipmentOption option) {
    return switch (option) {
      RoutineEquipmentOption.bodyweight => tr.generatorEquipBodyweight,
      RoutineEquipmentOption.dumbbells => tr.generatorEquipDumbbells,
      RoutineEquipmentOption.barbell => tr.generatorEquipBarbell,
      RoutineEquipmentOption.machinesAndCables => tr.generatorEquipMachines,
      RoutineEquipmentOption.bandsAndKettlebells => tr.generatorEquipBandsKb,
    };
  }

  Future<void> _savePlans(List<GeneratedRoutinePlan> plans) async {
    if (_saving || plans.isEmpty) return;
    setState(() => _saving = true);
    final saved = await ref
        .read(trazofitControllerProvider.notifier)
        .saveGeneratedRoutines(plans.map((p) => p.routine).toList());
    if (!mounted) return;
    final tr = context.tr;
    setState(() => _saving = false);
    if (GoRouter.maybeOf(context)?.canPop() ?? false) {
      context.pop();
    } else {
      Navigator.of(context).maybePop();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr.generatorSavedBanner(saved.length))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tr = ref.watch(appTranslationsProvider);
    final state = ref.watch(trazofitControllerProvider);
    final language =
        state.profile?.exerciseLanguage.code ?? state.deviceLanguage.code;

    final config = RoutineGeneratorConfig(
      daysPerWeek: _daysPerWeek,
      sessionMinutes: _sessionMinutes,
      level: _level,
      experience: _experience,
      equipment: _equipment,
      goal: _goal,
    );
    var counter = 0;
    final previewPlans = RoutineGenerator.generate(
      config: config,
      exercises: state.exercises,
      generateId: () => 'gen_${++counter}_${_uuid.v4()}',
      isEnglish: tr.isEnglish,
    );

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: Text(tr.generatorTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            120,
          ),
          children: [
            AppSectionHeader(
              title: tr.generatorTitle,
              subtitle: tr.generatorSubtitle,
            ),
            const SizedBox(height: AppSpacing.lg),

            // 1. Días por semana
            _GeneratorCardSection(
              title: tr.generatorDaysLabel,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _dayOptions.map((days) {
                  final selected = days == _daysPerWeek;
                  return ChoiceChip(
                    key: ValueKey('gen_days_$days'),
                    label: Text(
                      tr.trainingDaysValue(days),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: selected
                            ? theme.colorScheme.onPrimary
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    selected: selected,
                    selectedColor: theme.colorScheme.primary,
                    checkmarkColor: theme.colorScheme.onPrimary,
                    onSelected: (_) => setState(() => _daysPerWeek = days),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // 2. Tiempo disponible por sesión
            _GeneratorCardSection(
              title: tr.generatorSessionTimeLabel,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _minuteOptions.map((minutes) {
                  final selected = minutes == _sessionMinutes;
                  return ChoiceChip(
                    key: ValueKey('gen_minutes_$minutes'),
                    label: Text(
                      tr.generatorMinutesOption(minutes),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: selected
                            ? theme.colorScheme.onPrimary
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    selected: selected,
                    selectedColor: theme.colorScheme.primary,
                    checkmarkColor: theme.colorScheme.onPrimary,
                    onSelected: (_) => setState(() => _sessionMinutes = minutes),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // 3. Nivel y experiencia
            _GeneratorCardSection(
              title: '${tr.level} · ${tr.generatorExperienceLabel}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: TrainingLevel.values.map((lvl) {
                      final selected = lvl == _level;
                      return ChoiceChip(
                        key: ValueKey('gen_level_${lvl.name}'),
                        label: Text(
                          tr.trainingLevelName(lvl),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: selected
                                ? theme.colorScheme.onPrimary
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                        selected: selected,
                        selectedColor: theme.colorScheme.primary,
                        checkmarkColor: theme.colorScheme.onPrimary,
                        onSelected: (_) => setState(() => _level = lvl),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: TrainingExperience.values.map((exp) {
                      final selected = exp == _experience;
                      return ChoiceChip(
                        key: ValueKey('gen_exp_${exp.name}'),
                        label: Text(
                          _experienceLabel(tr, exp),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? theme.colorScheme.onPrimary
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                        selected: selected,
                        selectedColor: theme.colorScheme.primary,
                        checkmarkColor: theme.colorScheme.onPrimary,
                        onSelected: (_) => setState(() => _experience = exp),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // 4. Equipamiento disponible
            _GeneratorCardSection(
              title: tr.generatorEquipmentLabel,
              trailing: Wrap(
                spacing: 6,
                children: [
                  ActionChip(
                    key: const ValueKey('gen_preset_full_gym'),
                    label: Text(tr.generatorPresetFullGym),
                    onPressed: () {
                      setState(() {
                        _equipment = {
                          RoutineEquipmentOption.bodyweight,
                          RoutineEquipmentOption.dumbbells,
                          RoutineEquipmentOption.barbell,
                          RoutineEquipmentOption.machinesAndCables,
                          RoutineEquipmentOption.bandsAndKettlebells,
                        };
                      });
                    },
                  ),
                  ActionChip(
                    key: const ValueKey('gen_preset_home'),
                    label: Text(tr.generatorPresetHome),
                    onPressed: () {
                      setState(() {
                        _equipment = {
                          RoutineEquipmentOption.bodyweight,
                          RoutineEquipmentOption.dumbbells,
                          RoutineEquipmentOption.bandsAndKettlebells,
                        };
                      });
                    },
                  ),
                ],
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: RoutineEquipmentOption.values.map((eq) {
                  final selected = _equipment.contains(eq);
                  return FilterChip(
                    key: ValueKey('gen_equip_${eq.name}'),
                    label: Text(
                      _equipmentLabel(tr, eq),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? theme.colorScheme.onPrimary
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    selected: selected,
                    selectedColor: theme.colorScheme.primary,
                    checkmarkColor: theme.colorScheme.onPrimary,
                    onSelected: (_) => _toggleEquipment(eq),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 5. Vista previa editable
            Text(
              tr.generatorPreviewHeader,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ...List.generate(previewPlans.length, (index) {
              final plan = previewPlans[index];
              final routine = plan.routine;
              return Container(
                key: ValueKey('gen_preview_card_$index'),
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: AppDecorations.primaryCard(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: AppDecorations.limePill(
                            context,
                            radius: 10,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: AppDecorations.onLime(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                routine.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                tr.generatorRoutineSummary(
                                  routine.exercises.length,
                                  routine.totalSets,
                                  plan.estimatedMinutes,
                                ),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    ...routine.exercises.map((item) {
                      final exercise = state.exercises
                          .where((e) => e.id == item.exerciseId)
                          .firstOrNull;
                      final name =
                          exercise?.nameForLanguage(language) ??
                          item.exerciseId;
                      final repLabel = item.targetRepsMin == item.targetRepsMax
                          ? formatGroupedInt(
                              item.targetRepsMax,
                              isEnglish: tr.isEnglish,
                            )
                          : '${item.targetRepsMin}–${item.targetRepsMax}';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${item.workingSets} × $repLabel',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.primary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              );
            }),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const ValueKey('gen_save_routines_btn'),
                onPressed: _saving || previewPlans.isEmpty
                    ? null
                    : () => _savePlans(previewPlans),
                icon: const Icon(Icons.check_rounded),
                label: Text(tr.generatorSaveRoutinesAction),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GeneratorCardSection extends StatelessWidget {
  const _GeneratorCardSection({
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppDecorations.primaryCard(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(height: 6),
            trailing!,
          ],
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );
  }
}
