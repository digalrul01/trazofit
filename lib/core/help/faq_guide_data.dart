import 'package:flutter/material.dart';

import '../localization/app_translations.dart';

/// User archetypes used to filter TrazoFit's FAQ & practical guide.
enum FaqUserProfile {
  beginner,
  weightControl,
  advanced,
  busySchedule,
}

/// Single question & answer item inside a user-profile guide section.
class FaqEntry {
  const FaqEntry({
    required this.question,
    required this.answer,
  });

  final String question;
  final String answer;
}

/// Profile-specific section grouping related questions and workflow tips.
class FaqCategory {
  const FaqCategory({
    required this.profile,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.entries,
  });

  final FaqUserProfile profile;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<FaqEntry> entries;
}

/// Builds the localized (ES/EN) FAQ categories tailored to each user profile.
List<FaqCategory> buildUserProfileFaqCategories(AppTranslations tr) {
  return [
    FaqCategory(
      profile: FaqUserProfile.beginner,
      title: tr.faqProfileBeginnerTitle,
      subtitle: tr.faqProfileBeginnerSubtitle,
      icon: Icons.school_outlined,
      entries: [
        FaqEntry(question: tr.faqQ1Beginner, answer: tr.faqA1Beginner),
        FaqEntry(question: tr.faqQ2Beginner, answer: tr.faqA2Beginner),
        FaqEntry(question: tr.faqQ3Beginner, answer: tr.faqA3Beginner),
      ],
    ),
    FaqCategory(
      profile: FaqUserProfile.weightControl,
      title: tr.faqProfileWeightTitle,
      subtitle: tr.faqProfileWeightSubtitle,
      icon: Icons.monitor_weight_outlined,
      entries: [
        FaqEntry(question: tr.faqQ1Weight, answer: tr.faqA1Weight),
        FaqEntry(question: tr.faqQ2Weight, answer: tr.faqA2Weight),
        FaqEntry(question: tr.faqQ3Weight, answer: tr.faqA3Weight),
      ],
    ),
    FaqCategory(
      profile: FaqUserProfile.advanced,
      title: tr.faqProfileAdvancedTitle,
      subtitle: tr.faqProfileAdvancedSubtitle,
      icon: Icons.insights_rounded,
      entries: [
        FaqEntry(question: tr.faqQ1Advanced, answer: tr.faqA1Advanced),
        FaqEntry(question: tr.faqQ2Advanced, answer: tr.faqA2Advanced),
        FaqEntry(question: tr.faqQ3Advanced, answer: tr.faqA3Advanced),
      ],
    ),
    FaqCategory(
      profile: FaqUserProfile.busySchedule,
      title: tr.faqProfileBusyTitle,
      subtitle: tr.faqProfileBusySubtitle,
      icon: Icons.bolt_rounded,
      entries: [
        FaqEntry(question: tr.faqQ1Busy, answer: tr.faqA1Busy),
        FaqEntry(question: tr.faqQ2Busy, answer: tr.faqA2Busy),
        FaqEntry(question: tr.faqQ3Busy, answer: tr.faqA3Busy),
      ],
    ),
  ];
}
