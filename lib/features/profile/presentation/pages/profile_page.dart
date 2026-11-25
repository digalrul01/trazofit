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
    final followers = state.friends.where((friend) => friend.followsYou).toList();
    final following = state.friends.where((friend) => friend.following).toList();
    final myPosts = state.workoutPosts
        .where((post) => post.authorId == profile?.id)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (profile == null) {
      return const Scaffold(
        body: EmptyState(title: 'Sin perfil', message: 'Inicia sesión primero.'),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil'),
        actions: [
          IconButton(
            tooltip: 'Feed',
            onPressed: () => context.push(AppRoutes.feed),
            icon: const Icon(Icons.dynamic_feed_outlined),
          ),
          IconButton(
            tooltip: 'Buscar amigos',
            onPressed: () => context.push(AppRoutes.friends),
            icon: const Icon(Icons.group_outlined),
          ),
          IconButton(
            tooltip: 'Editar',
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ProfileAvatar(imagePathOrUrl: profile.photoUrl, size: 88),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.displayName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        '@${profile.username}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        profile.bio.isEmpty
                            ? 'Todavía no has escrito tu bio.'
                            : profile.bio,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: _SocialStatCard(
                    label: 'Seguidores',
                    value: '${followers.length}',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _SocialStatCard(
                    label: 'Seguidos',
                    value: '${following.length}',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _SocialStatCard(
                    label: 'Compartidos',
                    value: '${myPosts.length}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push(AppRoutes.friends),
                    icon: const Icon(Icons.person_search_outlined),
                    label: const Text('Buscar amigos'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push(AppRoutes.feed),
                    icon: const Icon(Icons.dynamic_feed_outlined),
                    label: const Text('Ver feed'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            MetricCard(
              title: 'Objetivo',
              value: profile.goal.label,
              icon: Icons.flag_outlined,
            ),
            const SizedBox(height: AppSpacing.sm),
            MetricCard(
              title: 'Nivel',
              value: profile.level.label,
              icon: Icons.trending_up,
            ),
            const SizedBox(height: AppSpacing.sm),
            MetricCard(
              title: 'Actividad',
              value: profile.activityLevel.label,
              icon: Icons.directions_run,
            ),
            const SizedBox(height: AppSpacing.sm),
            MetricCard(
              title: 'Privacidad',
              value: profile.isPrivate ? 'Privado' : 'Público',
              icon: profile.isPrivate ? Icons.lock_outline : Icons.public,
            ),
            const SizedBox(height: AppSpacing.xl),
            const AppSectionHeader(
              title: 'Gente que sigues',
              subtitle: 'Tu círculo de entreno visible ahora mismo.',
            ),
            const SizedBox(height: AppSpacing.md),
            if (following.isEmpty)
              const Text('Todavía no sigues a nadie.')
            else
              ...following.take(4).map(
                (friend) => _FriendTile(friend: friend),
              ),
            const SizedBox(height: AppSpacing.xl),
            const AppSectionHeader(
              title: 'Entrenos compartidos',
              subtitle: 'Tus sesiones públicas o visibles para amigos.',
            ),
            const SizedBox(height: AppSpacing.md),
            if (myPosts.isEmpty)
              const Text('Aún no has compartido ningún entrenamiento.')
            else
              ...myPosts.take(3).map(
                (post) => _SharedWorkoutTile(post: post),
              ),
            const SizedBox(height: AppSpacing.xl),
            OutlinedButton.icon(
              onPressed: () async {
                await ref.read(trazofitControllerProvider.notifier).logout();
                if (context.mounted) {
                  context.go(AppRoutes.auth);
                }
              },
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
            ),
          ],
        ),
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
  final _picker = ImagePicker();
  Sex _sex = Sex.other;
  FitnessGoal _goal = FitnessGoal.recomposition;
    TrainingLevel _level = TrainingLevel.intermediate;
    ActivityLevel _activityLevel = ActivityLevel.moderate;
    ExerciseCatalogLanguage _exerciseLanguage =
        ExerciseCatalogLanguage.spanish;
    bool _private = true;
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
    _sex = profile?.sex ?? Sex.other;
    _goal = profile?.goal ?? FitnessGoal.recomposition;
    _level = profile?.level ?? TrainingLevel.intermediate;
    _activityLevel = profile?.activityLevel ?? ActivityLevel.moderate;
    _exerciseLanguage =
        profile?.exerciseLanguage ?? ExerciseCatalogLanguage.spanish;
    _private = profile?.isPrivate ?? true;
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(trazofitControllerProvider).profile;

    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Center(
              child: Column(
                children: [
                  _ProfileAvatar(imagePathOrUrl: _photoPath, size: 104),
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
            AppTextField(controller: _name, label: 'Nombre'),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _username, label: 'Username'),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _bio, label: 'Bio', maxLines: 4),
            const SizedBox(height: AppSpacing.xl),
            const AppSectionHeader(
              title: 'Objetivo físico',
              subtitle: 'Estos datos recalculan calorías, macros y agua.',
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
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: AppSpacing.md),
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
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<ExerciseCatalogLanguage>(
              value: _exerciseLanguage,
              decoration: const InputDecoration(
                labelText: 'Idioma del catálogo de ejercicios',
              ),
              items: ExerciseCatalogLanguage.values
                  .map(
                    (item) => DropdownMenuItem(
                      value: item,
                      child: Text(item.label),
                    ),
                  )
                  .toList(),
              onChanged: (value) =>
                  setState(() => _exerciseLanguage = value ?? _exerciseLanguage),
            ),
            const SizedBox(height: AppSpacing.md),
            SwitchListTile(
              value: _private,
              onChanged: (value) => setState(() => _private = value),
              title: const Text('Perfil privado'),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: AppSpacing.lg),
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
                              exerciseLanguage: _exerciseLanguage,
                              isPrivate: _private,
                            ),
                          );
                      if (mounted) {
                        context.pop();
                      }
                    },
              child: const Text('Guardar'),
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

class FriendsSearchPage extends ConsumerStatefulWidget {
  const FriendsSearchPage({super.key});

  @override
  ConsumerState<FriendsSearchPage> createState() => _FriendsSearchPageState();
}

class _FriendsSearchPageState extends ConsumerState<FriendsSearchPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final query = _search.text.trim().toLowerCase();
    final friends = state.friends.where((friend) {
      if (query.isEmpty) {
        return true;
      }
      return friend.displayName.toLowerCase().contains(query) ||
          friend.username.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(AppRoutes.profile),
        ),
        title: const Text('Buscar amigos'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Busca por nombre o @usuario',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const AppSectionHeader(
              title: 'Tu círculo',
              subtitle: 'Sigue y organiza a la gente con la que entrenas.',
            ),
            const SizedBox(height: AppSpacing.md),
            if (friends.isEmpty)
              const EmptyState(
                title: 'Sin resultados',
                message: 'Prueba con otro nombre o con el username.',
              )
            else
              ...friends.map(
                (friend) => _FriendTile(
                  friend: friend,
                  action: SizedBox(
                    width: 110,
                    child: FilledButton.tonal(
                      onPressed: () => controller.toggleFollowFriend(friend.id),
                      child: Text(friend.following ? 'Siguiendo' : 'Seguir'),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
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

class _SocialStatCard extends StatelessWidget {
  const _SocialStatCard({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(value, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _FriendTile extends StatelessWidget {
  const _FriendTile({
    required this.friend,
    this.action,
  });

  final FriendProfile friend;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ListTile(
        leading: _ProfileAvatar(imagePathOrUrl: friend.photoUrl, size: 52),
        title: Text(friend.displayName),
        subtitle: Text('@${friend.username} · ${friend.bio}'),
        trailing: action ??
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (friend.following)
                  const Text(
                    'Sigues',
                    style: TextStyle(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                if (friend.followsYou)
                  const Text(
                    'Te sigue',
                    style: TextStyle(
                      color: AppColors.success,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
              ],
            ),
      ),
    );
  }
}

class _SharedWorkoutTile extends StatelessWidget {
  const _SharedWorkoutTile({required this.post});

  final WorkoutSharePost post;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (post.photoPath.isNotEmpty)
            Image.file(
              File(post.photoPath),
              height: 140,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ListTile(
            title: Text(post.routineName),
            subtitle: Text(
              '${formatDuration(Duration(seconds: post.durationSeconds))} · ${post.volumeKg.round()} kg · ${post.personalRecordCount} PR',
            ),
            trailing: Text(post.privacy.label),
          ),
          if (post.comment.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(post.comment),
              ),
            ),
        ],
      ),
    );
  }
}
