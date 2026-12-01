import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../home/presentation/controllers/app_controller.dart';

/// Opens a compact modal bottom sheet to edit daily nutrition targets
/// (calories, protein, carbs, fat, and water in liters) or auto-recalculate.
Future<void> showQuickNutritionGoalSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _QuickNutritionGoalSheet(),
  );
}

class _QuickNutritionGoalSheet extends ConsumerStatefulWidget {
  const _QuickNutritionGoalSheet();

  @override
  ConsumerState<_QuickNutritionGoalSheet> createState() =>
      _QuickNutritionGoalSheetState();
}

class _QuickNutritionGoalSheetState
    extends ConsumerState<_QuickNutritionGoalSheet> {
  late final TextEditingController _caloriesCtrl;
  late final TextEditingController _proteinCtrl;
  late final TextEditingController _carbsCtrl;
  late final TextEditingController _fatCtrl;
  late final TextEditingController _waterLitersCtrl;
  bool _isCustom = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final goal = ref.read(trazofitControllerProvider).nutritionGoal;
    _caloriesCtrl = TextEditingController(text: '${goal.calories}');
    _proteinCtrl = TextEditingController(text: '${goal.proteinG}');
    _carbsCtrl = TextEditingController(text: '${goal.carbsG}');
    _fatCtrl = TextEditingController(text: '${goal.fatG}');
    _waterLitersCtrl = TextEditingController(
      text: _formatWaterInput(goal.waterMl),
    );
    _isCustom = goal.isCustom;
  }

  static String _formatWaterInput(int ml) {
    final liters = (ml / 1000.0).toStringAsFixed(2);
    return liters.endsWith('0')
        ? liters.substring(0, liters.length - 1)
        : liters;
  }

  @override
  void dispose() {
    _caloriesCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    _waterLitersCtrl.dispose();
    super.dispose();
  }

  void _recalculate() {
    final state = ref.read(trazofitControllerProvider);
    final profile = state.profile;
    if (profile == null) return;
    final autoGoal = calculateNutritionGoal(profile);
    setState(() {
      _caloriesCtrl.text = '${autoGoal.calories}';
      _proteinCtrl.text = '${autoGoal.proteinG}';
      _carbsCtrl.text = '${autoGoal.carbsG}';
      _fatCtrl.text = '${autoGoal.fatG}';
      _waterLitersCtrl.text = _formatWaterInput(autoGoal.waterMl);
      _isCustom = false;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final state = ref.read(trazofitControllerProvider);
    final currentGoal = state.nutritionGoal;
    final profile = state.profile;
    final fallbackGoal =
        profile != null ? calculateNutritionGoal(profile) : currentGoal;

    final parsedWaterLiters =
        double.tryParse(_waterLitersCtrl.text.trim().replaceAll(',', '.'));
    final nextWaterMl = parsedWaterLiters != null
        ? (parsedWaterLiters * 1000).round().clamp(500, 12000)
        : fallbackGoal.waterMl;

    final nextGoal = NutritionGoal(
      calories:
          (int.tryParse(_caloriesCtrl.text.trim()) ?? fallbackGoal.calories)
              .clamp(800, 20000),
      proteinG:
          (int.tryParse(_proteinCtrl.text.trim()) ?? fallbackGoal.proteinG)
              .clamp(20, 2000),
      carbsG: (int.tryParse(_carbsCtrl.text.trim()) ?? fallbackGoal.carbsG)
          .clamp(0, 2000),
      fatG: (int.tryParse(_fatCtrl.text.trim()) ?? fallbackGoal.fatG)
          .clamp(10, 2000),
      waterMl: nextWaterMl,
      isCustom: _isCustom,
      audit: _isCustom
          ? (currentGoal.audit ?? fallbackGoal.audit)
          : fallbackGoal.audit,
    );

    await ref.read(trazofitControllerProvider.notifier).updateNutrition(nextGoal);
    if (!mounted) return;
    final tr = context.tr;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr.quickNutritionGoalsSaved)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = AppDecorations.isDark(context);
    final tr = context.tr;
    final sheetBg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.ink;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: borderColor, width: 2),
            left: BorderSide(color: borderColor, width: 2),
            right: BorderSide(color: borderColor, width: 2),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: borderColor.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: AppDecorations.limePill(context, radius: 10),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.tune_rounded,
                        size: 18,
                        color: AppDecorations.onLime(context),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr.nutritionGoalsSectionTitle,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          Text(
                            tr.nutritionGoalsSectionSubtitle,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _GoalNumberField(
                        controller: _caloriesCtrl,
                        label: tr.caloriesKcalLabel,
                        onChanged: (_) => setState(() => _isCustom = true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _GoalNumberField(
                        controller: _proteinCtrl,
                        label: tr.proteinGramsLabel,
                        onChanged: (_) => setState(() => _isCustom = true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _GoalNumberField(
                        controller: _carbsCtrl,
                        label: tr.carbsGramsLabel,
                        onChanged: (_) => setState(() => _isCustom = true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _GoalNumberField(
                        controller: _fatCtrl,
                        label: tr.fatGramsLabel,
                        onChanged: (_) => setState(() => _isCustom = true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _GoalNumberField(
                  controller: _waterLitersCtrl,
                  label: tr.waterLitersLabel,
                  decimal: true,
                  onChanged: (_) => setState(() => _isCustom = true),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _saving ? null : _recalculate,
                        icon: const Icon(Icons.calculate_outlined, size: 18),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(tr.autoRecalculateMacros),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: _saving ? null : _save,
                        child: Text(tr.isEnglish ? 'Save' : 'Guardar'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GoalNumberField extends StatelessWidget {
  const _GoalNumberField({
    required this.controller,
    required this.label,
    required this.onChanged,
    this.decimal = false,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String> onChanged;
  final bool decimal;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
      ),
    );
  }
}
