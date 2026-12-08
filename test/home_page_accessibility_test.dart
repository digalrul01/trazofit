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

AppState _stateWithMonthlyBanner({
  required ExerciseCatalogLanguage lang,
  bool withActiveSession = false,
}) {
  final now = DateTime.now();
  final prevMonth = DateTime(now.year, now.month - 1, 10, 18);
  final base = AppState.seeded();
  return base.copyWith(
    deviceLanguage: lang,
    profile: base.profile?.copyWith(exerciseLanguage: lang),
    activeSession: withActiveSession
        ? WorkoutSession(
            id: 'home_a11y_active',
            routineId: 'r_torso',
            routineName: 'Torso Fuerza',
            startedAt: now.subtract(const Duration(minutes: 12)),
            completedAt: null,
            notes: '',
            sets: const [
              WorkoutSetEntry(
                id: 'home_a11y_active_s1',
                exerciseId: 'ex_bench',
                exerciseName: 'Press de banca',
                setNumber: 1,
                isWarmup: false,
                weightKg: 80,
                reps: 8,
                restSeconds: 90,
                completed: false,
                completedAt: null,
              ),
            ],
          )
        : null,
    completedSessions: [
      WorkoutSession(
        id: 'home_a11y_prev',
        routineId: 'r_torso',
        routineName: 'Torso Fuerza',
        startedAt: prevMonth,
        completedAt: prevMonth.add(const Duration(minutes: 45)),
        notes: '',
        sets: [
          WorkoutSetEntry(
            id: 'home_a11y_s1',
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
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('HomePage 360x640 accessibility text scaling', () {
    for (final textScale in [1.3, 2.0]) {
      for (final hasBanner in [false, true]) {
        for (final lang in [
          ExerciseCatalogLanguage.spanish,
          ExerciseCatalogLanguage.english,
        ]) {
          testWidgets(
            'no overflow and all content reachable via scroll at 360x640 (scale=$textScale, banner=$hasBanner, lang=${lang.code})',
            (tester) async {
              tester.view.physicalSize = const Size(360, 640);
              tester.view.devicePixelRatio = 1.0;
              addTearDown(() {
                tester.view.resetPhysicalSize();
                tester.view.resetDevicePixelRatio();
              });

              final initialState = hasBanner
                  ? _stateWithMonthlyBanner(lang: lang)
                  : AppState.seeded().copyWith(
                      deviceLanguage: lang,
                      profile: AppState.seeded().profile?.copyWith(
                        exerciseLanguage: lang,
                      ),
                    );
              final controller = TrazofitController(
                repository: _InMemoryRepo(initialState),
                notifications: _NoopNotifications(),
                supabaseClient: null,
                authRedirectUrl: 'trazofit://auth',
              );
              await controller.load();

              await tester.pumpWidget(
                ProviderScope(
                  overrides: [
                    trazofitControllerProvider.overrideWith((ref) => controller),
                  ],
                  child: MaterialApp(
                    theme: AppTheme.light(),
                    locale: Locale(lang.code),
                    localizationsDelegates: const [
                      AppTranslations.delegate,
                      GlobalMaterialLocalizations.delegate,
                      GlobalWidgetsLocalizations.delegate,
                      GlobalCupertinoLocalizations.delegate,
                    ],
                    supportedLocales: const [Locale('es'), Locale('en')],
                    builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(
                        context,
                      ).copyWith(textScaler: TextScaler.linear(textScale)),
                      child: child!,
                    ),
                    home: const HomePage(),
                  ),
                ),
              );
              await tester.pumpAndSettle();

              expect(tester.takeException(), isNull);

              final scrollableFinder = find.descendant(
                of: find.byKey(const ValueKey('home_scroll_view')),
                matching: find.byType(Scrollable),
              );

              final scrollable = tester.state<ScrollableState>(scrollableFinder);
              final scrollWidget = tester.widget<SingleChildScrollView>(
                find.byKey(const ValueKey('home_scroll_view')),
              );
              if (scrollable.position.maxScrollExtent > 0.5) {
                expect(
                  scrollWidget.physics,
                  isNot(isA<NeverScrollableScrollPhysics>()),
                );
              }

              await tester.scrollUntilVisible(
                find.byKey(const ValueKey('home_start_workout_action')),
                120,
                scrollable: scrollableFinder,
              );
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);

              await tester.scrollUntilVisible(
                find.byKey(const ValueKey('home_nutrition_card')),
                120,
                scrollable: scrollableFinder,
              );
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);

              final nutritionRect = tester.getRect(
                find.byKey(const ValueKey('home_nutrition_card')),
              );
              final weightRect = tester.getRect(
                find.byKey(const ValueKey('home_weight_card')),
              );
              expect(nutritionRect.top, greaterThanOrEqualTo(0));
              expect(nutritionRect.bottom, lessThanOrEqualTo(640));
              expect(weightRect.top, greaterThanOrEqualTo(0));
              expect(weightRect.bottom, lessThanOrEqualTo(640));

              await tester.scrollUntilVisible(
                find.byKey(const ValueKey('home_initials_avatar')),
                -120,
                scrollable: scrollableFinder,
              );
              await tester.pumpAndSettle();
              expect(
                tester.getRect(find.byKey(const ValueKey('home_initials_avatar'))).top,
                greaterThanOrEqualTo(0),
              );
            },
          );
        }
      }

      testWidgets(
        'HomePage inside AppShell at 360x640 (scale=$textScale) has zero overflow and scrolls past floating nav bar',
        (tester) async {
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final notifications = _NoopNotifications();
          final controller = TrazofitController(
            repository: _InMemoryRepo(
              _stateWithMonthlyBanner(
                lang: ExerciseCatalogLanguage.spanish,
                withActiveSession: true,
              ),
            ),
            notifications: notifications,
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
                notificationServiceProvider.overrideWithValue(notifications),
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
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(textScale)),
                  child: child!,
                ),
                routerConfig: router,
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          expect(tester.takeException(), isNull);

          final scrollableFinder = find.descendant(
            of: find.byKey(const ValueKey('home_scroll_view')),
            matching: find.byType(Scrollable),
          );
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('home_weight_card')),
            120,
            scrollable: scrollableFinder,
          );
          await tester.pump();
          expect(tester.takeException(), isNull);

          final miniBarTop = tester
              .getRect(find.byKey(const ValueKey('active_workout_mini_status')))
              .top;
          final weightRect = tester.getRect(
            find.byKey(const ValueKey('home_weight_card')),
          );
          expect(weightRect.bottom, lessThanOrEqualTo(miniBarTop));
        },
      );
    }
  });
}
