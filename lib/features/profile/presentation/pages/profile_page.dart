import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/export/data_export_sheet.dart';
import '../../../../core/formatting/app_number_format.dart';
import '../../../../core/help/faq_guide_page.dart';
import '../../../../core/import/hevy_csv_importer.dart';
import '../../../../core/import/import_file_service.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../core/nutrition/nutrition_engine.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/supabase/supabase_sync_service.dart';
import '../../../../core/widgets/muscle_map_widget.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';
import '../../../nutrition/presentation/widgets/quick_nutrition_goal_sheet.dart';
import '../../../onboarding/presentation/pages/hevy_import_page.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trazofitControllerProvider);
    final profile = state.profile;
    final nutritionGoal = state.nutritionGoal;

    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr.profileTitle)),
        body: EmptyState(
          title: context.tr.isEnglish ? 'No profile' : 'Sin perfil',
          message: context.tr.isEnglish
              ? 'No profile data found.'
              : 'No se encontraron datos del perfil.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr.profileTitle),
        actions: [
          IconButton(
            tooltip: context.tr.editProfileTooltip,
            onPressed: () => context.push(AppRoutes.editProfile),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            120,
          ),
          children: [
            Row(
              children: [
                _ProfileAvatar(
                  imagePathOrUrl: profile.photoUrl,
                  displayName: profile.displayName,
                  size: 76,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.displayName,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '@${profile.username}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (profile.bio.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          profile.bio,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              decoration: AppDecorations.primaryButtonShadow(context),
              child: FilledButton.icon(
                onPressed: () => context.push(AppRoutes.editProfile),
                icon: const Icon(Icons.tune),
                label: Text(context.tr.editDetailsAndGoals),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppSectionHeader(
              title: context.tr.dailyNutritionGoalsTitle,
              subtitle: context.tr.dailyNutritionGoalsSubtitle,
              action: TextButton.icon(
                onPressed: () => _showHowNutritionCalculatedSheet(
                  context,
                  profile,
                  nutritionGoal,
                ),
                icon: const Icon(Icons.info_outline_rounded, size: 16),
                label: Text(context.tr.howIsCalculated),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: AppSpacing.sm,
              mainAxisSpacing: AppSpacing.sm,
              childAspectRatio: MediaQuery.sizeOf(context).width < 380
                  ? 0.60
                  : 1.25,
              children: [
                MetricCard(
                  title: context.tr.targetCalories,
                  value:
                      '${formatGroupedInt(nutritionGoal.calories, isEnglish: context.tr.isEnglish)} kcal',
                  icon: Icons.local_fire_department_outlined,
                  showEditIcon: true,
                  onTap: () => showQuickNutritionGoalSheet(context, ref),
                ),
                MetricCard(
                  title: context.tr.targetProtein,
                  value:
                      '${formatGroupedInt(nutritionGoal.proteinG, isEnglish: context.tr.isEnglish)} g',
                  icon: Icons.fitness_center_outlined,
                  showEditIcon: true,
                  onTap: () => showQuickNutritionGoalSheet(context, ref),
                ),
                MetricCard(
                  title: context.tr.targetCarbs,
                  value:
                      '${formatGroupedInt(nutritionGoal.carbsG, isEnglish: context.tr.isEnglish)} g',
                  icon: Icons.grain_outlined,
                  showEditIcon: true,
                  onTap: () => showQuickNutritionGoalSheet(context, ref),
                ),
                MetricCard(
                  title: context.tr.targetFats,
                  value:
                      '${formatGroupedInt(nutritionGoal.fatG, isEnglish: context.tr.isEnglish)} g',
                  icon: Icons.opacity_outlined,
                  showEditIcon: true,
                  onTap: () => showQuickNutritionGoalSheet(context, ref),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Material(
              color: Colors.transparent,
              child: InkWell(
                key: const ValueKey('profile_water_goal'),
                borderRadius: BorderRadius.circular(AppRadius.md),
                onTap: () => showQuickNutritionGoalSheet(context, ref),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: AppDecorations.subtleBox(
                    context,
                    color: Theme.of(context).colorScheme.surfaceContainerLow,
                    radius: AppRadius.md,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.water_drop_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          context.tr.recommendedWater,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        formatWaterLiters(
                          nutritionGoal.waterMl,
                          isEnglish: context.tr.isEnglish,
                        ),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w900,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      const Icon(Icons.edit_outlined, size: 18),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppSectionHeader(
              title: context.tr.physicalStatsTitle,
              subtitle: context.tr.physicalStatsSubtitle,
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              decoration: AppDecorations.primaryCard(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Column(
                  children: [
                    _SettingRow(
                      icon: Icons.flag_outlined,
                      label: context.tr.physicalGoal,
                      value: context.tr.fitnessGoalName(profile.goal),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.speed_rounded,
                      label: context.tr.desiredPaceLabel,
                      value: context.tr.goalPaceName(profile.goalPace),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.monitor_weight_outlined,
                      label: context.tr.currentWeight,
                      value: formatWeightWithUnit(
                        profile.weightKg,
                        unit: state.weightUnit,
                        isEnglish: context.tr.isEnglish,
                      ),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.height_outlined,
                      label: context.tr.height,
                      value:
                          '${formatLocaleDecimal(profile.heightCm, decimals: 0, isEnglish: context.tr.isEnglish)} cm',
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.trending_up_outlined,
                      label: context.tr.level,
                      value: context.tr.trainingLevelName(profile.level),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.directions_run_outlined,
                      label: context.tr.nonGymActivityLabel,
                      value: context.tr.activityLevelName(
                        profile.activityLevel,
                      ),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.calendar_today_outlined,
                      label: context.tr.trainingDaysLabel,
                      value: context.tr.trainingDaysValue(
                        profile.trainingDaysPerWeek,
                      ),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.schedule_outlined,
                      label: context.tr.typicalTime,
                      value: profile.trainingTime,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const _AppearanceSection(),
            const SizedBox(height: AppSpacing.xl),
            const _NotificationsSection(),
            const SizedBox(height: AppSpacing.xl),
            const _SupportGuideSection(),
            const SizedBox(height: AppSpacing.xl),
            const _LanguagePreferencesSection(),
            const SizedBox(height: AppSpacing.xl),
            const _UnitsPreferencesSection(),
            const SizedBox(height: AppSpacing.xl),
            const _FoodQualitySection(),
            const SizedBox(height: AppSpacing.xl),
            const _BackupSection(),
            const SizedBox(height: AppSpacing.xl),
            const _CloudSyncSection(),
            const SizedBox(height: AppSpacing.xl),
            const _DataSourcesSection(),
          ],
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppDecorations.accentInk(context)),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              softWrap: true,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DataSourcesSection extends StatelessWidget {
  const _DataSourcesSection();

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(
          title: tr.dataSourcesTitle,
          subtitle: tr.dataSourcesSubtitle,
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: AppDecorations.primaryCard(context),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr.openFoodFactsAttribution,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.md),
                Text(
                  tr.gymVisualAttribution,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.md),
                Text(
                  tr.muscleMapAttribution,
                  key: const ValueKey('profile_muscle_map_attribution'),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const ValueKey('profile_open_licenses_btn'),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () {
                      registerMuscleMapLicense();
                      showLicensePage(
                        context: context,
                        applicationName: tr.appTitle,
                      );
                    },
                    icon: const Icon(Icons.description_outlined, size: 17),
                    label: Text(tr.openSourceLicensesAction),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  late final TextEditingController _name;
  late final TextEditingController _username;
  late final TextEditingController _bio;
  late final TextEditingController _age;
  late final TextEditingController _height;
  late final TextEditingController _weight;
  late final TextEditingController _trainingDays;
  late final TextEditingController _trainingTime;
  late final TextEditingController _caloriesCtrl;
  late final TextEditingController _proteinCtrl;
  late final TextEditingController _carbsCtrl;
  late final TextEditingController _fatCtrl;
  final _picker = ImagePicker();
  Sex _sex = Sex.other;
  FitnessGoal _goal = FitnessGoal.recomposition;
  GoalPace _goalPace = GoalPace.moderate;
  TrainingLevel _level = TrainingLevel.intermediate;
  ActivityLevel _activityLevel = ActivityLevel.moderate;
  String _photoPath = '';
  bool _savingPhoto = false;
  bool _hasCustomMacros = false;

  @override
  void initState() {
    super.initState();
    final appState = ref.read(trazofitControllerProvider);
    final profile = appState.profile;
    final goal = appState.nutritionGoal;
    _name = TextEditingController(text: profile?.displayName ?? '');
    _username = TextEditingController(text: profile?.username ?? '');
    _bio = TextEditingController(text: profile?.bio ?? '');
    _age = TextEditingController(text: '${profile?.age ?? 28}');
    _height = TextEditingController(
      text: (profile?.heightCm ?? 175).toStringAsFixed(0),
    );
    _weight = TextEditingController(
      text: (profile?.weightKg ?? 75).toStringAsFixed(1),
    );
    _trainingDays = TextEditingController(
      text: '${profile?.trainingDaysPerWeek ?? 4}',
    );
    _trainingTime = TextEditingController(
      text: profile?.trainingTime ?? '18:30',
    );
    _caloriesCtrl = TextEditingController(text: '${goal.calories}');
    _proteinCtrl = TextEditingController(text: '${goal.proteinG}');
    _carbsCtrl = TextEditingController(text: '${goal.carbsG}');
    _fatCtrl = TextEditingController(text: '${goal.fatG}');
    _hasCustomMacros = goal.isCustom;
    _sex = profile?.sex ?? Sex.other;
    _goal = profile?.goal ?? FitnessGoal.recomposition;
    _goalPace = profile?.goalPace ?? GoalPace.moderate;
    _level = profile?.level ?? TrainingLevel.intermediate;
    _activityLevel = profile?.activityLevel ?? ActivityLevel.moderate;
    _photoPath = profile?.photoUrl ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _bio.dispose();
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    _trainingDays.dispose();
    _trainingTime.dispose();
    _caloriesCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    super.dispose();
  }

  UserProfile _buildDraftProfile(UserProfile profile) {
    return profile.copyWith(
      displayName: _name.text.trim(),
      username: _username.text.trim(),
      photoUrl: _photoPath.trim(),
      bio: _bio.text.trim(),
      sex: _sex,
      age: int.tryParse(_age.text) ?? profile.age,
      heightCm:
          double.tryParse(_height.text.replaceAll(',', '.')) ??
          profile.heightCm,
      weightKg:
          double.tryParse(_weight.text.replaceAll(',', '.')) ??
          profile.weightKg,
      goal: _goal,
      goalPace: _goalPace,
      level: _level,
      activityLevel: _activityLevel,
      trainingDaysPerWeek:
          int.tryParse(_trainingDays.text) ?? profile.trainingDaysPerWeek,
      trainingTime: _trainingTime.text.trim().isEmpty
          ? profile.trainingTime
          : _trainingTime.text.trim(),
      exerciseLanguage: profile.exerciseLanguage,
      isPrivate: true,
    );
  }

  void _recalculateMacros(UserProfile profile) {
    final calculated = calculateNutritionGoal(_buildDraftProfile(profile));
    setState(() {
      _caloriesCtrl.text = '${calculated.calories}';
      _proteinCtrl.text = '${calculated.proteinG}';
      _carbsCtrl.text = '${calculated.carbsG}';
      _fatCtrl.text = '${calculated.fatG}';
      _hasCustomMacros = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(trazofitControllerProvider).profile;

    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil y objetivos')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            120,
          ),
          children: [
            Center(
              child: Column(
                children: [
                  _ProfileAvatar(
                    imagePathOrUrl: _photoPath,
                    displayName: profile?.displayName ?? '',
                    size: 96,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    alignment: WrapAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _savingPhoto
                            ? null
                            : () => _pickProfileImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Galería'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _savingPhoto
                            ? null
                            : () => _pickProfileImage(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: const Text('Cámara'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const AppSectionHeader(
              title: 'Datos personales',
              subtitle: 'Identificación y descripción de tu cuenta.',
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _name, label: 'Nombre visible'),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _username, label: 'Nombre de usuario (@)'),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _bio,
              label: 'Biografía o notas',
              maxLines: 3,
            ),
            const SizedBox(height: AppSpacing.xl),
            const AppSectionHeader(
              title: 'Datos físicos y objetivos',
              subtitle:
                  'Tus medidas y objetivo sirven de base para calcular calorías y macros.',
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<Sex>(
              initialValue: _sex,
              decoration: const InputDecoration(labelText: 'Sexo'),
              items: Sex.values
                  .map(
                    (item) =>
                        DropdownMenuItem(value: item, child: Text(item.label)),
                  )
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
                    label: 'Altura (cm)',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _weight,
              label: 'Peso actual (kg)',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<FitnessGoal>(
              initialValue: _goal,
              decoration: const InputDecoration(labelText: 'Objetivo físico'),
              items: FitnessGoal.values
                  .map(
                    (item) =>
                        DropdownMenuItem(value: item, child: Text(item.label)),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _goal = value ?? _goal),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<GoalPace>(
              initialValue: _goalPace,
              decoration: InputDecoration(
                labelText: context.tr.desiredPaceLabel,
              ),
              items: GoalPace.values
                  .map(
                    (item) => DropdownMenuItem(
                      value: item,
                      child: Text(context.tr.goalPaceName(item)),
                    ),
                  )
                  .toList(),
              onChanged: (value) =>
                  setState(() => _goalPace = value ?? _goalPace),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<TrainingLevel>(
              initialValue: _level,
              decoration: const InputDecoration(
                labelText: 'Nivel de entrenamiento',
              ),
              items: TrainingLevel.values
                  .map(
                    (item) =>
                        DropdownMenuItem(value: item, child: Text(item.label)),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _level = value ?? _level),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<ActivityLevel>(
              initialValue: _activityLevel,
              decoration: InputDecoration(
                labelText: context.tr.nonGymActivityLabel,
              ),
              items: ActivityLevel.values
                  .map(
                    (item) =>
                        DropdownMenuItem(value: item, child: Text(item.label)),
                  )
                  .toList(),
              onChanged: (value) =>
                  setState(() => _activityLevel = value ?? _activityLevel),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _trainingDays,
                    label: 'Días / semana',
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppTextField(
                    controller: _trainingTime,
                    label: 'Hora habitual',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            AppSectionHeader(
              title: context.tr.nutritionGoalsSectionTitle,
              subtitle: context.tr.nutritionGoalsSectionSubtitle,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _caloriesCtrl,
                    label: context.tr.caloriesKcalLabel,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() => _hasCustomMacros = true),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppTextField(
                    controller: _proteinCtrl,
                    label: context.tr.proteinGramsLabel,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() => _hasCustomMacros = true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _carbsCtrl,
                    label: context.tr.carbsGramsLabel,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() => _hasCustomMacros = true),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppTextField(
                    controller: _fatCtrl,
                    label: context.tr.fatGramsLabel,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() => _hasCustomMacros = true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: profile == null
                    ? null
                    : () => _recalculateMacros(profile),
                icon: const Icon(Icons.calculate_outlined),
                label: Text(context.tr.autoRecalculateMacros),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              onPressed: profile == null
                  ? null
                  : () async {
                      final updatedProfile = _buildDraftProfile(profile);
                      final autoGoal = calculateNutritionGoal(updatedProfile);
                      final nextGoal = _hasCustomMacros
                          ? NutritionGoal(
                              calories:
                                  (int.tryParse(_caloriesCtrl.text.trim()) ??
                                          autoGoal.calories)
                                      .clamp(0, 20000),
                              proteinG:
                                  (int.tryParse(_proteinCtrl.text.trim()) ??
                                          autoGoal.proteinG)
                                      .clamp(0, 2000),
                              carbsG:
                                  (int.tryParse(_carbsCtrl.text.trim()) ??
                                          autoGoal.carbsG)
                                      .clamp(0, 2000),
                              fatG:
                                  (int.tryParse(_fatCtrl.text.trim()) ??
                                          autoGoal.fatG)
                                      .clamp(0, 2000),
                              waterMl:
                                  ref
                                          .read(trazofitControllerProvider)
                                          .nutritionGoal
                                          .waterMl >
                                      0
                                  ? ref
                                        .read(trazofitControllerProvider)
                                        .nutritionGoal
                                        .waterMl
                                  : autoGoal.waterMl,
                              isCustom: true,
                              audit:
                                  ref
                                      .read(trazofitControllerProvider)
                                      .nutritionGoal
                                      .audit ??
                                  autoGoal.audit,
                            )
                          : autoGoal;
                      await ref
                          .read(trazofitControllerProvider.notifier)
                          .updateProfile(
                            updatedProfile,
                            nutritionGoal: nextGoal,
                          );
                      if (!context.mounted) return;
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutes.profile);
                      }
                    },
              child: Text(context.tr.saveChanges),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickProfileImage(ImageSource source) async {
    setState(() => _savingPhoto = true);
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 88,
        maxWidth: 1400,
      );
      if (picked == null) {
        return;
      }
      final directory = await getApplicationDocumentsDirectory();
      final extension = picked.path.contains('.')
          ? picked.path.split('.').last
          : 'jpg';
      final target = File(
        '${directory.path}/profile_${DateTime.now().millisecondsSinceEpoch}.$extension',
      );
      await File(picked.path).copy(target.path);
      if (!mounted) {
        return;
      }
      setState(() => _photoPath = target.path);
      await HapticFeedback.selectionClick();
    } finally {
      if (mounted) {
        setState(() => _savingPhoto = false);
      }
    }
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.imagePathOrUrl,
    required this.displayName,
    required this.size,
  });

  final String imagePathOrUrl;
  final String displayName;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ProfileAvatar(
      imagePathOrUrl: imagePathOrUrl,
      displayName: displayName,
      size: size,
    );
  }
}

class _BackupSection extends ConsumerWidget {
  const _BackupSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(
          title: context.tr.backupSectionTitle,
          subtitle: context.tr.backupSectionSubtitle,
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: AppDecorations.primaryCard(context),
          child: Material(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: AppDecorations.iconTile(context, radius: 10),
                    child: Icon(
                      Icons.download_rounded,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  title: Text(
                    context.tr.exportDataTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(context.tr.exportDataSubtitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showDataExportSheet(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: AppDecorations.iconTile(context, radius: 10),
                    child: Icon(
                      Icons.upload_rounded,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  title: Text(
                    context.tr.isEnglish
                        ? 'Import backup (JSON)'
                        : 'Importar copia de seguridad (JSON)',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    context.tr.isEnglish
                        ? 'Restore your data from JSON text or file.'
                        : 'Restaura tus datos desde un texto o archivo JSON.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _importBackup(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: AppDecorations.iconTile(context, radius: 10),
                    child: Icon(
                      Icons.upload_file_rounded,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  title: Text(
                    context.tr.hevyImportTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(context.tr.hevyLoadCsvFileAction),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const HevyImportPage(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _importBackup(BuildContext context, WidgetRef ref) async {
    final textController = TextEditingController();
    final tr = context.tr;
    String? selectedFilename;
    String? fileError;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Importar copia de seguridad'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Selecciona un archivo .json o pega el contenido JSON de tu copia de seguridad. Esta acción reemplazará tus rutinas, historial, peso y nutrición actuales.',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        try {
                          final picked = await ref.read(
                            importFilePickerProvider,
                          )(allowedExtensions: const ['json']);
                          if (picked == null) return;
                          if (picked.content.trim().isEmpty) {
                            setDialogState(() {
                              selectedFilename = picked.filename;
                              fileError = tr.importEmptyFileError;
                            });
                            return;
                          }
                          setDialogState(() {
                            selectedFilename = picked.filename;
                            fileError = null;
                            textController.text = picked.content;
                          });
                        } catch (_) {
                          setDialogState(() {
                            fileError = tr.hevyFileReadError;
                          });
                        }
                      },
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: Text(tr.importJsonFileAction),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final data = await Clipboard.getData(
                          Clipboard.kTextPlain,
                        );
                        if (data?.text != null && data!.text!.isNotEmpty) {
                          setDialogState(() {
                            fileError = null;
                            textController.text = data.text!;
                          });
                        }
                      },
                      icon: const Icon(Icons.content_paste_outlined, size: 18),
                      label: const Text('Pegar del portapapeles'),
                    ),
                  ],
                ),
                if (selectedFilename != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    tr.hevyLoadedFileBadge(selectedFilename!),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                if (fileError != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    fileError!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.error,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: textController,
                  maxLines: 7,
                  decoration: const InputDecoration(
                    hintText: '{\n  "version": 1,\n  ...\n}',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Restaurar datos'),
            ),
          ],
        ),
      ),
    );

    final rawBackup = textController.text.trim();
    textController.dispose();

    if (confirmed == true && rawBackup.isNotEmpty && context.mounted) {
      final messenger = ScaffoldMessenger.of(context);
      try {
        final state = ref.read(trazofitControllerProvider);
        final parsed = parseJsonImportPreview(
          rawJson: rawBackup,
          exercises: state.exercises,
          existingSessions: state.completedSessions,
          generateId: () => DateTime.now().microsecondsSinceEpoch.toString(),
        );
        if (parsed.kind != JsonImportKind.fullBackup) {
          throw const FormatException('Not a TrazoFit backup JSON');
        }
        final ok = await ref
            .read(trazofitControllerProvider.notifier)
            .importBackupJson(parsed.normalizedBackupJson);
        if (!ok) {
          throw const FormatException('Backup rejected');
        }
        messenger.showSnackBar(
          SnackBar(
            content: Text(tr.jsonBackupRestoredSuccess),
            backgroundColor: AppColors.success,
          ),
        );
      } catch (e) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(tr.importInvalidJsonError),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
}

class _SupportGuideSection extends StatelessWidget {
  const _SupportGuideSection();

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(
          title: tr.supportSectionTitle,
          subtitle: tr.supportSectionSubtitle,
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: AppDecorations.primaryCard(context),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const UserHelpGuidePage(),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: AppDecorations.iconTile(context, radius: 12),
                      child: Icon(
                        Icons.menu_book_rounded,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr.faqGuideTitle,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tr.faqGuideEntrySubtitle,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AppearanceSection extends ConsumerWidget {
  const _AppearanceSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentMode = ref.watch(themeModeProvider);
    final isEnglish = context.tr.isEnglish;
    final secondaryColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(
          title: isEnglish ? 'Appearance' : 'Apariencia',
          subtitle: isEnglish
              ? 'Choose Light, Dark, or System appearance.'
              : 'Elige entre modo Claro, Oscuro o Sistema.',
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: AppDecorations.primaryCard(context),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: AppDecorations.iconTile(context, radius: 12),
                      child: Icon(
                        currentMode == ThemeMode.dark
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isEnglish ? 'App theme' : 'Tema de la app',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isEnglish
                                ? 'Updates the app appearance immediately.'
                                : 'Actualiza el aspecto de la interfaz al instante.',
                            style: TextStyle(
                              fontSize: 12,
                              color: secondaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    segments: [
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: const Icon(Icons.light_mode_outlined, size: 16),
                        label: Text(isEnglish ? 'Light' : 'Claro'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: const Icon(Icons.dark_mode_outlined, size: 16),
                        label: Text(isEnglish ? 'Dark' : 'Oscuro'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: const Icon(
                          Icons.brightness_auto_outlined,
                          size: 16,
                        ),
                        label: Text(isEnglish ? 'Auto' : 'Sistema'),
                      ),
                    ],
                    selected: {currentMode},
                    onSelectionChanged: (newSelection) {
                      ref
                          .read(themeModeProvider.notifier)
                          .setThemeMode(newSelection.first);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LanguagePreferencesSection extends ConsumerWidget {
  const _LanguagePreferencesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trazofitControllerProvider);
    final currentLanguage =
        state.profile?.exerciseLanguage ?? ExerciseCatalogLanguage.spanish;
    final secondaryColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(
          title: context.tr.languageSectionTitle,
          subtitle: context.tr.languageSectionSubtitle,
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: AppDecorations.primaryCard(context),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: AppDecorations.iconTile(context, radius: 12),
                      child: Icon(
                        Icons.translate_rounded,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr.systemLanguage,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            context.tr.systemLanguageSubtitle,
                            style: TextStyle(
                              fontSize: 12,
                              color: secondaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ExerciseCatalogLanguage>(
                    segments: [
                      ButtonSegment(
                        value: ExerciseCatalogLanguage.spanish,
                        label: Text(context.tr.spanishLabel),
                      ),
                      ButtonSegment(
                        value: ExerciseCatalogLanguage.english,
                        label: Text(context.tr.englishLabel),
                      ),
                    ],
                    selected: {currentLanguage},
                    onSelectionChanged: (newSelection) {
                      ref
                          .read(trazofitControllerProvider.notifier)
                          .setAppLanguage(newSelection.first);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _UnitsPreferencesSection extends ConsumerWidget {
  const _UnitsPreferencesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trazofitControllerProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final tr = context.tr;
    final secondaryColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(
          title: tr.unitsSectionTitle,
          subtitle: tr.unitsSectionSubtitle,
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          key: const ValueKey('profile_units_selector'),
          decoration: AppDecorations.primaryCard(context),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: AppDecorations.iconTile(
                        context,
                        radius: AppRadius.md,
                      ),
                      child: Icon(
                        AppIcons.units,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr.unitsSectionTitle,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${tr.weightUnitLabel} (${state.weightUnit.symbol}) · ${tr.distanceUnitLabel} (${state.distanceUnit.symbol})',
                            style: TextStyle(
                              fontSize: 12,
                              color: secondaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                UnitsSegmentedSelector(
                  weightUnit: state.weightUnit,
                  onWeightUnitChanged: controller.setWeightUnit,
                  distanceUnit: state.distanceUnit,
                  onDistanceUnitChanged: controller.setDistanceUnit,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FoodQualitySection extends ConsumerWidget {
  const _FoodQualitySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trazofitControllerProvider);
    final currentMode = state.foodScoringMode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(
          title: context.tr.foodQualitySectionTitle,
          subtitle: context.tr.foodQualitySectionSubtitle,
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: AppDecorations.primaryCard(context),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: AppDecorations.iconTile(context, radius: 12),
                      child: Icon(
                        Icons.star_rate_rounded,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr.foodQualitySectionTitle,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            context.tr.isEnglish
                                ? 'Score mode applied when scanning or searching foods.'
                                : 'Modo de puntuación al escanear o buscar alimentos.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<FoodScoringMode>(
                    segments: [
                      ButtonSegment(
                        value: FoodScoringMode.normal,
                        label: Text(context.tr.foodQualityModeNormal),
                      ),
                      ButtonSegment(
                        value: FoodScoringMode.fitness,
                        label: Text(context.tr.foodQualityModeFitness),
                      ),
                    ],
                    selected: {currentMode},
                    onSelectionChanged: (newSelection) {
                      ref
                          .read(trazofitControllerProvider.notifier)
                          .setFoodScoringMode(newSelection.first);
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Material(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(
                      context.tr.isEnglish
                          ? 'What does each mode do?'
                          : '¿Qué hace cada modo?',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppDecorations.accentInk(context),
                      ),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _ModeDescRow(
                              icon: Icons.health_and_safety_outlined,
                              label: context.tr.foodQualityModeNormal,
                              desc: context.tr.foodQualityModeNormalDesc,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            _ModeDescRow(
                              icon: Icons.fitness_center_outlined,
                              label: context.tr.foodQualityModeFitness,
                              desc: context.tr.foodQualityModeFitnessDesc,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              decoration: AppDecorations.subtleBox(
                                context,
                                color: AppDecorations.progressTrack(context),
                                radius: 10,
                              ),
                              child: Text(
                                context.tr.foodQualityInfoExample,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ModeDescRow extends StatelessWidget {
  const _ModeDescRow({
    required this.icon,
    required this.label,
    required this.desc,
  });

  final IconData icon;
  final String label;
  final String desc;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppDecorations.accentInk(context)),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: DefaultTextStyle.of(context).style.copyWith(fontSize: 13),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: desc),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CloudSyncSection extends ConsumerStatefulWidget {
  const _CloudSyncSection();

  @override
  ConsumerState<_CloudSyncSection> createState() => _CloudSyncSectionState();
}

class _CloudSyncSectionState extends ConsumerState<_CloudSyncSection> {
  bool _deletingAccount = false;

  Future<void> _confirmAndDeleteAccount({required bool hasCloudSession}) async {
    final tr = context.tr;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          hasCloudSession
              ? tr.deleteAccountConfirmTitle
              : tr.deleteLocalAccountConfirmTitle,
        ),
        content: Text(
          hasCloudSession
              ? tr.deleteAccountConfirmMsg
              : tr.deleteLocalAccountConfirmMsg,
        ),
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
            child: Text(tr.deleteAccountActionConfirm),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _deletingAccount = true);
    final result =
        await ref.read(trazofitControllerProvider.notifier).deleteAccount();
    if (!mounted) return;
    setState(() => _deletingAccount = false);

    if (result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr.deleteAccountSuccess)),
      );
      context.go(AppRoutes.welcome);
      return;
    }

    final detail = result.errorDetail?.trim() ?? '';
    final String errorMessage;
    if (result.status == AccountDeletionStatus.authRpcUnavailable) {
      errorMessage = tr.deleteAccountRpcMissingError;
    } else if (detail.isNotEmpty) {
      errorMessage = tr.deleteAccountFailedWithDetail(detail);
    } else {
      errorMessage = tr.deleteAccountFailedError;
    }
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr.deleteAccount),
        content: Text(errorMessage),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _buildDeleteAccountButton(
    BuildContext context, {
    required bool hasCloudSession,
    required bool busy,
  }) {
    final destructiveColor = AppDecorations.destructiveInk(context);
    return SizedBox(
      width: double.infinity,
      child: TextButton.icon(
        key: const ValueKey('profile_delete_account_button'),
        style: TextButton.styleFrom(
          foregroundColor: destructiveColor,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
        onPressed: busy
            ? null
            : () => _confirmAndDeleteAccount(hasCloudSession: hasCloudSession),
        icon: _deletingAccount
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: destructiveColor,
                ),
              )
            : const Icon(Icons.delete_forever_outlined, size: 18),
        label: Text(
          _deletingAccount
              ? context.tr.deletingAccount
              : context.tr.deleteAccount,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
    final supabaseClient = ref.watch(supabaseClientProvider);
    final cloudUser = supabaseClient?.auth.currentUser;
    final hasCloudSession =
        supabaseClient != null &&
        cloudUser != null &&
        state.authMode == AuthMode.signedIn;

    final isSyncing = state.isSyncing;
    final lastSynced = state.lastSyncedAt;
    final syncError = state.syncError;

    String syncSubtitle;
    if (isSyncing) {
      syncSubtitle = context.tr.isEnglish
          ? 'Syncing with Supabase...'
          : 'Sincronizando con Supabase...';
    } else if (syncError != null) {
      syncSubtitle = syncError;
    } else if (lastSynced != null) {
      final hour = lastSynced.hour.toString().padLeft(2, '0');
      final minute = lastSynced.minute.toString().padLeft(2, '0');
      syncSubtitle = context.tr.isEnglish
          ? 'Synced today at $hour:$minute'
          : 'Sincronizado hoy a las $hour:$minute';
    } else {
      syncSubtitle = context.tr.cloudSyncActive;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(
          title: context.tr.cloudSyncTitle,
          subtitle: context.tr.isEnglish
              ? 'Your routines, workouts, nutrition and weight backed up to your account.'
              : 'Tus rutinas, entrenos, nutrición y peso respaldados en tu cuenta.',
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: AppDecorations.primaryCard(context),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: hasCloudSession && syncError == null
                          ? AppDecorations.limePill(context, radius: 12)
                          : AppDecorations.subtleBox(
                              context,
                              color:
                                  (syncError != null
                                          ? AppColors.error
                                          : Theme.of(
                                              context,
                                            ).colorScheme.onSurfaceVariant)
                                      .withValues(alpha: 0.12),
                              radius: 12,
                            ),
                      child: isSyncing
                          ? Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: hasCloudSession && syncError == null
                                      ? AppDecorations.onLime(context)
                                      : AppDecorations.accentInk(context),
                                ),
                              ),
                            )
                          : Icon(
                              hasCloudSession
                                  ? (syncError != null
                                        ? Icons.sync_problem_rounded
                                        : Icons.cloud_done_rounded)
                                  : Icons.cloud_off_rounded,
                              color: hasCloudSession
                                  ? (syncError != null
                                        ? AppColors.error
                                        : AppDecorations.onLime(context))
                                  : Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                            ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hasCloudSession
                                ? (cloudUser.email ??
                                      state.profile?.email ??
                                      (context.tr.isEnglish
                                          ? 'Connected account'
                                          : 'Cuenta conectada'))
                                : context.tr.localModeTitle,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            hasCloudSession
                                ? syncSubtitle
                                : context.tr.localModeSubtitle,
                            style: TextStyle(
                              fontSize: 12,
                              color: syncError != null
                                  ? AppColors.error
                                  : Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                              fontWeight: syncError != null
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.md),
                if (hasCloudSession) ...[
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          onPressed: (isSyncing || _deletingAccount)
                              ? null
                              : () => ref
                                    .read(trazofitControllerProvider.notifier)
                                    .syncWithSupabase(),
                          icon: const Icon(Icons.sync, size: 18),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              context.tr.syncNow,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      OutlinedButton.icon(
                        key: const ValueKey('profile_logout_button'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        onPressed: _deletingAccount
                            ? null
                            : () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text(context.tr.logOutConfirmTitle),
                                    content: Text(context.tr.logOutConfirmMsg),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(ctx).pop(false),
                                        child: Text(context.tr.cancel),
                                      ),
                                      FilledButton(
                                        onPressed: () =>
                                            Navigator.of(ctx).pop(true),
                                        child: Text(context.tr.logOut),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirm == true && context.mounted) {
                                  await ref
                                      .read(trazofitControllerProvider.notifier)
                                      .signOut();
                                  if (context.mounted) {
                                    context.go(AppRoutes.welcome);
                                  }
                                }
                              },
                        icon: const Icon(Icons.logout, size: 18),
                        label: Text(
                          context.tr.logOut,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.xs),
                  _buildDeleteAccountButton(
                    context,
                    hasCloudSession: true,
                    busy: isSyncing || _deletingAccount,
                  ),
                ] else ...[
                  Container(
                    width: double.infinity,
                    decoration: AppDecorations.primaryButtonShadow(context),
                    child: FilledButton.icon(
                      onPressed: _deletingAccount
                          ? null
                          : () => context.push(
                                AppRoutes.auth,
                                extra: {'register': false},
                              ),
                      icon: const Icon(Icons.login_rounded),
                      label: Text(context.tr.logInAction),
                    ),
                  ),
                  if (state.authMode == AuthMode.signedIn) ...[
                    const SizedBox(height: AppSpacing.sm),
                    _buildDeleteAccountButton(
                      context,
                      hasCloudSession: false,
                      busy: _deletingAccount,
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _NotificationsSection extends ConsumerWidget {
  const _NotificationsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trazofitControllerProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final settings = state.notificationSettings;
    final tr = context.tr;
    final iconColor = AppDecorations.accentInk(context);
    final subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(
          title: tr.notificationsSectionTitle,
          subtitle: tr.notificationsSectionSubtitle,
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: AppDecorations.primaryCard(context),
          child: Material(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(Icons.timer_outlined, color: iconColor),
                    title: Text(
                      tr.restTimerNotificationTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    subtitle: Text(
                      tr.restTimerNotificationSubtitle,
                      style: TextStyle(fontSize: 12, color: subtitleColor),
                    ),
                    value: settings.restTimerEnabled,
                    onChanged: (val) {
                      controller.updateNotificationSettings(
                        restTimerEnabled: val,
                      );
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      Icons.fitness_center_outlined,
                      color: iconColor,
                    ),
                    title: Text(
                      tr.dailyTrainingNotificationTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    subtitle: Text(
                      '${tr.dailyTrainingNotificationSubtitle} (${state.profile?.trainingTime ?? '18:30'})',
                      style: TextStyle(fontSize: 12, color: subtitleColor),
                    ),
                    value: settings.dailyTrainingReminderEnabled,
                    onChanged: (val) {
                      controller.updateNotificationSettings(
                        dailyTrainingReminderEnabled: val,
                      );
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      Icons.monitor_weight_outlined,
                      color: iconColor,
                    ),
                    title: Text(
                      tr.weeklyWeightNotificationTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    subtitle: Text(
                      tr.weeklyWeightNotificationSubtitle,
                      style: TextStyle(fontSize: 12, color: subtitleColor),
                    ),
                    value: settings.weeklyWeightReminderEnabled,
                    onChanged: (val) {
                      controller.updateNotificationSettings(
                        weeklyWeightReminderEnabled: val,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

void _showHowNutritionCalculatedSheet(
  BuildContext context,
  UserProfile profile,
  NutritionGoal goal,
) {
  final audit =
      goal.audit ?? NutritionRecommendations.calculate(profile).audit!;
  final tr = context.tr;
  final theme = Theme.of(context);
  final isDark = AppDecorations.isDark(context);
  final sheetBg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
  final borderColor = AppDecorations.tokens(context).border;
  final pctInt = (audit.calorieAdjustmentPct * 100).round();
  final pctText = pctInt == 0 ? '0%' : '${pctInt > 0 ? '+' : ''}$pctInt%';

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      return Container(
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: borderColor, width: 1),
            left: BorderSide(color: borderColor, width: 1),
            right: BorderSide(color: borderColor, width: 1),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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
                      decoration: AppDecorations.iconTile(context, radius: 10),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.calculate_outlined,
                        size: 18,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        tr.howCalculatedTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  decoration: AppDecorations.subtleBox(context, radius: 14),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _CalculationInfoRow(
                        label: tr.bmrLabel,
                        value:
                            '${formatGroupedInt(audit.bmr.round(), isEnglish: tr.isEnglish)} kcal',
                      ),
                      const Divider(height: 16),
                      _CalculationInfoRow(
                        label: tr.activityFactorLabel,
                        value:
                            'x${formatLocaleDecimal(audit.activityFactor, decimals: 2, isEnglish: tr.isEnglish)}',
                      ),
                      const Divider(height: 16),
                      _CalculationInfoRow(
                        label: tr.tdeeLabel,
                        value:
                            '${formatGroupedInt(audit.tdee.round(), isEnglish: tr.isEnglish)} kcal',
                      ),
                      const Divider(height: 16),
                      _CalculationInfoRow(
                        label: tr.calorieAdjustmentLabel,
                        value: pctText,
                      ),
                      const Divider(height: 16),
                      _CalculationInfoRow(
                        label: tr.targetProtein,
                        value:
                            '${formatLocaleDecimal(audit.proteinMultiplierGPerKg, isEnglish: tr.isEnglish)} g/kg (${formatLocaleDecimal(audit.proteinReferenceWeightKg, isEnglish: tr.isEnglish)} kg)',
                      ),
                    ],
                  ),
                ),
                if (audit.usedAdjustedProteinWeight) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: AppDecorations.subtleBox(
                      context,
                      color: AppDecorations.accentInk(
                        context,
                      ).withValues(alpha: 0.14),
                      radius: 12,
                    ),
                    child: Text(
                      tr.adjustedWeightProteinNote,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  tr.sourcesTitle,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '• Mifflin-St Jeor (1990) — MB\n'
                  '• NICE NG246 — Déficit energético y manejo ponderal\n'
                  '• ISSN Position Stand — Proteína (${formatLocaleDecimal(audit.proteinMultiplierGPerKg, isEnglish: tr.isEnglish)} g/kg)\n'
                  '• EFSA Dietary Reference Values — Grasas 25% (rango 20–35%)',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: AppDecorations.subtleBox(context, radius: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.health_and_safety_outlined,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tr.nutritionDisclaimer,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _CalculationInfoRow extends StatelessWidget {
  const _CalculationInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
        const SizedBox(width: 8),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
