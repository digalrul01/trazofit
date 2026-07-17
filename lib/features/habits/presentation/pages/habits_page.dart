import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';

class HabitsPage extends ConsumerWidget {
  const HabitsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trazofitControllerProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final enabled = state.habits.where((habit) => habit.enabled).toList();
    final adherence = controller.habitAdherenceLast7Days();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hábitos'),
        actions: [
          IconButton(
            tooltip: 'Recordatorios',
            onPressed: () => context.push(AppRoutes.reminders),
            icon: const Icon(Icons.notifications_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: !state.bootstrapped
            ? const _HabitSkeletonList()
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.xl,
                ),
                children: [
                  _HabitsHero(
                    adherence: adherence,
                    activeHabits: enabled.length,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const AppSectionHeader(
                    title: 'Hoy',
                    subtitle: 'Todo lo importante, sin abrir pantallas extra.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ...state.habits.map((habit) {
                    final todayValue = controller.habitValueToday(habit.kind);
                    final displayValue = habit.weekly
                        ? controller.habitValueThisWeek(habit.kind)
                        : todayValue;
                    final latestWeight = state.bodyMetrics.isEmpty
                        ? null
                        : state.bodyMetrics.last;
                    return _HabitCard(
                      habit: habit,
                      value: displayValue,
                      todayValue: todayValue,
                      latestWeight: latestWeight,
                      onSetTodayValue: (nextTodayValue) async {
                        final beforeDone = displayValue >= habit.target;
                        final nextDisplay = habit.weekly
                            ? displayValue - todayValue + nextTodayValue
                            : nextTodayValue;
                        await controller.setHabitValue(
                          habit.kind,
                          max(0, nextTodayValue),
                        );
                        if (!beforeDone && nextDisplay >= habit.target) {
                          await HapticFeedback.mediumImpact();
                        } else {
                          await HapticFeedback.selectionClick();
                        }
                      },
                      onLogWeight: (weightKg, notes) async {
                        await controller.addBodyWeight(weightKg, notes: notes);
                        await HapticFeedback.mediumImpact();
                      },
                      onToggleEnabled: (enabled) => controller.toggleHabitEnabled(
                        habit.kind,
                        enabled,
                      ),
                    );
                  }),
                ],
              ),
      ),
    );
  }
}

class _HabitsHero extends StatelessWidget {
  const _HabitsHero({required this.adherence, required this.activeHabits});

