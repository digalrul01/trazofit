import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';

class FeedPage extends ConsumerWidget {
  const FeedPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(trazofitControllerProvider.notifier);
    final posts = controller.visibleWorkoutPosts();

    return Scaffold(
      appBar: AppBar(title: const Text('Feed')),
      body: SafeArea(
        child: posts.isEmpty
            ? const EmptyState(
                title: 'Sin actividad compartida',
                message:
                    'Cuando compartas un entrenamiento o sigas a más gente, aparecerá aquí.',
              )
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  const AppSectionHeader(
                    title: 'Actividad de tu círculo',
                    subtitle: 'Entrenos compartidos por ti y por la gente que sigues.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ...posts.map((post) => _WorkoutPostCard(post: post)),
                ],
              ),
      ),
    );
  }
}

class _WorkoutPostCard extends StatelessWidget {
  const _WorkoutPostCard({required this.post});

  final WorkoutSharePost post;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: _Avatar(path: post.authorPhotoUrl),
            title: Text(post.authorName),
            subtitle: Text(
              '@${post.authorUsername} · ${post.createdAt.day}/${post.createdAt.month}/${post.createdAt.year}',
            ),
            trailing: Text(
              post.privacy.label,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          if (post.photoPath.isNotEmpty)
            Image.file(
              File(post.photoPath),
              width: double.infinity,
              height: 180,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  post.routineName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${formatDuration(Duration(seconds: post.durationSeconds))} · ${post.volumeKg.round()} kg · ${post.personalRecordCount} PR',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (post.comment.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(post.comment),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    if (path.trim().isEmpty) {
      return const PepeMark(size: 44);
    }
    final file = File(path);
    if (file.existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Image.file(
          file,
          width: 44,
          height: 44,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const PepeMark(size: 44),
        ),
      );
    }
    if (path.startsWith('http')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Image.network(
          path,
          width: 44,
          height: 44,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const PepeMark(size: 44),
        ),
      );
    }
    return const PepeMark(size: 44);
  }
}
