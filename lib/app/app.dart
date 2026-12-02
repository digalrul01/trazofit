import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/import/incoming_csv_service.dart';
import '../core/localization/app_translations.dart';
import '../core/models/app_models.dart';
import '../core/providers/app_providers.dart';
import '../features/home/presentation/controllers/app_controller.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class TrazofitApp extends ConsumerWidget {
  const TrazofitApp({super.key});

  void _routeIncomingCsvIfReady(
    WidgetRef ref,
    GoRouter router,
    AppState appState,
    IncomingCsvPayload? payload,
  ) {
    if (payload == null || !payload.isNotEmpty) return;
    if (!appState.bootstrapped || appState.authMode != AuthMode.signedIn) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final current = ref.read(incomingCsvProvider);
      if (current == null || !current.isNotEmpty) return;
      final location = router.routeInformationProvider.value.uri.path;
      if (location == AppRoutes.hevyImport) {
        // Already on HevyImportPage: page listener consumes and updates live.
        return;
      }
      ref.read(incomingCsvProvider.notifier).clear();
      router.push(
        AppRoutes.hevyImport,
        extra: {
          'initialCsv': current.csvContent,
          'filename': current.filename,
        },
      );
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final state = ref.watch(trazofitControllerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final language = state.profile?.exerciseLanguage ?? state.deviceLanguage;
    final incomingCsv = ref.watch(incomingCsvProvider);

    _routeIncomingCsvIfReady(ref, router, state, incomingCsv);
    ref.listen<IncomingCsvPayload?>(incomingCsvProvider, (_, next) {
      _routeIncomingCsvIfReady(ref, router, ref.read(trazofitControllerProvider), next);
    });
    ref.listen<AppState>(trazofitControllerProvider, (_, next) {
      _routeIncomingCsvIfReady(ref, router, next, ref.read(incomingCsvProvider));
    });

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
