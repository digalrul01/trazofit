import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';

class NutritionPage extends ConsumerStatefulWidget {
  const NutritionPage({super.key});

  @override
  ConsumerState<NutritionPage> createState() => _NutritionPageState();
}

class _NutritionPageState extends ConsumerState<NutritionPage> {
  final _weight = TextEditingController();
  final _weightNotes = TextEditingController();

  @override
  void dispose() {
    _weight.dispose();
    _weightNotes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final goal = state.nutritionGoal;
    final profile = state.profile;
    final totals = controller.foodTotalsForDay(DateTime.now());
    final logs = controller.foodLogsForDay(DateTime.now());
    final waterToday = controller.habitValueToday(HabitKind.water);
    _weight.text = profile?.weightKg.toStringAsFixed(1) ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Nutrición')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: [
            _DailyNutritionHero(goal: goal, totals: totals),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => context.push(AppRoutes.foodScanner),
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Escanear'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push(AppRoutes.foodSearch),
                    icon: const Icon(Icons.search),
                    label: const Text('Buscar'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: () => context.push(AppRoutes.newFoodProduct),
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text('Crear producto con cámara'),
            ),
            const SizedBox(height: AppSpacing.xl),
            _MacroProgressList(goal: goal, totals: totals),
            const SizedBox(height: AppSpacing.xl),
            _HydrationCard(
              currentMl: waterToday,
              targetMl: goal.waterMl,
              onAdd: (amount) async {
                await HapticFeedback.selectionClick();
                await controller.setHabitValue(
                  HabitKind.water,
                  waterToday + amount,
                );
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            if (state.customFoods.isNotEmpty) ...[
              AppSectionHeader(
                title: 'Mis productos',
                action: TextButton(
                  onPressed: () => context.push(AppRoutes.newFoodProduct),
                  child: const Text('Crear'),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _FoodCarousel(foods: state.customFoods.take(8).toList()),
              const SizedBox(height: AppSpacing.xl),
            ],
            if (state.favoriteFoods.isNotEmpty) ...[
              AppSectionHeader(
                title: 'Favoritos',
                action: TextButton(
                  onPressed: () => context.push(AppRoutes.foodSearch),
                  child: const Text('Ver más'),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _FoodCarousel(foods: state.favoriteFoods.take(8).toList()),
              const SizedBox(height: AppSpacing.xl),
            ],
            if (state.recentFoods.isNotEmpty) ...[
              const AppSectionHeader(title: 'Recientes'),
              const SizedBox(height: AppSpacing.md),
              _FoodCarousel(foods: state.recentFoods.take(8).toList()),
              const SizedBox(height: AppSpacing.xl),
            ],
            const AppSectionHeader(
              title: 'Comidas de hoy',
              subtitle: 'Registra rápido sin perder de vista los macros.',
            ),
            const SizedBox(height: AppSpacing.md),
            ...MealType.values.map(
                (meal) => _MealBlock(
                  meal: meal,
                  entries:
                      logs.where((entry) => entry.mealType == meal).toList(),
                  onAdd: () => context.push(AppRoutes.foodSearch),
                  onDelete: (entry) async {
                    await HapticFeedback.selectionClick();
                    await controller.deleteFoodLog(entry.id);
                  },
                ),
              ),
            const SizedBox(height: AppSpacing.xl),
            _WeightCard(controller: _weight, notesController: _weightNotes),
            const SizedBox(height: AppSpacing.lg),
            _AdviceCard(goal: profile?.goal ?? FitnessGoal.recomposition),
            const SizedBox(height: AppSpacing.lg),
            const AppSectionHeader(title: 'Evolución de peso'),
            const SizedBox(height: AppSpacing.md),
            if (state.bodyMetrics.isEmpty)
              const Text('Aún no hay métricas.')
            else
              ...state.bodyMetrics.reversed.take(8).map(
                    (metric) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(metric.day),
                      subtitle: metric.notes.trim().isEmpty
                          ? null
                          : Text(metric.notes),
                      trailing: Text('${metric.weightKg.toStringAsFixed(1)} kg'),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

class _DailyNutritionHero extends StatelessWidget {
  const _DailyNutritionHero({required this.goal, required this.totals});

  final NutritionGoal goal;
  final FoodMacroTotals totals;

  @override
  Widget build(BuildContext context) {
    final progress = goal.calories == 0
        ? 0.0
        : (totals.calories / goal.calories).clamp(0, 1).toDouble();
    final remaining = goal.calories - totals.calories.round();
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.textPrimary,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.14),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const PepeMark(size: 58, asset: 'assets/images/Pepe_flex.png'),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Resumen de hoy',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      remaining >= 0
                          ? 'Te quedan $remaining kcal para tu objetivo'
                          : '${remaining.abs()} kcal por encima del objetivo',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 10,
              value: progress,
              color: AppColors.primary,
              backgroundColor: Colors.white.withValues(alpha: 0.14),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            '${totals.calories.round()} / ${goal.calories} kcal',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroProgressList extends StatelessWidget {
  const _MacroProgressList({required this.goal, required this.totals});

  final NutritionGoal goal;
  final FoodMacroTotals totals;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _MacroProgressRow(
          label: 'Proteína',
          current: totals.proteinG,
          target: goal.proteinG.toDouble(),
          unit: 'g',
          icon: Icons.restaurant_menu,
        ),
        _MacroProgressRow(
          label: 'Carbohidratos',
          current: totals.carbsG,
          target: goal.carbsG.toDouble(),
          unit: 'g',
          icon: Icons.rice_bowl,
        ),
        _MacroProgressRow(
          label: 'Grasas',
          current: totals.fatG,
          target: goal.fatG.toDouble(),
          unit: 'g',
          icon: Icons.water_drop,
        ),
      ],
    );
  }
}

class _MacroProgressRow extends StatelessWidget {
  const _MacroProgressRow({
    required this.label,
    required this.current,
    required this.target,
    required this.unit,
    required this.icon,
  });

  final String label;
  final double current;
  final double target;
  final String unit;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final progress = target <= 0 ? 0.0 : (current / target).clamp(0, 1).toDouble();
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryDark),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      '${current.round()} / ${target.round()} $unit',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                LinearProgressIndicator(value: progress),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HydrationCard extends StatelessWidget {
  const _HydrationCard({
    required this.currentMl,
    required this.targetMl,
    required this.onAdd,
  });

  final int currentMl;
  final int targetMl;
  final ValueChanged<int> onAdd;

  @override
  Widget build(BuildContext context) {
    final progress =
        targetMl <= 0 ? 0.0 : (currentMl / targetMl).clamp(0, 1).toDouble();
    final done = currentMl >= targetMl;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    done ? Icons.check_circle : Icons.water_drop_outlined,
                    color: done ? AppColors.success : AppColors.primaryDark,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Agua diaria',
                          style: Theme.of(context).textTheme.titleMedium),
                      Text(
                        '${_formatMl(currentMl)} / ${_formatMl(targetMl)}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                Text(
                  '${(progress * 100).round()}%',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                minHeight: 9,
                value: progress,
                color: done ? AppColors.success : AppColors.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.add, size: 16),
                  label: const Text('+250 ml'),
                  onPressed: done ? null : () => onAdd(250),
                ),
                ActionChip(
                  avatar: const Icon(Icons.add, size: 16),
                  label: const Text('+500 ml'),
                  onPressed: done ? null : () => onAdd(500),
                ),
                ActionChip(
                  avatar: const Icon(Icons.add, size: 16),
                  label: const Text('+1 L'),
                  onPressed: done ? null : () => onAdd(1000),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FoodCarousel extends StatelessWidget {
  const _FoodCarousel({required this.foods});

  final List<FoodProduct> foods;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 132,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemBuilder: (context, index) {
          final food = foods[index];
          return _FoodMiniCard(food: food);
        },
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
        itemCount: foods.length,
      ),
    );
  }
}

class _FoodMiniCard extends StatelessWidget {
  const _FoodMiniCard({required this.food});

  final FoodProduct food;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push(AppRoutes.foodLog, extra: food),
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        width: 160,
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _FoodImage(food: food, size: 52),
            const SizedBox(height: AppSpacing.sm),
            Text(
              food.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            const Spacer(),
            Text(
              '${food.caloriesPer100g.round()} kcal / 100 g',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _MealBlock extends StatelessWidget {
  const _MealBlock({
    required this.meal,
    required this.entries,
    required this.onAdd,
    required this.onDelete,
  });

  final MealType meal;
  final List<FoodLogEntry> entries;
  final VoidCallback onAdd;
  final ValueChanged<FoodLogEntry> onDelete;

  @override
  Widget build(BuildContext context) {
    final totals = FoodMacroTotals(
      calories: entries.fold(0.0, (sum, item) => sum + item.calories),
      proteinG: entries.fold(0.0, (sum, item) => sum + item.proteinG),
      carbsG: entries.fold(0.0, (sum, item) => sum + item.carbsG),
      fatG: entries.fold(0.0, (sum, item) => sum + item.fatG),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            Row(
              children: [
                Icon(_mealIcon(meal), color: AppColors.primaryDark),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meal.label,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${totals.calories.round()} kcal · P ${totals.proteinG.toStringAsFixed(0)} · C ${totals.carbsG.toStringAsFixed(0)} · G ${totals.fatG.toStringAsFixed(0)}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Añadir alimento',
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            if (entries.isEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Sin alimentos registrados.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ] else ...[
              const SizedBox(height: AppSpacing.sm),
              ...entries.map(
                (entry) => _FoodLogTile(
                  entry: entry,
                  onDelete: () => onDelete(entry),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FoodLogTile extends StatelessWidget {
  const _FoodLogTile({required this.entry, required this.onDelete});

  final FoodLogEntry entry;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: _FoodImage(food: entry.product, size: 48),
        title: Text(entry.product.name),
        subtitle: Text(
          '${entry.quantityGrams.round()} g · ${entry.calories.round()} kcal · P ${entry.proteinG.toStringAsFixed(1)} g',
        ),
        trailing: IconButton(
          tooltip: 'Eliminar',
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline),
        ),
      ),
    );
  }
}

class _WeightCard extends ConsumerWidget {
  const _WeightCard({
    required this.controller,
    required this.notesController,
  });

  final TextEditingController controller;
  final TextEditingController notesController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Peso actual', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'kg'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Notas opcionales',
                hintText: 'Ejemplo: me he pesado con ropa en el gym.',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: () {
                final weight = double.tryParse(controller.text.replaceAll(',', '.'));
                if (weight != null) {
                  ref.read(trazofitControllerProvider.notifier).addBodyWeight(
                        weight,
                        notes: notesController.text,
                      );
                  notesController.clear();
                }
              },
              child: const Text('Guardar peso'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdviceCard extends StatelessWidget {
  const _AdviceCard({required this.goal});

  final FitnessGoal goal;

  @override
  Widget build(BuildContext context) {
    final advice = switch (goal) {
      FitnessGoal.bulk =>
        'Te falta energía: mete un batido o anacardos si no llegas.',
      FitnessGoal.fatLoss =>
        'Mantén el déficit y prioriza proteína en cada comida.',
      FitnessGoal.maintenance => 'Buen trabajo: busca estabilidad y rendimiento.',
      FitnessGoal.recomposition =>
        'Proteína alta y cargas progresivas. Sin prisa.',
      FitnessGoal.bikini => 'Pasos, agua y déficit moderado. Hoy cuenta.',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            const PepeMark(size: 46),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(advice)),
          ],
        ),
      ),
    );
  }
}

String _formatMl(int amount) {
  if (amount >= 1000) {
    final litres = amount / 1000;
    return '${litres.toStringAsFixed(litres == litres.roundToDouble() ? 0 : 1)} L';
  }
  return '$amount ml';
}

IconData _mealIcon(MealType meal) {
  return switch (meal) {
    MealType.breakfast => Icons.free_breakfast_outlined,
    MealType.lunch => Icons.lunch_dining_outlined,
    MealType.dinner => Icons.dinner_dining_outlined,
    MealType.snacks => Icons.cookie_outlined,
  };
}

class _FoodImage extends StatelessWidget {
  const _FoodImage({required this.food, required this.size});

  final FoodProduct food;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.28),
      child: food.localFrontImagePath.isNotEmpty
          ? Image.file(
              File(food.localFrontImagePath),
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _fallback(),
            )
          : food.hasImage
          ? Image.network(
              food.imageUrl,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _fallback(),
            )
          : _fallback(),
    );
  }

  Widget _fallback() {
    return Container(
      width: size,
      height: size,
      color: AppColors.primary.withValues(alpha: 0.1),
      child: const Icon(Icons.restaurant, color: AppColors.primaryDark),
    );
  }
}
