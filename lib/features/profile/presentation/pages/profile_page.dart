import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trazofitControllerProvider);
    final profile = state.profile;
    final nutritionGoal = state.nutritionGoal;

    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Perfil y Ajustes')),
        body: const EmptyState(
          title: 'Sin perfil',
          message: 'No se encontraron datos del perfil.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil y Ajustes'),
        actions: [
          IconButton(
            tooltip: 'Editar perfil',
            onPressed: () => context.push(AppRoutes.editProfile),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Row(
              children: [
                _ProfileAvatar(imagePathOrUrl: profile.photoUrl, size: 76),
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
                              color: AppColors.textSecondary,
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
            FilledButton.tonalIcon(
              onPressed: () => context.push(AppRoutes.editProfile),
              icon: const Icon(Icons.tune),
              label: const Text('Editar datos y objetivos'),
            ),
            const SizedBox(height: AppSpacing.xl),
            const AppSectionHeader(
              title: 'Objetivos diarios de nutrición',
              subtitle: 'Macros y calorías calculados para tu objetivo.',
            ),
            const SizedBox(height: AppSpacing.md),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: AppSpacing.sm,
              mainAxisSpacing: AppSpacing.sm,
              childAspectRatio: 1.25,
              children: [
                MetricCard(
                  title: 'Calorías objetivo',
                  value: '${nutritionGoal.calories} kcal',
                  icon: Icons.local_fire_department_outlined,
                ),
                MetricCard(
                  title: 'Proteína objetivo',
                  value: '${nutritionGoal.proteinG} g',
                  icon: Icons.fitness_center_outlined,
                ),
                MetricCard(
                  title: 'Carbohidratos',
                  value: '${nutritionGoal.carbsG} g',
                  icon: Icons.grain_outlined,
                ),
                MetricCard(
                  title: 'Grasas',
                  value: '${nutritionGoal.fatG} g',
                  icon: Icons.opacity_outlined,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            MetricCard(
              title: 'Agua recomendada',
              value: '${nutritionGoal.waterMl} ml',
              icon: Icons.water_drop_outlined,
            ),
            const SizedBox(height: AppSpacing.xl),
            const AppSectionHeader(
              title: 'Datos físicos y entrenamiento',
              subtitle: 'Información base de tu estado físico actual.',
            ),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Column(
                  children: [
                    _SettingRow(
                      icon: Icons.flag_outlined,
                      label: 'Objetivo físico',
                      value: profile.goal.label,
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.monitor_weight_outlined,
                      label: 'Peso actual',
                      value: '${profile.weightKg.toStringAsFixed(1)} kg',
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.height_outlined,
                      label: 'Altura',
                      value: '${profile.heightCm.toStringAsFixed(0)} cm',
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.trending_up_outlined,
                      label: 'Nivel',
                      value: profile.level.label,
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.directions_run_outlined,
                      label: 'Actividad diaria',
                      value: profile.activityLevel.label,
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.calendar_today_outlined,
                      label: 'Días de entreno / semana',
                      value: '${profile.trainingDaysPerWeek} días',
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.schedule_outlined,
                      label: 'Hora habitual',
                      value: profile.trainingTime,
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primaryDark),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
          ),
        ],
      ),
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
  final _picker = ImagePicker();
  Sex _sex = Sex.other;
  FitnessGoal _goal = FitnessGoal.recomposition;
  TrainingLevel _level = TrainingLevel.intermediate;
  ActivityLevel _activityLevel = ActivityLevel.moderate;
  String _photoPath = '';
  bool _savingPhoto = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(trazofitControllerProvider).profile;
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
    _sex = profile?.sex ?? Sex.other;
    _goal = profile?.goal ?? FitnessGoal.recomposition;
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(trazofitControllerProvider).profile;

    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil y objetivos')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Center(
              child: Column(
                children: [
                  _ProfileAvatar(imagePathOrUrl: _photoPath, size: 96),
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
            AppTextField(controller: _bio, label: 'Biografía o notas', maxLines: 3),
            const SizedBox(height: AppSpacing.xl),
            const AppSectionHeader(
              title: 'Datos físicos y objetivos',
              subtitle: 'Al guardar, se recalcularán automáticamente tus calorías y macros.',
            ),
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
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<FitnessGoal>(
              value: _goal,
              decoration: const InputDecoration(labelText: 'Objetivo físico'),
              items: FitnessGoal.values
                  .map((item) => DropdownMenuItem(value: item, child: Text(item.label)))
                  .toList(),
              onChanged: (value) => setState(() => _goal = value ?? _goal),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<TrainingLevel>(
              value: _level,
              decoration: const InputDecoration(labelText: 'Nivel de entrenamiento'),
              items: TrainingLevel.values
                  .map((item) => DropdownMenuItem(value: item, child: Text(item.label)))
                  .toList(),
              onChanged: (value) => setState(() => _level = value ?? _level),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<ActivityLevel>(
              value: _activityLevel,
              decoration: const InputDecoration(labelText: 'Nivel de actividad diaria'),
              items: ActivityLevel.values
                  .map((item) => DropdownMenuItem(value: item, child: Text(item.label)))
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
            FilledButton(
              onPressed: profile == null
                  ? null
                  : () async {
                      await ref.read(trazofitControllerProvider.notifier).updateProfile(
                            profile.copyWith(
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
                              level: _level,
                              activityLevel: _activityLevel,
                              trainingDaysPerWeek:
                                  int.tryParse(_trainingDays.text) ??
                                      profile.trainingDaysPerWeek,
                              trainingTime: _trainingTime.text.trim().isEmpty
                                  ? profile.trainingTime
                                  : _trainingTime.text.trim(),
                              exerciseLanguage: ExerciseCatalogLanguage.spanish,
                              isPrivate: true,
                            ),
                          );
                      if (mounted) {
                        context.pop();
                      }
                    },
              child: const Text('Guardar cambios'),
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
    required this.size,
  });

  final String imagePathOrUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final image = imagePathOrUrl.trim();
    final borderRadius = BorderRadius.circular(size / 2);

    if (image.isEmpty) {
      return PepeMark(size: size);
    }

    if (image.startsWith('http')) {
      return ClipRRect(
        borderRadius: borderRadius,
        child: Image.network(
          image,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => PepeMark(size: size),
        ),
      );
    }

    final file = File(image);
    if (file.existsSync()) {
      return ClipRRect(
        borderRadius: borderRadius,
        child: Image.file(
          file,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => PepeMark(size: size),
        ),
      );
    }

    return PepeMark(size: size);
  }
}
