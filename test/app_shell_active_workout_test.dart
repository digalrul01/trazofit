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
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/home/presentation/pages/app_shell.dart';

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

class _CountingNotifications implements NotificationService {
  int showActiveWorkoutCalls = 0;
  int cancelActiveWorkoutCalls = 0;

  @override
  Future<void> showActiveWorkout({
    required String title,
    required String body,
    DateTime? targetEndTime,
  }) async {
    showActiveWorkoutCalls++;
  }

  @override
  Future<void> cancelActiveWorkout() async {
    cancelActiveWorkoutCalls++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

WorkoutSession _sampleActiveSession() {
  return WorkoutSession(
    id: 'session-1',
    routineId: 'routine-1',
    routineName: 'Push Day',
    startedAt: DateTime(2026, 5, 1, 10, 0),
    completedAt: null,
    notes: '',
    sets: const [
      WorkoutSetEntry(
        id: 'set-1',
        exerciseId: 'bench_press',
        exerciseName: 'Press de banca',
        setNumber: 1,
        isWarmup: false,
        weightKg: 60,
        reps: 8,
        restSeconds: 90,
        completed: false,
        completedAt: null,
      ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildApp({
    required TrazofitController controller,
    required NotificationService notifications,
    required GoRouter router,
    Locale locale = const Locale('es'),
  }) {
    return ProviderScope(
      overrides: [
        notificationServiceProvider.overrideWithValue(notifications),
        trazofitControllerProvider.overrideWith((ref) => controller),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: const [
          AppTranslations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('es'), Locale('en')],
        routerConfig: router,
      ),
    );
  }

  testWidgets(
    'AppShell syncs active workout notification via ref.listen rather than on every build',
    (tester) async {
      final notifications = _CountingNotifications();
      final seeded = AppState.seeded().copyWith(
        activeSession: _sampleActiveSession(),
      );
      final controller = TrazofitController(
        repository: _InMemoryRepo(seeded),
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
                builder: (context, state) => const SizedBox.expand(),
              ),
              GoRoute(
                path: AppRoutes.routines,
                builder: (context, state) => const SizedBox.expand(),
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        buildApp(
          controller: controller,
          notifications: notifications,
          router: router,
        ),
      );
      await tester.pump();
      await tester.pump();

      final initialCalls = notifications.showActiveWorkoutCalls;
      expect(initialCalls, 1);

      // Advance the mini-bar's 1-second ticker and trigger unrelated state
      // rebuilds: notification sync must not re-fire from build().
      await tester.pump(const Duration(seconds: 5));
      await controller.addWater('2026-05-01', 250);
      await tester.pump();
      expect(notifications.showActiveWorkoutCalls, initialCalls);

      // Updating the active workout session triggers ref.listen cleanly.
      await controller.completeWorkoutSet('set-1', 62.5, 8);
      await tester.pump();
      expect(notifications.showActiveWorkoutCalls, greaterThan(initialCalls));

      // Discarding the active session cancels notification via ref.listen.
      final cancelsBefore = notifications.cancelActiveWorkoutCalls;
      await controller.discardWorkout();
      await tester.pump();
      expect(notifications.cancelActiveWorkoutCalls, greaterThan(cancelsBefore));
    },
  );

  testWidgets(
    'Active workout mini-bar displays up arrow icon and localized Semantics label (ES and EN)',
    (tester) async {
      for (final entry in [
        (
          lang: ExerciseCatalogLanguage.spanish,
          locale: const Locale('es'),
          expectedLabel: 'Abrir entrenamiento activo',
        ),
        (
          lang: ExerciseCatalogLanguage.english,
          locale: const Locale('en'),
          expectedLabel: 'Open active workout',
        ),
      ]) {
        final notifications = _CountingNotifications();
        final base = AppState.seeded();
        final seeded = base.copyWith(
          deviceLanguage: entry.lang,
          profile: base.profile?.copyWith(exerciseLanguage: entry.lang),
          activeSession: _sampleActiveSession(),
        );
        final controller = TrazofitController(
          repository: _InMemoryRepo(seeded),
          notifications: notifications,
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await controller.load();

        var openedActiveWorkout = false;
        final router = GoRouter(
          initialLocation: AppRoutes.home,
          routes: [
            ShellRoute(
              builder: (context, state, child) =>
                  AppShell(currentIndex: 0, child: child),
              routes: [
                GoRoute(
                  path: AppRoutes.home,
                  builder: (context, state) => const SizedBox.expand(),
                ),
              ],
            ),
            GoRoute(
              path: AppRoutes.activeWorkout,
              builder: (context, state) {
                openedActiveWorkout = true;
                return const Scaffold(body: Text('Active workout view'));
              },
            ),
          ],
        );

        await tester.pumpWidget(
          buildApp(
            controller: controller,
            notifications: notifications,
            router: router,
            locale: entry.locale,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.byIcon(Icons.keyboard_arrow_up_rounded), findsOneWidget);
        expect(find.byIcon(Icons.open_in_new_rounded), findsNothing);
        expect(find.bySemanticsLabel(entry.expectedLabel), findsOneWidget);

        final miniBarMaterial = tester.widget<Material>(
          find.byKey(const ValueKey('active_workout_mini_bar')),
        );
        expect(miniBarMaterial.color, equals(AppColors.lightBackground));
        final miniBarShape = miniBarMaterial.shape as RoundedRectangleBorder;
        expect(miniBarShape.side.color, equals(AppColors.dataLime));
        expect(miniBarShape.side.width, equals(2.0));

        await tester.tap(find.bySemanticsLabel(entry.expectedLabel));
        await tester.pumpAndSettle();
        expect(openedActiveWorkout, isTrue);
      }
    },
  );
}