  final double adherence;
  final int activeHabits;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.textPrimary,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.12),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          const PepeMark(size: 64, asset: 'assets/images/Pepe_flex.png'),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Adherencia semanal',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${(adherence * 100).round()}% completado · $activeHabits activos',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 8,
                    value: adherence.clamp(0, 1).toDouble(),
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    color: AppColors.primary,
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

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.habit,
    required this.value,
    required this.todayValue,
    required this.latestWeight,
    required this.onSetTodayValue,
    required this.onLogWeight,
    required this.onToggleEnabled,
  });

  final FitnessHabit habit;
  final int value;
  final int todayValue;
  final BodyMetric? latestWeight;
  final ValueChanged<int> onSetTodayValue;
  final Future<void> Function(double weightKg, String notes) onLogWeight;
  final ValueChanged<bool> onToggleEnabled;

  @override
  Widget build(BuildContext context) {
    final progress = habit.target <= 0
        ? 0.0
        : (value / habit.target).clamp(0, 1).toDouble();
    final done = progress >= 1;
    final actions = _actionsFor(habit);
    final weightSummary = latestWeight == null
        ? 'Aún no has registrado tu peso.'
        : 'Último peso: ${latestWeight!.weightKg.toStringAsFixed(1)} kg';
    final incrementsLocked = done && actions.every((action) => action.delta >= 0);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: done
            ? AppColors.success.withValues(alpha: 0.08)
            : AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: done
              ? AppColors.success.withValues(alpha: 0.28)
              : AppColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: habit.kind == HabitKind.creatine
              ? () => _completeHabit(context)
              : habit.kind == HabitKind.weightCheck
                  ? () => _showWeightSheet(context)
              : null,
          onLongPress: () => _showCustomValueSheet(context),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _HabitIcon(kind: habit.kind, done: done),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            habit.title,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            habit.kind == HabitKind.weightCheck
                                ? weightSummary
                                : '${_formatValue(value, habit)} / ${_formatValue(habit.target, habit)}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: done
                          ? const Icon(
                              Icons.check_circle,
                              key: ValueKey('done'),
                              color: AppColors.success,
                              size: 28,
                            )
                          : Text(
                              '${(progress * 100).round()}%',
                              key: const ValueKey('progress'),
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Switch(
                      value: habit.enabled,
                      onChanged: onToggleEnabled,
                    ),
                  ],
                ),
                if (habit.enabled) ...[
                  const SizedBox(height: AppSpacing.md),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      minHeight: 9,
                      value: progress,
                      backgroundColor: AppColors.surfaceStrong,
                      color: done ? AppColors.success : AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final action in actions)
                        _QuickHabitButton(
                          label: action.label,
                          icon: action.icon,
                          onTap: incrementsLocked
                              ? null
                              : () => _applyAction(action.delta),
                          onLongPress: incrementsLocked
                              ? null
                              : () => _showCustomValueSheet(context),
                        ),
                      _QuickHabitButton(
                        label: habit.kind == HabitKind.weightCheck
                            ? 'Registrar peso'
                            : 'Completar',
                        icon: habit.kind == HabitKind.weightCheck
                            ? Icons.monitor_weight_outlined
                            : Icons.done,
                        filled: true,
                        onTap: () => habit.kind == HabitKind.weightCheck
                            ? _showWeightSheet(context)
                            : _completeHabit(context),
                        onLongPress: habit.kind == HabitKind.weightCheck
                            ? null
                            : () => _showCustomValueSheet(context),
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

  void _applyAction(int delta) {
    onSetTodayValue(max(0, todayValue + delta));
  }

  void _completeHabit(BuildContext context) {
    final missing = max(0, habit.target - value);
    onSetTodayValue(todayValue + missing);
  }

  Future<void> _showWeightSheet(BuildContext context) async {
    final weightController = TextEditingController(
      text: latestWeight?.weightKg.toStringAsFixed(1) ?? '',
    );
    final notesController = TextEditingController(
      text: latestWeight?.notes ?? '',
    );
    final result = await showModalBottomSheet<(double, String)>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Registrar peso',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Guarda tu peso y, si quieres, deja una nota rápida.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: weightController,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Peso (kg)'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notas opcionales',
                  hintText: 'Ejemplo: con ropa, en el gym, post-entreno...',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: () {
                  final weight = double.tryParse(
                    weightController.text.replaceAll(',', '.'),
                  );
                  if (weight == null || weight <= 0) {
                    return;
                  }
                  Navigator.of(context).pop((weight, notesController.text.trim()));
                },
                child: const Text('Guardar peso'),
              ),
            ],
          ),
        );
      },
    );
    weightController.dispose();
    notesController.dispose();
    if (result == null) {
      return;
    }
    await onLogWeight(result.$1, result.$2);
  }

  Future<void> _showCustomValueSheet(BuildContext context) async {
    if (habit.kind == HabitKind.weightCheck) {
      await _showWeightSheet(context);
      return;
    }
    final controller = TextEditingController(text: '$value');
    final next = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                habit.title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Introduce el valor actual en ${habit.unit}.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: 'Valor (${habit.unit})'),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: () {
                  Navigator.of(context).pop(int.tryParse(controller.text));
                },
                child: const Text('Guardar valor'),
              ),
            ],
          ),
        );
      },
    );
    controller.dispose();
    if (next == null) {
      return;
    }
    if (habit.weekly) {
      onSetTodayValue(max(0, todayValue + next - value));
    } else {
      onSetTodayValue(max(0, next));
    }
  }
}

class _QuickHabitButton extends StatelessWidget {
  const _QuickHabitButton({
    required this.label,
    required this.icon,
    required this.onTap,
    required this.onLongPress,
    this.filled = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final foreground = filled ? Colors.white : AppColors.primaryDark;
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: filled ? AppColors.primary : AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: filled
                ? AppColors.primary
                : AppColors.primary.withValues(alpha: 0.18),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: foreground),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: onTap == null ? foreground.withValues(alpha: 0.45) : foreground,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HabitIcon extends StatelessWidget {
  const _HabitIcon({required this.kind, required this.done});

  final HabitKind kind;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: done ? 1.06 : 1,
      duration: const Duration(milliseconds: 180),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: done
              ? AppColors.success.withValues(alpha: 0.14)
              : AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(
          _iconFor(kind),
          color: done ? AppColors.success : AppColors.primaryDark,
        ),
      ),
    );
  }
}

class _HabitAction {
  const _HabitAction(this.label, this.delta, this.icon);

  final String label;
  final int delta;
  final IconData icon;
}

List<_HabitAction> _actionsFor(FitnessHabit habit) {
  return switch (habit.kind) {
    HabitKind.sleep => const [
        _HabitAction('-1 h', -1, Icons.remove),
        _HabitAction('+1 h', 1, Icons.add),
      ],
    HabitKind.water => const [
        _HabitAction('+250 ml', 250, Icons.add),
        _HabitAction('+500 ml', 500, Icons.add),
        _HabitAction('+1 L', 1000, Icons.add),
      ],
    HabitKind.steps => const [
        _HabitAction('+1000', 1000, Icons.add),
        _HabitAction('+3000', 3000, Icons.add),
      ],
    HabitKind.protein => const [
        _HabitAction('+10 g', 10, Icons.add),
        _HabitAction('+25 g', 25, Icons.add),
      ],
    HabitKind.creatine => const [
        _HabitAction('+1', 1, Icons.add),
      ],
    HabitKind.weightCheck => const [],
    HabitKind.meals => const [
        _HabitAction('+1 comida', 1, Icons.add),
      ],
    HabitKind.training => const [
        _HabitAction('+1 entreno', 1, Icons.add),
      ],
  };
}

