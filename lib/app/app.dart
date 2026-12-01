import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/localization/app_translations.dart';
import '../core/models/app_models.dart';
import '../core/providers/app_providers.dart';
import '../features/home/presentation/controllers/app_controller.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class TrazofitApp extends ConsumerWidget {
  const TrazofitApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final state = ref.watch(trazofitControllerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final language =
        state.profile?.exerciseLanguage ?? ExerciseCatalogLanguage.spanish;

    return MaterialApp.router(
      title: 'Trazofit',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
      locale: Locale(language.code),
      supportedLocales: const [
        Locale('es'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        AppTranslations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
