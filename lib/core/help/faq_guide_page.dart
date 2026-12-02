import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_theme.dart';
import '../localization/app_translations.dart';
import 'faq_guide_data.dart';

/// Neobrutalist "Guía y dudas frecuentes" screen filtered by user profile.
class UserHelpGuidePage extends ConsumerStatefulWidget {
  const UserHelpGuidePage({
    super.key,
    this.initialProfile = FaqUserProfile.beginner,
  });

  final FaqUserProfile initialProfile;

  @override
  ConsumerState<UserHelpGuidePage> createState() => _UserHelpGuidePageState();
}

class _UserHelpGuidePageState extends ConsumerState<UserHelpGuidePage> {
  late FaqUserProfile _selectedProfile;

  @override
  void initState() {
    super.initState();
    _selectedProfile = widget.initialProfile;
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(appTranslationsProvider);
    final theme = Theme.of(context);
    final categories = buildUserProfileFaqCategories(tr);
    final activeCategory = categories.firstWhere(
      (cat) => cat.profile == _selectedProfile,
      orElse: () => categories.first,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(tr.faqGuideTitle.toUpperCase()),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: categories.map((category) {
                final selected = category.profile == _selectedProfile;
                return ChoiceChip(
                  showCheckmark: false,
                  avatar: Icon(
                    category.icon,
                    size: 16,
                    color: selected
                        ? AppColors.ink
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  label: Text(category.title),
                  selected: selected,
                  onSelected: (_) =>
                      setState(() => _selectedProfile = category.profile),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              decoration: AppDecorations.primaryCard(context),
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: AppDecorations.limePill(context, radius: 12),
                    child: Icon(
                      activeCategory.icon,
                      color: AppDecorations.onLime(context),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activeCategory.title,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          activeCategory.subtitle,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ...activeCategory.entries.asMap().entries.map((entry) {
              final index = entry.key + 1;
              final item = entry.value;
              return Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: AppDecorations.primaryCard(context),
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          decoration: AppDecorations.limePill(
                            context,
                            radius: 8,
                          ),
                          child: Text(
                            '$index',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: AppDecorations.onLime(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            item.question,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.sm + 2),
                      decoration: AppDecorations.subtleBox(
                        context,
                        color: AppDecorations.progressTrack(context),
                        radius: 12,
                      ),
                      child: Text(
                        item.answer,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
