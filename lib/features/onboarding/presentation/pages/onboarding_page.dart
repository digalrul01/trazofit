import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _name = TextEditingController(text: 'Atleta');
  final _age = TextEditingController(text: '28');
  final _height = TextEditingController(text: '175');
  final _weight = TextEditingController(text: '75');
  final _trainingTime = TextEditingController(text: '18:30');
  int _step = 0;
  Sex _sex = Sex.other;
  FitnessGoal _goal = FitnessGoal.fatLoss;
  GoalPace _goalPace = GoalPace.moderate;
  TrainingLevel _level = TrainingLevel.intermediate;
  ActivityLevel _activityLevel = ActivityLevel.moderate;
  int _days = 4;

  @override
  void initState() {
    super.initState();
    final unit = ref.read(trazofitControllerProvider).weightUnit;
    if (unit == WeightUnit.lbs) {
      _weight.text = WeightUnit.lbs.fromKg(75).round().toString();
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    _trainingTime.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [_profileStep(), _goalStep()];

    return Scaffold(
      appBar: AppBar(title: const Text('Onboarding')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: LinearProgressIndicator(value: (_step + 1) / pages.length),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  Row(
                    children: [
                      const TrazoFitWordmark(fontSize: 17),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          _guidanceMessage(context.tr),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  pages[_step],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  if (_step > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _step--),
                        child: const Text('Atras'),
                      ),
                    ),
                  if (_step > 0) const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: _step == pages.length - 1 ? _finish : _next,
                      child: Text(_step == pages.length - 1 ? 'Empezar' : 'Siguiente'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileStep() {
    final appState = ref.watch(trazofitControllerProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final tr = context.tr;
    final weightUnit = appState.weightUnit;
    final distanceUnit = appState.distanceUnit;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionHeader(
          title: 'Tus datos base',
          subtitle: 'Solo lo necesario para calcular objetivos utiles.',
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
                    final parsed =
                        double.tryParse(_weight.text.replaceAll(',', '.'));
                    if (parsed != null && parsed > 0) {
                      final canonicalKg = weightUnit.toKg(parsed);
                      final converted = nextUnit.fromKg(canonicalKg);
                      _weight.text = converted.toStringAsFixed(1);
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
        AppTextField(controller: _name, label: 'Nombre visible'),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<Sex>(
          initialValue: _sex,
          decoration: const InputDecoration(labelText: 'Sexo'),
          items: Sex.values
              .map((item) => DropdownMenuItem(value: item, child: Text(item.label)))
              .toList(),
          onChanged: (value) => setState(() => _sex = value ?? _sex),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                controller: _age,
                label: 'Edad',
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: AppTextField(
                controller: _height,
                label: 'Altura cm',
                keyboardType: TextInputType.number,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _weight,
          label: tr.weightFieldLabel(weightUnit),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
      ],
    );
  }

  Widget _goalStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionHeader(
          title: 'Objetivo y nivel',
          subtitle: 'Ajustaremos tus macros y hábitos desde aquí.',
        ),
        const SizedBox(height: AppSpacing.lg),
        DropdownButtonFormField<FitnessGoal>(
          initialValue: _goal,
          decoration: const InputDecoration(labelText: 'Objetivo'),
          items: FitnessGoal.values
              .map((item) => DropdownMenuItem(value: item, child: Text(item.label)))
              .toList(),
          onChanged: (value) => setState(() => _goal = value ?? _goal),
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<GoalPace>(
          initialValue: _goalPace,
          decoration: const InputDecoration(labelText: 'Ritmo deseado'),
          items: GoalPace.values
              .map((item) => DropdownMenuItem(value: item, child: Text(item.label)))
              .toList(),
          onChanged: (value) => setState(() => _goalPace = value ?? _goalPace),
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<TrainingLevel>(
          initialValue: _level,
          decoration: const InputDecoration(labelText: 'Nivel'),
          items: TrainingLevel.values
              .map((item) => DropdownMenuItem(value: item, child: Text(item.label)))
              .toList(),
          onChanged: (value) => setState(() => _level = value ?? _level),
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<ActivityLevel>(
          initialValue: _activityLevel,
          decoration: const InputDecoration(
            labelText: 'Actividad diaria (fuera del gimnasio)',
          ),
          items: ActivityLevel.values
              .map((item) => DropdownMenuItem(value: item, child: Text(item.label)))
              .toList(),
          onChanged: (value) =>
              setState(() => _activityLevel = value ?? _activityLevel),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Días de entreno por semana: $_days',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Slider(
          value: _days.toDouble(),
          min: 0,
          max: 7,
          divisions: 7,
          label: '$_days',
          onChanged: (value) => setState(() => _days = value.round()),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _trainingTime,
          label: 'Hora habitual de entreno',
          keyboardType: TextInputType.datetime,
        ),
      ],
    );
  }

  void _next() {
    if (_step == 0 && _name.text.trim().length < 2) {
      _showError('El nombre necesita al menos 2 caracteres.');
      return;
    }
    setState(() => _step++);
  }

  Future<void> _finish() async {
    final appState = ref.read(trazofitControllerProvider);
    final weightUnit = appState.weightUnit;
    final rawWeight = double.tryParse(_weight.text.replaceAll(',', '.'));
    final weightKg =
        rawWeight != null && rawWeight > 0 ? weightUnit.toKg(rawWeight) : 75.0;
    await ref.read(trazofitControllerProvider.notifier).completeOnboarding(
          displayName: _name.text,
          sex: _sex,
          age: int.tryParse(_age.text) ?? 28,
          heightCm: double.tryParse(_height.text.replaceAll(',', '.')) ?? 175,
          weightKg: weightKg,
          goal: _goal,
          goalPace: _goalPace,
          level: _level,
          activityLevel: _activityLevel,
          trainingDaysPerWeek: _days,
          trainingTime: _trainingTime.text.trim().isEmpty
              ? '18:30'
              : _trainingTime.text.trim(),
          weightUnit: weightUnit,
          distanceUnit: appState.distanceUnit,
        );
    if (mounted) {
      context.go(AppRoutes.hevyImport, extra: const {'fromOnboarding': true});
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _guidanceMessage(AppTranslations tr) {
    return switch (_step) {
      0 => tr.isEnglish
          ? 'Your basic details help us set useful targets.'
          : 'Tus datos básicos nos ayudan a definir objetivos útiles.',
      _ => _goal.guidance,
    };
  }
}
