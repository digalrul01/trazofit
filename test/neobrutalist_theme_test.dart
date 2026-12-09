import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/router/app_router.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/data/app_repository.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';
import 'package:trazofit/core/providers/app_providers.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/home/presentation/pages/app_shell.dart';
import 'package:trazofit/features/home/presentation/pages/home_page.dart';
import 'package:trazofit/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:trazofit/features/profile/presentation/pages/profile_page.dart';

class FakeThemeTestController extends StateNotifier<AppState>
    implements TrazofitController {
  FakeThemeTestController(super.initialState);

  @override
  FoodMacroTotals foodTotalsForDay(DateTime date) =>
      const FoodMacroTotals(calories: 0, proteinG: 0, carbsG: 0, fatG: 0);

  @override
  int waterForDay(DateTime date) => 0;

  @override
  List<FoodLogEntry> foodLogsForDay(DateTime date) => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InMemoryRepo implements AppRepository {
  _InMemoryRepo(this.stored);
  AppState stored;

  @override
  Future<void> clear() async => stored = AppState.cleanSignedOut();

  @override
  Future<AppState> load() async => stored;

  @override
  Future<void> save(AppState state) async => stored = state;
}

class _NoopNotifications implements NotificationService {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'AppTheme.light applies monochrome black/white palette tokens and pill geometry with dataLime preserved',
    (tester) async {
      expect(AppColors.lightBackground, equals(const Color(0xFFFFFFFF)));
      expect(AppColors.lightSurface, equals(const Color(0xFFF5F5F4)));
      expect(AppColors.lightBorder, equals(const Color(0xFFE7E5E4)));
      expect(AppColors.ink, equals(const Color(0xFF0A0A0A)));
      expect(AppColors.lightTextSecondary, equals(const Color(0xFF57534E)));
      expect(AppColors.primary, equals(const Color(0xFF0A0A0A)));
      expect(AppColors.primaryDark, equals(const Color(0xFF0A0A0A)));
      expect(AppColors.onPrimary, equals(const Color(0xFFFFFFFF)));
      expect(AppColors.dataLime, equals(const Color(0xFFB4F000)));
      expect(AppColors.protein, equals(const Color(0xFF0A0A0A)));
      expect(AppColors.carbs, equals(const Color(0xFF57534E)));
      expect(AppColors.fat, equals(const Color(0xFFA8A29E)));

      late ThemeData capturedTheme;
      late AppThemeTokens tokens;
      late BoxDecoration cardDecoration;
      late BoxDecoration buttonWrapper;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) {
              capturedTheme = Theme.of(context);
              tokens = AppDecorations.tokens(context);
              cardDecoration = AppDecorations.primaryCard(context);
              buttonWrapper = AppDecorations.primaryButtonShadow(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(capturedTheme.brightness, equals(Brightness.light));
      expect(
        capturedTheme.scaffoldBackgroundColor,
        equals(const Color(0xFFFFFFFF)),
      );
      expect(capturedTheme.cardColor, equals(const Color(0xFFF5F5F4)));
      expect(
        capturedTheme.colorScheme.primary,
        equals(const Color(0xFF0A0A0A)),
      );
      expect(
        capturedTheme.colorScheme.onPrimary,
        equals(const Color(0xFFFFFFFF)),
      );
      expect(
        capturedTheme.colorScheme.onSurface,
        equals(const Color(0xFF0A0A0A)),
      );
      expect(
        capturedTheme.colorScheme.onSurfaceVariant,
        equals(const Color(0xFF57534E)),
      );
      expect(tokens.limeTextAccent, equals(const Color(0xFF0A0A0A)));
      expect(tokens.onLime, equals(const Color(0xFFFFFFFF)));
      expect(tokens.protein, equals(const Color(0xFF0A0A0A)));
      expect(tokens.carbs, equals(const Color(0xFF57534E)));
      expect(tokens.fat, equals(const Color(0xFFA8A29E)));
      final filledStyle = capturedTheme.filledButtonTheme.style!;
      expect(
        filledStyle.backgroundColor?.resolve({}),
        equals(AppColors.primary),
      );
      expect(
        filledStyle.foregroundColor?.resolve({}),
        equals(AppColors.onPrimary),
      );
      expect(
        capturedTheme.switchTheme.trackColor?.resolve({WidgetState.selected}),
        equals(AppColors.primary),
      );
      expect(tokens.floatingBarSelectedBackground, equals(AppColors.primary));

      // Clean 1px hairline border, 20px radius, zero heavy offset shadow.
      expect(
        (cardDecoration.border as Border?)?.top.color,
        equals(const Color(0xFFE7E5E4)),
      );
      expect((cardDecoration.border as Border?)?.top.width, equals(1.0));
      expect(cardDecoration.borderRadius, equals(BorderRadius.circular(20)));
      expect(cardDecoration.boxShadow ?? const [], isEmpty);
      expect(buttonWrapper.boxShadow ?? const [], isEmpty);

      // Pill-shaped buttons & chips with >= 48px minimum button height.
      final filledShape = capturedTheme.filledButtonTheme.style?.shape?.resolve(
        {},
      );
      final outlinedShape = capturedTheme.outlinedButtonTheme.style?.shape
          ?.resolve({});
      final filledMinSize = capturedTheme.filledButtonTheme.style?.minimumSize
          ?.resolve({});
      expect(filledShape, isA<StadiumBorder>());
      expect(outlinedShape, isA<StadiumBorder>());
      expect(capturedTheme.chipTheme.shape, isA<StadiumBorder>());
      expect(filledMinSize?.height, greaterThanOrEqualTo(48));
    },
  );

  test(
    'themeModeProvider defaults to ThemeMode.light and switches to dark/system',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), equals(ThemeMode.light));
      await container
          .read(themeModeProvider.notifier)
          .setThemeMode(ThemeMode.dark);
      expect(container.read(themeModeProvider), equals(ThemeMode.dark));
      await container
          .read(themeModeProvider.notifier)
          .setThemeMode(ThemeMode.system);
      expect(container.read(themeModeProvider), equals(ThemeMode.system));
    },
  );

  testWidgets('AppTheme.dark provides accessible monochrome tokens', (
    tester,
  ) async {
    expect(AppColors.darkBackground, equals(const Color(0xFF0A0A0A)));
    expect(AppColors.darkSurface, equals(const Color(0xFF171717)));
    expect(AppColors.darkBorder, equals(const Color(0xFF262626)));
    expect(AppColors.darkTextPrimary, equals(const Color(0xFFFAFAFA)));
    expect(AppColors.darkTextSecondary, equals(const Color(0xFFA8A29E)));

    late ThemeData capturedTheme;
    late AppThemeTokens tokens;
    late BoxDecoration cardDecoration;
    late BoxDecoration buttonWrapper;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        home: Builder(
          builder: (context) {
            capturedTheme = Theme.of(context);
            tokens = AppDecorations.tokens(context);
            cardDecoration = AppDecorations.primaryCard(context);
            buttonWrapper = AppDecorations.primaryButtonShadow(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(capturedTheme.brightness, equals(Brightness.dark));
    expect(
      capturedTheme.scaffoldBackgroundColor,
      equals(const Color(0xFF0A0A0A)),
    );
    expect(capturedTheme.cardColor, equals(const Color(0xFF171717)));
    expect(capturedTheme.colorScheme.primary, equals(const Color(0xFFFAFAFA)));
    expect(
      capturedTheme.colorScheme.onPrimary,
      equals(const Color(0xFF0A0A0A)),
    );
    expect(
      capturedTheme.colorScheme.onSurface,
      equals(const Color(0xFFFAFAFA)),
    );
    expect(
      capturedTheme.colorScheme.onSurfaceVariant,
      equals(const Color(0xFFA8A29E)),
    );
    expect(tokens.limeTextAccent, equals(const Color(0xFFFAFAFA)));
    expect(tokens.onLime, equals(const Color(0xFF0A0A0A)));
    expect(tokens.protein, equals(AppColors.darkTextPrimary));
    expect(tokens.carbs, equals(AppColors.darkMacroSecondary));
    expect(tokens.fat, equals(AppColors.darkTextSecondary));
    final filledStyle = capturedTheme.filledButtonTheme.style!;
    expect(
      filledStyle.backgroundColor?.resolve({}),
      equals(AppColors.darkTextPrimary),
    );
    expect(
      filledStyle.foregroundColor?.resolve({}),
      equals(AppColors.darkBackground),
    );
    expect(
      capturedTheme.switchTheme.trackColor?.resolve({WidgetState.selected}),
      equals(AppColors.darkTextPrimary),
    );
    expect(
      tokens.floatingBarSelectedBackground,
      equals(AppColors.darkTextPrimary),
    );
    expect(
      (cardDecoration.border as Border?)?.top.color,
      equals(const Color(0xFF262626)),
    );
    expect((cardDecoration.border as Border?)?.top.width, equals(1.0));
    expect(cardDecoration.boxShadow ?? const [], isEmpty);
    expect(buttonWrapper.boxShadow ?? const [], isEmpty);
  });

  testWidgets(
    'AppShell renders floating pill nav bar with 5 tabs (including Perfil) cleanly on narrow viewport and dark mode',
    (tester) async {
      tester.view.physicalSize = const Size(720, 1600); // 360x800 logical
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        final router = GoRouter(
          initialLocation: AppRoutes.home,
          routes: [
            GoRoute(
              path: AppRoutes.home,
              builder: (_, _) => const AppShell(
                currentIndex: 0,
                child: HomePage(),
              ),
            ),
          ],
        );
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey('shell_${mode.name}'),
            overrides: [
              trazofitControllerProvider.overrideWith(
                (ref) => FakeThemeTestController(AppState.seeded()),
              ),
            ],
            child: MaterialApp.router(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: mode,
              locale: const Locale('es'),
              localizationsDelegates: const [
                AppTranslations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('es'), Locale('en')],
              routerConfig: router,
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('TRAZOFIT'), findsOneWidget);
        final pillFinder = find.byKey(const ValueKey('floating_pill_nav_bar'));
        expect(pillFinder, findsOneWidget);
        final pillBox =
            tester.widget<Container>(pillFinder).decoration as BoxDecoration;
        expect(pillBox.borderRadius, equals(BorderRadius.circular(999)));

        expect(
          find.descendant(of: pillFinder, matching: find.text('Inicio')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: pillFinder, matching: find.text('Rutinas')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: pillFinder, matching: find.text('Nutrición')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: pillFinder, matching: find.text('Historial')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: pillFinder, matching: find.text('Perfil')),
          findsOneWidget,
        );

        for (var i = 0; i < 5; i++) {
          final tabSize = tester.getSize(find.byKey(ValueKey('nav_tab_$i')));
          expect(tabSize.height, greaterThanOrEqualTo(48));
        }
      }
    },
  );

  testWidgets(
    'Floating pill nav bar navigates via GoRouter to Perfil tab and persists units across Onboarding and Profile',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final controller = TrazofitController(
        repository: _InMemoryRepo(AppState.seeded()),
        notifications: _NoopNotifications(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await controller.load();

      final router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const AppShell(currentIndex: 0, child: HomePage()),
            ),
          ),
          GoRoute(
            path: AppRoutes.routines,
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const AppShell(
                currentIndex: 1,
                child: Scaffold(body: Center(child: Text('ROUTINES_TAB'))),
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.nutrition,
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const AppShell(
                currentIndex: 2,
                child: Scaffold(body: Center(child: Text('NUTRITION_TAB'))),
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.history,
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const AppShell(
                currentIndex: 3,
                child: Scaffold(body: Center(child: Text('HISTORY_TAB'))),
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.profile,
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const AppShell(currentIndex: 4, child: ProfilePage()),
            ),
          ),
          GoRoute(
            path: AppRoutes.onboarding,
            builder: (context, state) => const OnboardingPage(),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) => controller),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            locale: const Locale('es'),
            localizationsDelegates: const [
              AppTranslations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('es'), Locale('en')],
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Perfil in floating nav bar -> ProfilePage renders inside AppShell (index 4).
      await tester.tap(find.byKey(const ValueKey('nav_tab_4')));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(
        find.byKey(const ValueKey('floating_pill_nav_bar')),
        findsOneWidget,
      );

      // Scroll to Units section in ProfilePage and switch to lbs & mi.
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('profile_units_selector')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('profile_units_selector')),
        findsOneWidget,
      );

      await tester.tap(find.textContaining('lbs'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('mi'));
      await tester.pumpAndSettle();

      expect(controller.state.weightUnit, equals(WeightUnit.lbs));
      expect(controller.state.distanceUnit, equals(DistanceUnit.mi));
      expect(controller.state.profile?.weightUnit, equals(WeightUnit.lbs));
      expect(controller.state.profile?.distanceUnit, equals(DistanceUnit.mi));

      // Also verify non-blocking onboarding units selector works cleanly.
      router.go(AppRoutes.onboarding);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('onboarding_units_selector')),
        findsOneWidget,
      );
      expect(find.text('Peso (lbs)'), findsOneWidget);
      await tester.tap(find.text('kg'));
      await tester.pumpAndSettle();
      expect(controller.state.weightUnit, equals(WeightUnit.kg));
      expect(find.text('Peso (kg)'), findsOneWidget);
    },
  );

  testWidgets(
    'HomePage inside AppShell does not collide with floating pill nav bar on standard phone viewport',
    (tester) async {
      tester.view.physicalSize = const Size(824, 1830);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final controller = TrazofitController(
        repository: _InMemoryRepo(AppState.seeded()),
        notifications: _NoopNotifications(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await controller.load();

      final router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: [
          ShellRoute(
            builder: (context, state, child) =>
                AppShell(currentIndex: 0, child: child),
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) => controller),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light(),
            locale: const Locale('es'),
            localizationsDelegates: const [
              AppTranslations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('es'), Locale('en')],
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final navRect = tester.getRect(
        find.byKey(const ValueKey('floating_pill_nav_bar')),
      );
      final nutritionRect = tester.getRect(
        find.byKey(const ValueKey('home_nutrition_card')),
      );
      final weightRect = tester.getRect(
        find.byKey(const ValueKey('home_weight_card')),
      );

      expect(nutritionRect.bottom, lessThan(navRect.top));
      expect(weightRect.bottom, lessThan(navRect.top));
      expect(navRect.top - nutritionRect.bottom, lessThan(150));
      expect(nutritionRect.height, lessThan(230));

      final scrollWidget = tester.widget<SingleChildScrollView>(
        find.byKey(const ValueKey('home_scroll_view')),
      );
      expect(scrollWidget.physics, isA<NeverScrollableScrollPhysics>());

      // Also verify with an active workout mini-bar AND monthly banner present.
      final now = DateTime.now();
      final prevMonth = DateTime(now.year, now.month - 1, 10, 18);
      final seeded = AppState.seeded();
      final activeController = TrazofitController(
        repository: _InMemoryRepo(
          seeded.copyWith(
            completedSessions: [
              WorkoutSession(
                id: 'shell_prev_session',
                routineId: 'r_torso',
                routineName: 'Torso',
                startedAt: prevMonth,
                completedAt: prevMonth.add(const Duration(minutes: 45)),
                notes: '',
                sets: [
                  WorkoutSetEntry(
                    id: 'shell_prev_s1',
                    exerciseId: 'ex_bench',
                    exerciseName: 'Press de banca',
                    setNumber: 1,
                    isWarmup: false,
                    weightKg: 80,
                    reps: 8,
                    restSeconds: 90,
                    completed: true,
                    completedAt: prevMonth.add(const Duration(minutes: 10)),
                  ),
                ],
              ),
            ],
          ),
        ),
        notifications: _NoopNotifications(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await activeController.load();
      await activeController.startWorkout(seeded.routines.first.id);

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('shell_with_active_mini_bar'),
          overrides: [
            trazofitControllerProvider.overrideWith((ref) => activeController),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light(),
            locale: const Locale('es'),
            localizationsDelegates: const [
              AppTranslations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('es'), Locale('en')],
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final miniBarFinder = find.byKey(
        const ValueKey('active_workout_mini_status'),
      );
      expect(miniBarFinder, findsOneWidget);
      final miniBarTop = tester.getRect(miniBarFinder).top;
      final nutritionWithMini = tester.getRect(
        find.byKey(const ValueKey('home_nutrition_card')),
      );
      final weightWithMini = tester.getRect(
        find.byKey(const ValueKey('home_weight_card')),
      );
      expect(nutritionWithMini.bottom, lessThan(miniBarTop));
      expect(weightWithMini.bottom, lessThan(miniBarTop));
      final scrollWithMini = tester.widget<SingleChildScrollView>(
        find.byKey(const ValueKey('home_scroll_view')),
      );
      expect(scrollWithMini.physics, isA<NeverScrollableScrollPhysics>());
    },
  );
}
