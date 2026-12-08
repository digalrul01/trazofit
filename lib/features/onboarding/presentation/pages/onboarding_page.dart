import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/app_number_format.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../core/nutrition/nutrition_recommendations.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  static const int _totalSteps = 4;

  final _name = TextEditingController();
  final _age = TextEditingController(text: '28');
  final _height = TextEditingController(text: '175');
  final _weight = TextEditingController(text: '75');
  final _trainingTime = TextEditingController(text: '18:30');

  final _caloriesCtrl = TextEditingController();
  final _proteinCtrl = TextEditingController();
  final _carbsCtrl = TextEditingController();
  final _fatCtrl = TextEditingController();
  final _waterCtrl = TextEditingController();

  int _step = 0;
  Sex _sex = Sex.other;
  FitnessGoal _goal = FitnessGoal.fatLoss;
  GoalPace _goalPace = GoalPace.moderate;
  TrainingLevel _level = TrainingLevel.intermediate;
  ActivityLevel _activityLevel = ActivityLevel.moderate;
  int _days = 4;

  bool _editedGoals = false;
  bool _saving = false;
  NutritionAudit? _latestAudit;
  NutritionGoal? _confirmedGoal;

  @override
  void initState() {
    super.initState();
    final state = ref.read(trazofitControllerProvider);
    final profile = state.profile;
    final unit = state.weightUnit;
    final isEnglish = state.deviceLanguage == ExerciseCatalogLanguage.english;

    final rawName = profile?.displayName.trim() ?? '';
    _name.text = rawName.isNotEmpty
        ? rawName
        : (isEnglish ? 'Athlete' : 'Atleta');

    if (profile != null) {
      _sex = profile.sex;
      _age.text = '${profile.age.clamp(13, 100)}';
      _height.text = formatCompactLocaleNumber(
        profile.heightCm.clamp(100, 250),
        decimals: 0,
        isEnglish: isEnglish,
      );
      _goal = profile.goal;
      _goalPace = profile.goalPace;
      _level = profile.level;
      _activityLevel = profile.activityLevel;
      _days = profile.trainingDaysPerWeek.clamp(0, 7);
      _trainingTime.text = profile.trainingTime.trim().isNotEmpty
          ? profile.trainingTime.trim()
          : '18:30';
    }

    final initialKg = (profile != null && profile.weightKg > 0)
        ? profile.weightKg
        : 75.0;
    final displayWeight = unit.fromKg(initialKg);
    _weight.text = formatCompactLocaleNumber(
      displayWeight,
      decimals: displayWeight % 1 == 0 ? 0 : 1,
      isEnglish: isEnglish,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    _trainingTime.dispose();
    _caloriesCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    _waterCtrl.dispose();
    super.dispose();
  }

  double _parsedWeightKg(WeightUnit unit) {
    final parsed = double.tryParse(_weight.text.trim().replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) return 75.0;
    return unit.toKg(parsed).clamp(25.0, 350.0);
  }

  int _parsedAge() {
    return (int.tryParse(_age.text.trim()) ?? 28).clamp(13, 100);
  }

  double _parsedHeightCm() {
    final parsed = double.tryParse(_height.text.trim().replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) return 175.0;
    return parsed.clamp(100.0, 250.0);
  }

  UserProfile _draftProfile(AppState appState) {
    final current = appState.profile;
    final name = _name.text.trim().isEmpty ? 'Atleta' : _name.text.trim();
    final time = _trainingTime.text.trim().isEmpty
        ? '18:30'
        : _trainingTime.text.trim();
    return UserProfile(
      id: current?.id ?? 'onboarding_draft',
      email: current?.email ?? 'local@trazofit.app',
      displayName: name,
      username: current?.username ?? 'atleta',
      bio: current?.bio ?? '',
      photoUrl: current?.photoUrl ?? '',
      sex: _sex,
      age: _parsedAge(),
      heightCm: _parsedHeightCm(),
      weightKg: _parsedWeightKg(appState.weightUnit),
      goal: _goal,
      goalPace: _goalPace,
      level: _level,
      activityLevel: _activityLevel,
      trainingDaysPerWeek: _days,
      trainingTime: time,
      isPrivate: current?.isPrivate ?? true,
      onboardingCompleted: false,
      exerciseLanguage: current?.exerciseLanguage ?? appState.deviceLanguage,
      weightUnit: appState.weightUnit,
      distanceUnit: appState.distanceUnit,
    );
  }

  void _syncCalculatedGoalFields({bool force = false}) {
    final appState = ref.read(trazofitControllerProvider);
    final draft = _draftProfile(appState);
    final calculated = NutritionRecommendations.calculate(draft);
    _latestAudit = calculated.audit;
    if (!_editedGoals || force) {
      final isEnglish = ref.read(appTranslationsProvider).isEnglish;
      _caloriesCtrl.text = '${calculated.calories}';
      _proteinCtrl.text = '${calculated.proteinG}';
      _carbsCtrl.text = '${calculated.carbsG}';
      _fatCtrl.text = '${calculated.fatG}';
      _waterCtrl.text = formatCompactLocaleNumber(
        calculated.waterMl / 1000.0,
        decimals: 1,
        isEnglish: isEnglish,
      );
      if (force) {
        _editedGoals = false;
      }
      _confirmedGoal = calculated;
    }
  }

  NutritionGoal _buildConfirmedGoalFromFields() {
    final appState = ref.read(trazofitControllerProvider);
    final calculated = NutritionRecommendations.calculate(_draftProfile(appState));
    final parsedWaterLiters = double.tryParse(
      _waterCtrl.text.trim().replaceAll(',', '.'),
    );
    final waterMl = parsedWaterLiters != null
        ? (parsedWaterLiters * 1000).round().clamp(500, 12000)
        : calculated.waterMl;

    return NutritionGoal(
      calories: (int.tryParse(_caloriesCtrl.text.trim()) ?? calculated.calories)
          .clamp(800, 20000),
      proteinG: (int.tryParse(_proteinCtrl.text.trim()) ?? calculated.proteinG)
          .clamp(20, 2000),
      carbsG: (int.tryParse(_carbsCtrl.text.trim()) ?? calculated.carbsG).clamp(
        0,
        2000,
      ),
      fatG: (int.tryParse(_fatCtrl.text.trim()) ?? calculated.fatG).clamp(
        10,
        2000,
      ),
      waterMl: waterMl,
      isCustom: _editedGoals,
      audit: calculated.audit,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tr = context.tr;
    final appState = ref.watch(trazofitControllerProvider);

    final Widget stepContent = switch (_step) {
      0 => _basicStep(context, appState, tr),
      1 => _goalStep(context, tr),
      2 => _macrosStep(context, appState, tr),
      _ => _finishStep(context, appState, tr),
    };

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const TrazoFitWordmark(fontSize: 18),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: AppDecorations.subtleBox(
                          context,
                          radius: AppRadius.pill,
                        ),
                        child: Text(
                          tr.onboardingStepCounter(_step + 1, _totalSteps),
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: LinearProgressIndicator(
                      value: (_step + 1) / _totalSteps,
                      minHeight: 6,
                      backgroundColor: theme.colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: stepContent,
                  ),
                ),
              ),
            ),
            if (_step < 3)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Row(
                      children: [
                        if (_step > 0) ...[
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _saving
                                  ? null
                                  : () => setState(() => _step--),
                              child: Text(tr.backAction),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                        ],
                        Expanded(
                          flex: 2,
                          child: FilledButton(
                            key: ValueKey('onboarding_next_btn_$_step'),
                            onPressed: _saving ? null : _next,
                            child: Text(
                              _step == 2 ? tr.confirmPlanAction : tr.nextAction,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _basicStep(
    BuildContext context,
    AppState appState,
    AppTranslations tr,
  ) {
    final controller = ref.read(trazofitControllerProvider.notifier);
    final weightUnit = appState.weightUnit;
    final distanceUnit = appState.distanceUnit;
    final isEnglish = tr.isEnglish;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PepeHeroBanner(
          assetPath: 'assets/images/Pepe_pesa.png',
          title: tr.personalizeTitle,
          subtitle: tr.onboardingBasicSubtitle,
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          key: const ValueKey('onboarding_units_selector'),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: AppDecorations.primaryCard(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr.preferredUnitsTitle,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              UnitsSegmentedSelector(
                compact: true,
                weightUnit: weightUnit,
                onWeightUnitChanged: (nextUnit) {
                  if (nextUnit != weightUnit) {
                    final parsed = double.tryParse(
                      _weight.text.replaceAll(',', '.'),
                    );
                    if (parsed != null && parsed > 0) {
                      final canonicalKg = weightUnit.toKg(parsed);
                      final converted = nextUnit.fromKg(canonicalKg);
                      _weight.text = formatCompactLocaleNumber(
                        converted,
                        decimals: 1,
                        isEnglish: isEnglish,
                      );
                    }
                    controller.setWeightUnit(nextUnit);
                  }
                },
                distanceUnit: distanceUnit,
                onDistanceUnitChanged: controller.setDistanceUnit,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(controller: _name, label: tr.visibleNameLabel),
        const SizedBox(height: AppSpacing.md),
        Text(tr.genderLabel, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: Sex.values.map((sex) {
            final selected = sex == _sex;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: sex == Sex.other ? 0 : 8),
                child: _ChoicePillCard(
                  key: ValueKey('onboarding_sex_${sex.name}'),
                  label: tr.sexName(sex),
                  selected: selected,
                  onTap: () => setState(() => _sex = sex),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                key: const ValueKey('onboarding_age_field'),
                controller: _age,
                label: tr.ageLabel,
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: AppTextField(
                key: const ValueKey('onboarding_height_field'),
                controller: _height,
                label: tr.heightCmLabel,
                keyboardType: TextInputType.number,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          key: const ValueKey('onboarding_weight_field'),
          controller: _weight,
          label: tr.weightFieldLabel(weightUnit),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
      ],
    );
  }

  Widget _goalStep(BuildContext context, AppTranslations tr) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          title: tr.onboardingGoalTitle,
          subtitle: tr.onboardingGoalSubtitle,
        ),
        const SizedBox(height: AppSpacing.md),
        ...FitnessGoal.values.map((goal) {
          final selected = goal == _goal;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: ValueKey('onboarding_goal_${goal.name}'),
                borderRadius: BorderRadius.circular(AppRadius.card),
                onTap: () => setState(() => _goal = goal),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: selected
                      ? BoxDecoration(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.06,
                          ),
                          borderRadius: BorderRadius.circular(AppRadius.card),
                          border: Border.all(
                            color: theme.colorScheme.primary,
                            width: 1.5,
                          ),
                        )
                      : AppDecorations.primaryCard(context),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr.fitnessGoalName(goal),
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              tr.fitnessGoalGuidance(goal),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: selected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
        if (_goal != FitnessGoal.maintenance) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(tr.goalPaceLabel, style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: GoalPace.values.map((pace) {
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: pace == GoalPace.aggressive ? 0 : 8,
                  ),
                  child: _ChoicePillCard(
                    key: ValueKey('onboarding_pace_${pace.name}'),
                    label: tr.goalPaceName(pace),
                    selected: _goalPace == pace,
                    onTap: () => setState(() => _goalPace = pace),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(
          tr.trainingDaysPerWeekValue(_days),
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(8, (day) {
            final selected = _days == day;
            return ChoiceChip(
              key: ValueKey('onboarding_days_$day'),
              label: Text('$day'),
              selected: selected,
              onSelected: (_) => setState(() => _days = day),
            );
          }),
        ),
        const SizedBox(height: AppSpacing.lg),
        DropdownButtonFormField<TrainingLevel>(
          initialValue: _level,
          decoration: InputDecoration(labelText: tr.level),
          items: TrainingLevel.values
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(tr.trainingLevelName(item)),
                ),
              )
              .toList(),
          onChanged: (value) => setState(() => _level = value ?? _level),
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<ActivityLevel>(
          initialValue: _activityLevel,
          decoration: InputDecoration(labelText: tr.dailyActivityOutOfGymLabel),
          items: ActivityLevel.values
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(tr.activityLevelName(item)),
                ),
              )
              .toList(),
          onChanged: (value) =>
              setState(() => _activityLevel = value ?? _activityLevel),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _trainingTime,
          label: tr.usualTrainingTimeLabel,
          keyboardType: TextInputType.datetime,
        ),
      ],
    );
  }

  Widget _macrosStep(
    BuildContext context,
    AppState appState,
    AppTranslations tr,
  ) {
    final theme = Theme.of(context);
    final audit =
        _latestAudit ?? NutritionRecommendations.calculate(_draftProfile(appState)).audit!;
    final isEnglish = tr.isEnglish;
    final pct = (audit.calorieAdjustmentPct * 100).round();
    final adjustmentLabel = pct == 0 ? '0%' : (pct > 0 ? '+$pct%' : '$pct%');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          title: tr.onboardingMacrosTitle,
          subtitle: tr.onboardingMacrosSubtitle,
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          key: const ValueKey('onboarding_macro_audit_card'),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: AppDecorations.primaryCard(context),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: AppDecorations.limePill(context, radius: 12),
                alignment: Alignment.center,
                child: Icon(
                  Icons.calculate_outlined,
                  color: AppDecorations.onLime(context),
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  tr.onboardingFormulaSummary(
                    formatGroupedInt(audit.bmr.round(), isEnglish: isEnglish),
                    formatGroupedInt(audit.tdee.round(), isEnglish: isEnglish),
                    adjustmentLabel,
                    formatLocaleDecimal(
                      audit.proteinMultiplierGPerKg,
                      decimals: 1,
                      isEnglish: isEnglish,
                    ),
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                key: const ValueKey('onboarding_calories_field'),
                controller: _caloriesCtrl,
                label: tr.targetCalories,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() => _editedGoals = true),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: AppTextField(
                key: const ValueKey('onboarding_protein_field'),
                controller: _proteinCtrl,
                label: '${tr.targetProtein} (g)',
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() => _editedGoals = true),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                key: const ValueKey('onboarding_carbs_field'),
                controller: _carbsCtrl,
                label: '${tr.targetCarbs} (g)',
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() => _editedGoals = true),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: AppTextField(
                key: const ValueKey('onboarding_fat_field'),
                controller: _fatCtrl,
                label: '${tr.targetFats} (g)',
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() => _editedGoals = true),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          key: const ValueKey('onboarding_water_field'),
          controller: _waterCtrl,
          label: tr.waterLitersFieldLabel,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() => _editedGoals = true),
        ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton.icon(
          key: const ValueKey('onboarding_recalculate_btn'),
          onPressed: () {
            setState(() {
              _syncCalculatedGoalFields(force: true);
            });
          },
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: Text(tr.recalculateFromDataAction),
        ),
      ],
    );
  }

  Widget _finishStep(
    BuildContext context,
    AppState appState,
    AppTranslations tr,
  ) {
    final theme = Theme.of(context);
    final isEnglish = tr.isEnglish;
    final goal = _confirmedGoal ?? _buildConfirmedGoalFromFields();
    final name = _name.text.trim().isEmpty
        ? (isEnglish ? 'Athlete' : 'Atleta')
        : _name.text.trim();

    return Column(
      key: const ValueKey('onboarding_finish_step'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: AppDecorations.limePill(context, radius: AppRadius.pill),
            child: Text(
              tr.onboardingFinishBadge,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: 1.0,
                color: AppDecorations.onLime(context),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Center(
          child: Container(
            width: 156,
            height: 156,
            decoration: AppDecorations.subtleBox(context, radius: 28),
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Image.asset(
              'assets/images/Pepe_flex.png',
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Icon(
                Icons.fitness_center_rounded,
                size: 56,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          tr.onboardingFinishTitle(name),
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          tr.onboardingFinishSubtitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          key: const ValueKey('onboarding_plan_summary_card'),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: AppDecorations.primaryCard(context),
          child: Column(
            children: [
              _PlanSummaryRow(
                label: tr.physicalGoal,
                value: tr.fitnessGoalName(_goal),
              ),
              const Divider(height: 18),
              _PlanSummaryRow(
                label: tr.targetCalories,
                value:
                    '${formatGroupedInt(goal.calories, isEnglish: isEnglish)} kcal',
              ),
              const SizedBox(height: 8),
              _PlanSummaryRow(
                label: tr.targetProtein,
                value:
                    '${formatGroupedInt(goal.proteinG, isEnglish: isEnglish)} g',
              ),
              const SizedBox(height: 8),
              _PlanSummaryRow(
                label: tr.targetCarbs,
                value:
                    '${formatGroupedInt(goal.carbsG, isEnglish: isEnglish)} g',
              ),
              const SizedBox(height: 8),
              _PlanSummaryRow(
                label: tr.targetFats,
                value: '${formatGroupedInt(goal.fatG, isEnglish: isEnglish)} g',
              ),
              const SizedBox(height: 8),
              _PlanSummaryRow(
                label: tr.recommendedWater,
                value: formatWaterLitersNumber(
                  goal.waterMl,
                  isEnglish: isEnglish,
                ),
              ),
              const Divider(height: 18),
              _PlanSummaryRow(
                label: tr.trainingDaysLabel,
                value: tr.trainingDaysValue(_days),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            key: const ValueKey('onboarding_continue_to_app_btn'),
            onPressed: _saving ? null : () => _completeAndExit(goToHevy: false),
            child: _saving
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppDecorations.onLime(context),
                    ),
                  )
                : Text(tr.continueToAppAction),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextButton(
          onPressed: _saving ? null : () => _completeAndExit(goToHevy: true),
          child: Text(tr.importFromHevyOptionalAction),
        ),
      ],
    );
  }

  void _next() {
    final tr = context.tr;
    if (_step == 0) {
      if (_name.text.trim().length < 2) {
        _showError(tr.visibleNameMinError);
        return;
      }
      final rawAge = int.tryParse(_age.text.trim());
      final rawHeight = double.tryParse(_height.text.trim().replaceAll(',', '.'));
      final rawWeight = double.tryParse(_weight.text.trim().replaceAll(',', '.'));
      final unit = ref.read(trazofitControllerProvider).weightUnit;
      final weightKg = rawWeight == null ? null : unit.toKg(rawWeight);
      if (rawAge == null ||
          rawAge < 13 ||
          rawAge > 100 ||
          rawHeight == null ||
          rawHeight < 100 ||
          rawHeight > 250 ||
          weightKg == null ||
          weightKg < 25 ||
          weightKg > 350) {
        _showError(tr.invalidOnboardingMetricsError);
        return;
      }
      setState(() => _step = 1);
      return;
    }

    if (_step == 1) {
      setState(() {
        _syncCalculatedGoalFields();
        _step = 2;
      });
      return;
    }

    if (_step == 2) {
      setState(() {
        _confirmedGoal = _buildConfirmedGoalFromFields();
        _step = 3;
      });
    }
  }

  Future<void> _completeAndExit({required bool goToHevy}) async {
    if (_saving) return;
    setState(() => _saving = true);
    final appState = ref.read(trazofitControllerProvider);
    final weightUnit = appState.weightUnit;
    final confirmedGoal = _confirmedGoal ?? _buildConfirmedGoalFromFields();

    await ref.read(trazofitControllerProvider.notifier).completeOnboarding(
      displayName: _name.text,
      sex: _sex,
      age: _parsedAge(),
      heightCm: _parsedHeightCm(),
      weightKg: _parsedWeightKg(weightUnit),
      goal: _goal,
      goalPace: _goalPace,
      level: _level,
      activityLevel: _activityLevel,
      trainingDaysPerWeek: math.max(0, math.min(7, _days)),
      trainingTime: _trainingTime.text.trim().isEmpty
          ? '18:30'
          : _trainingTime.text.trim(),
      weightUnit: weightUnit,
      distanceUnit: appState.distanceUnit,
      nutritionGoal: confirmedGoal,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (goToHevy) {
        router.go(AppRoutes.hevyImport, extra: const {'fromOnboarding': true});
      } else {
        router.go(AppRoutes.home);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _PepeHeroBanner extends StatelessWidget {
  const _PepeHeroBanner({
    required this.assetPath,
    required this.title,
    required this.subtitle,
  });

  final String assetPath;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppDecorations.primaryCard(context),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: AppDecorations.subtleBox(context, radius: 16),
            padding: const EdgeInsets.all(4),
            child: Image.asset(
              assetPath,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Icon(
                Icons.fitness_center_rounded,
                size: 28,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoicePillCard extends StatelessWidget {
  const _ChoicePillCard({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : AppDecorations.tokens(context).border,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: selected
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanSummaryRow extends StatelessWidget {
  const _PlanSummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w900,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
