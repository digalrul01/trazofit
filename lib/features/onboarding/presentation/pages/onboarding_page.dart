import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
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
  FitnessGoal _goal = FitnessGoal.recomposition;
  TrainingLevel _level = TrainingLevel.intermediate;
  ActivityLevel _activityLevel = ActivityLevel.moderate;
  int _days = 4;
  final Set<HabitKind> _enabledHabits = {
    HabitKind.creatine,
    HabitKind.water,
    HabitKind.sleep,
    HabitKind.training,
  };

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
    final pages = [_profileStep(), _goalStep(), _habitsStep()];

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
                      const PepeMark(),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          _pepeMessage(),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionHeader(
          title: 'Tus datos base',
          subtitle: 'Solo lo necesario para calcular objetivos utiles.',
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(controller: _name, label: 'Nombre visible'),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<Sex>(
          value: _sex,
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
          label: 'Peso kg',
          keyboardType: TextInputType.number,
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
          subtitle: 'Pepe ajustara macros y adherencia desde aqui.',
        ),
        const SizedBox(height: AppSpacing.lg),
        DropdownButtonFormField<FitnessGoal>(
          value: _goal,
          decoration: const InputDecoration(labelText: 'Objetivo'),
          items: FitnessGoal.values
              .map((item) => DropdownMenuItem(value: item, child: Text(item.label)))
              .toList(),
          onChanged: (value) => setState(() => _goal = value ?? _goal),
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<TrainingLevel>(
          value: _level,
          decoration: const InputDecoration(labelText: 'Nivel'),
          items: TrainingLevel.values
              .map((item) => DropdownMenuItem(value: item, child: Text(item.label)))
              .toList(),
          onChanged: (value) => setState(() => _level = value ?? _level),
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<ActivityLevel>(
          value: _activityLevel,
          decoration: const InputDecoration(labelText: 'Actividad diaria'),
          items: ActivityLevel.values
              .map((item) => DropdownMenuItem(value: item, child: Text(item.label)))
              .toList(),
          onChanged: (value) =>
              setState(() => _activityLevel = value ?? _activityLevel),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Días por semana: $_days',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Slider(
          value: _days.toDouble(),
          min: 1,
          max: 7,
          divisions: 6,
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

  Widget _habitsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionHeader(
          title: 'Hábitos iniciales',
          subtitle: 'Activa los que quieres ver desde el primer dia.',
        ),
        const SizedBox(height: AppSpacing.lg),
        ...HabitKind.values.map(
          (kind) => CheckboxListTile(
            value: _enabledHabits.contains(kind),
            onChanged: (value) {
              setState(() {
                if (value ?? false) {
                  _enabledHabits.add(kind);
                } else {
                  _enabledHabits.remove(kind);
                }
              });
            },
            title: Text(kind.label),
            contentPadding: EdgeInsets.zero,
          ),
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
    await ref.read(trazofitControllerProvider.notifier).completeOnboarding(
          displayName: _name.text,
          sex: _sex,
          age: int.tryParse(_age.text) ?? 28,
          heightCm: double.tryParse(_height.text.replaceAll(',', '.')) ?? 175,
          weightKg: double.tryParse(_weight.text.replaceAll(',', '.')) ?? 75,
          goal: _goal,
          level: _level,
          activityLevel: _activityLevel,
          trainingDaysPerWeek: _days,
          trainingTime: _trainingTime.text.trim().isEmpty
              ? '18:30'
              : _trainingTime.text.trim(),
          enabledHabits: _enabledHabits,
        );
    if (mounted) {
      context.go(AppRoutes.home);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _pepeMessage() {
    return switch (_step) {
      0 => 'Pepe necesita tus datos base para no inventar objetivos.',
      1 => _goal.guidance,
      _ => 'La adherencia gana a la motivacion cuando el dia se complica.',
    };
  }
}