IconData _iconFor(HabitKind kind) {
  return switch (kind) {
    HabitKind.creatine => Icons.science_outlined,
    HabitKind.water => Icons.water_drop_outlined,
    HabitKind.sleep => Icons.bedtime_outlined,
    HabitKind.meals => Icons.restaurant_outlined,
    HabitKind.steps => Icons.directions_walk,
    HabitKind.training => Icons.fitness_center,
    HabitKind.protein => Icons.restaurant_menu,
    HabitKind.weightCheck => Icons.monitor_weight_outlined,
  };
}

String _formatValue(int amount, FitnessHabit habit) {
  if (habit.kind == HabitKind.water && amount >= 1000) {
    final litres = amount / 1000;
    final text = litres == litres.roundToDouble()
        ? litres.toStringAsFixed(0)
        : litres.toStringAsFixed(1);
    return '$text L';
  }
  return '$amount ${habit.unit}';
}

class _HabitSkeletonList extends StatelessWidget {
  const _HabitSkeletonList();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemBuilder: (_, __) => Container(
        height: 118,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
      itemCount: 5,
    );
  }
}

class RemindersPage extends ConsumerWidget {
  const RemindersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(trazofitControllerProvider).habits;
    final controller = ref.read(trazofitControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(AppRoutes.habits),
        ),
        title: const Text('Recordatorios'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const AppSectionHeader(
              title: 'Locales y configurables',
              subtitle: 'Se programan en el dispositivo, funcionan sin servidor.',
            ),
            const SizedBox(height: AppSpacing.md),
            ...habits.map(
              (habit) => Card(
                child: ListTile(
                  title: Text(habit.title),
                  subtitle: Text(
                    '${habit.remindersEnabled ? 'Activo' : 'Inactivo'} · ${habit.reminderTime} · ${_daysLabel(habit.reminderDays)}',
                  ),
                  trailing: Switch(
                    value: habit.remindersEnabled,
                    onChanged: (value) => controller.updateHabitReminder(
                      habit.kind,
                      enabled: value,
                      time: habit.reminderTime,
                      days: habit.reminderDays,
                      message: habit.reminderMessage,
                    ),
                  ),
                  onTap: () => _showReminderSheet(context, controller, habit),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  TimeOfDay _parseTime(String value) {
    final parts = value.split(':');
    return TimeOfDay(
      hour: int.tryParse(parts.first) ?? 9,
      minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
  }

  String _daysLabel(List<int> days) {
    if (days.length == 7 || days.isEmpty) {
      return 'Todos los días';
    }
    return days.map(_shortDayName).join(', ');
  }

  String _shortDayName(int day) {
    return switch (day) {
      1 => 'L',
      2 => 'M',
      3 => 'X',
      4 => 'J',
      5 => 'V',
      6 => 'S',
      _ => 'D',
    };
  }

  Future<void> _showReminderSheet(
    BuildContext context,
    TrazofitController controller,
    FitnessHabit habit,
  ) async {
    var enabled = habit.remindersEnabled;
    var time = _parseTime(habit.reminderTime);
    final days = (habit.reminderDays.isEmpty
            ? const [1, 2, 3, 4, 5, 6, 7]
            : habit.reminderDays)
        .toSet();
    final message = TextEditingController(text: habit.reminderMessage);

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                bottom:
                    MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
              ),
              child: ListView(
                shrinkWrap: true,
                children: [
                  Text(
                    habit.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SwitchListTile(
                    value: enabled,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (value) =>
                        setModalState(() => enabled = value),
                    title: const Text('Activar recordatorio'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: time,
                      );
                      if (picked != null) {
                        setModalState(() => time = picked);
                      }
                    },
                    icon: const Icon(Icons.schedule),
                    label: Text(
                      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text('Días', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: [
                      for (final day in const [1, 2, 3, 4, 5, 6, 7])
                        ChoiceChip(
                          label: Text(_shortDayName(day)),
                          selected: days.contains(day),
                          onSelected: (selected) {
                            setModalState(() {
                              if (selected) {
                                days.add(day);
                              } else if (days.length > 1) {
                                days.remove(day);
                              }
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: message,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Texto opcional',
                      hintText: 'Ejemplo: bebe agua antes del siguiente bloque.',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton.icon(
                    onPressed: () async {
                      final value =
                          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                      await controller.updateHabitReminder(
                        habit.kind,
                        enabled: enabled,
                        time: value,
                        days: days.toList()..sort(),
                        message: message.text,
                      );
                      await HapticFeedback.mediumImpact();
                      if (context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
                    icon: const Icon(Icons.check),
                    label: const Text('Guardar recordatorio'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    message.dispose();
  }
}
