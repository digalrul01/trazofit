import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/import/incoming_csv_service.dart';
import '../core/localization/app_translations.dart';
import '../core/models/app_models.dart';
import '../core/providers/app_providers.dart';
import '../features/home/presentation/controllers/app_controller.dart';
import '../shared/widgets/app_components.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class TrazofitApp extends ConsumerStatefulWidget {
  const TrazofitApp({super.key});

  @override
  ConsumerState<TrazofitApp> createState() => _TrazofitAppState();
}

class _TrazofitAppState extends ConsumerState<TrazofitApp> {
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();
  GoRouter? _observedRouter;
  bool _navigatingToCsv = false;

  @override
  void dispose() {
    _observedRouter?.routerDelegate.removeListener(_onRouterChanged);
    super.dispose();
  }

  void _attachRouterListener(GoRouter router) {
    if (identical(_observedRouter, router)) return;
    _observedRouter?.routerDelegate.removeListener(_onRouterChanged);
    _observedRouter = router;
    router.routerDelegate.addListener(_onRouterChanged);
  }

  void _onRouterChanged() {
    if (!mounted) return;
    final router = _observedRouter;
    if (router == null) return;
    _scheduleIncomingCsvNavigation(
      router,
      ref.read(trazofitControllerProvider),
      ref.read(incomingCsvProvider),
    );
  }

  String _currentLocation(GoRouter router) {
    final config = router.routerDelegate.currentConfiguration;
    if (config.matches.isNotEmpty) {
      return config.matches.last.matchedLocation;
    }
    return config.uri.path;
  }

  void _scheduleIncomingCsvNavigation(
    GoRouter router,
    AppState appState,
    IncomingCsvPayload? payload,
  ) {
    if (_navigatingToCsv || payload == null || !payload.isNotEmpty) return;
    if (!appState.bootstrapped || appState.authMode != AuthMode.signedIn) {
      return;
    }
    final location = _currentLocation(router);
    final blockedRoutes = {
      AppRoutes.welcome,
      AppRoutes.auth,
      AppRoutes.hevyImport,
    };
    if (blockedRoutes.contains(location)) {
      return;
    }

    _navigatingToCsv = true;
    WidgetsBinding.instance.scheduleFrame();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigatingToCsv = false;
      if (!mounted) return;
      final latestState = ref.read(trazofitControllerProvider);
      if (!latestState.bootstrapped ||
          latestState.authMode != AuthMode.signedIn) {
        return;
      }
      final latestLoc = _currentLocation(router);
      if (blockedRoutes.contains(latestLoc)) return;
      final consumed = ref.read(incomingCsvProvider.notifier).consume();
      if (consumed == null || !consumed.isNotEmpty) return;
      router.push(
        AppRoutes.hevyImport,
        extra: {
          'fromOnboarding': !latestState.onboardingCompleted,
          'initialCsv': consumed.csvContent,
          'filename': consumed.filename,
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    _attachRouterListener(router);
    ref.watch(activeWorkoutNotificationSyncProvider);

    final state = ref.watch(trazofitControllerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final language = state.profile?.exerciseLanguage ?? state.deviceLanguage;
    final incomingCsv = ref.watch(incomingCsvProvider);

    _scheduleIncomingCsvNavigation(router, state, incomingCsv);

    ref.listen<IncomingCsvPayload?>(incomingCsvProvider, (_, next) {
      _scheduleIncomingCsvNavigation(
        router,
        ref.read(trazofitControllerProvider),
        next,
      );
    });
    ref.listen<AppState>(trazofitControllerProvider, (_, next) {
      _scheduleIncomingCsvNavigation(
        router,
        next,
        ref.read(incomingCsvProvider),
      );
    });
    ref.listen<ExerciseCatalogLanguage>(
      trazofitControllerProvider.select(
        (s) => s.profile?.exerciseLanguage ?? s.deviceLanguage,
      ),
      (prev, next) {
        if (prev == next) return;
        try {
          ref
              .read(notificationServiceProvider)
              .updateStrings(AppTranslations(next).notificationStrings);
        } catch (_) {}
      },
    );
    ref.listen<int>(
      trazofitControllerProvider.select(
        (s) => s.notificationPermissionPromptCount,
      ),
      (prev, next) {
        if (next <= (prev ?? 0)) return;
        final messenger = _scaffoldMessengerKey.currentState;
        if (messenger == null) return;
        final tr = AppTranslations(
          ref.read(trazofitControllerProvider).profile?.exerciseLanguage ??
              ref.read(trazofitControllerProvider).deviceLanguage,
        );
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(tr.notificationPermissionDeniedWorkoutNotice),
              action: SnackBarAction(
                label: tr.openSettingsAction,
                onPressed: () => unawaited(
                  ref
                      .read(notificationServiceProvider)
                      .openNotificationSettings(),
                ),
              ),
            ),
          );
      },
    );

    return MaterialApp.router(
      title: 'Trazofit',
      scaffoldMessengerKey: _scaffoldMessengerKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) => state.bootstrapped
          ? child ?? const SizedBox.shrink()
          : ColoredBox(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TrazoMark(size: 36),
                    SizedBox(height: 10),
                    TrazoFitWordmark(fontSize: 18),
                  ],
                ),
              ),
            ),
      locale: Locale(language.code),
      supportedLocales: const [Locale('es'), Locale('en')],
      localizationsDelegates: const [
        AppTranslations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
