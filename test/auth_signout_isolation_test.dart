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
import 'package:trazofit/core/supabase/supabase_sync_service.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/profile/presentation/pages/profile_page.dart';

class _InMemoryRepo implements AppRepository {
  _InMemoryRepo(this.stored);

  AppState stored;
  int clearCalls = 0;

  @override
  Future<AppState> load() async => stored;

  @override
  Future<void> save(AppState state) async {
    stored = state;
  }

  @override
  Future<void> clear() async {
    clearCalls++;
    stored = AppState.cleanSignedOut();
  }
}

class _FakeNotificationService implements NotificationService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _AccountSwitchingFakeSyncService implements SupabaseSyncService {
  _AccountSwitchingFakeSyncService({
    required this.remoteProfile,
    required this.remoteRoutines,
    required this.remoteWeights,
    this.remoteMeals = const [],
    this.remoteSessions = const [],
  });

  UserProfile remoteProfile;
  List<Routine> remoteRoutines;
  List<BodyMetric> remoteWeights;
  List<CustomMeal> remoteMeals;
  List<WorkoutSession> remoteSessions;
  bool activeUser = false;
  AppState? lastReceivedLocalState;

  @override
  bool get hasActiveUser => activeUser;

  @override
  Future<AppState> sync(AppState localState) async {
    lastReceivedLocalState = localState;
    return localState.copyWith(
      profile: remoteProfile,
      nutritionGoal: calculateNutritionGoal(remoteProfile),
      routines: remoteRoutines,
      customMeals: remoteMeals,
      completedSessions: remoteSessions,
      bodyMetrics: remoteWeights,
      lastSyncedAt: DateTime.now(),
      clearSyncError: true,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProfilePageController extends StateNotifier<AppState>
    implements TrazofitController {
  _FakeProfilePageController(super.initialState);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('signOut cleanup and account isolation', () {
    test(
        'signOut() clears routines, meals, workouts, bodyMetrics, waterLogs and profile while keeping device prefs',
        () async {
      const aliceProfile = UserProfile(
        id: 'alice-id',
        email: 'alice@trazofit.app',
        displayName: 'Alice',
        username: 'alice_tf',
        bio: '',
        photoUrl: '',
        sex: Sex.female,
        age: 27,
        heightCm: 168,
        weightKg: 60,
        goal: FitnessGoal.maintenance,
        level: TrainingLevel.intermediate,
        activityLevel: ActivityLevel.moderate,
        trainingDaysPerWeek: 4,
        trainingTime: '18:00',
        isPrivate: true,
        onboardingCompleted: true,
        exerciseLanguage: ExerciseCatalogLanguage.english,
      );

      final accountAState = AppState.seeded().copyWith(
        profile: aliceProfile,
        deviceLanguage: ExerciseCatalogLanguage.english,
        foodScoringMode: FoodScoringMode.fitness,
        routines: [
          Routine(
            id: 'routine-a',
            name: 'Alice Push',
            notes: '',
            isTemplate: false,
            exercises: const [],
            updatedAt: DateTime(2026, 11, 20),
          ),
        ],
        completedSessions: [
          WorkoutSession(
            id: 'session-a',
            routineId: 'routine-a',
            routineName: 'Alice Push',
            startedAt: DateTime(2026, 11, 20, 18),
            completedAt: DateTime(2026, 11, 20, 19),
            sets: const [],
            notes: '',
          ),
        ],
        customMeals: [
          CustomMeal(
            id: 'meal-a',
            name: 'Alice Bowl',
            photoUrl: '',
            localPhotoPath: '',
            notes: '',
            ingredients: const [],
            calories: 550,
            proteinG: 40,
            carbsG: 55,
            fatG: 15,
            createdAt: DateTime(2026, 11, 20),
            isManual: true,
          ),
        ],
        foodLogs: [
          FoodLogEntry(
            id: 'food-a',
            product: const FoodProduct(
              id: 'p1',
              barcode: '',
              name: 'Oats',
              brand: '',
              imageUrl: '',
              caloriesPer100g: 380,
              proteinPer100g: 13,
              carbsPer100g: 68,
              fatPer100g: 7,
              servingQuantityG: 100,
              servingLabel: '100g',
            ),
            loggedAt: DateTime(2026, 11, 20, 8),
            mealType: MealType.breakfast,
            quantityGrams: 100,
            servings: 1,
            calories: 380,
            proteinG: 13,
            carbsG: 68,
            fatG: 7,
          ),
        ],
        bodyMetrics: const [
          BodyMetric(day: '2026-11-20', weightKg: 60.0),
        ],
        waterLogs: const [
          WaterLogEntry(day: '2026-11-20', amountMl: 2000),
        ],
      );

      final repo = _InMemoryRepo(accountAState);
      const bobProfile = UserProfile(
        id: 'bob-id',
        email: 'bob@trazofit.app',
        displayName: 'Bob',
        username: 'bob_tf',
        bio: '',
        photoUrl: '',
        sex: Sex.male,
        age: 32,
        heightCm: 182,
        weightKg: 82,
        goal: FitnessGoal.bulk,
        level: TrainingLevel.advanced,
        activityLevel: ActivityLevel.high,
        trainingDaysPerWeek: 5,
        trainingTime: '19:00',
        isPrivate: true,
        onboardingCompleted: true,
      );
      final fakeSync = _AccountSwitchingFakeSyncService(
        remoteProfile: aliceProfile,
        remoteRoutines: accountAState.routines,
        remoteWeights: accountAState.bodyMetrics,
        remoteMeals: accountAState.customMeals,
        remoteSessions: accountAState.completedSessions,
      );

      final controller = TrazofitController(
        repository: repo,
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
        syncService: fakeSync,
      );

      await controller.load();
      expect(controller.state.profile?.displayName, equals('Alice'));
      expect(controller.state.routines.length, equals(1));
      expect(controller.state.customMeals.length, equals(1));
      expect(controller.state.foodLogs.length, equals(1));
      expect(controller.state.completedSessions.length, equals(1));
      expect(controller.state.bodyMetrics.length, equals(1));

      await controller.signOut();

      expect(controller.state.authMode, equals(AuthMode.signedOut));
      expect(controller.state.profile, isNull);
      expect(controller.state.routines, isEmpty);
      expect(controller.state.customMeals, isEmpty);
      expect(controller.state.foodLogs, isEmpty);
      expect(controller.state.completedSessions, isEmpty);
      expect(controller.state.activeSession, isNull);
      expect(controller.state.bodyMetrics, isEmpty);
      expect(controller.state.waterLogs, isEmpty);
      expect(
        controller.state.deviceLanguage,
        equals(ExerciseCatalogLanguage.english),
      );
      expect(controller.state.foodScoringMode, equals(FoodScoringMode.fitness));
      expect(repo.clearCalls, greaterThanOrEqualTo(1));
      expect(repo.stored.profile, isNull);
      expect(repo.stored.routines, isEmpty);
      expect(repo.stored.customMeals, isEmpty);
      expect(repo.stored.completedSessions, isEmpty);
      expect(repo.stored.bodyMetrics, isEmpty);

      // Signing in with a different account receives zero stale local data.
      fakeSync.remoteProfile = bobProfile;
      fakeSync.remoteRoutines = [
        Routine(
          id: 'routine-b',
          name: 'Bob Pull',
          notes: '',
          isTemplate: false,
          exercises: const [],
          updatedAt: DateTime(2026, 12, 1),
        ),
      ];
      fakeSync.remoteWeights = const [
        BodyMetric(day: '2026-12-01', weightKg: 82.0),
      ];
      fakeSync.remoteMeals = const [];
      fakeSync.remoteSessions = const [];
      fakeSync.activeUser = true;
      await controller.signInWithEmail('bob@trazofit.app', 'secret123');

      expect(fakeSync.lastReceivedLocalState?.profile, isNull);
      expect(fakeSync.lastReceivedLocalState?.routines, isEmpty);
      expect(fakeSync.lastReceivedLocalState?.customMeals, isEmpty);
      expect(fakeSync.lastReceivedLocalState?.completedSessions, isEmpty);
      expect(fakeSync.lastReceivedLocalState?.bodyMetrics, isEmpty);

      expect(controller.state.profile?.displayName, equals('Bob'));
      expect(controller.state.routines.map((r) => r.id), equals(['routine-b']));
      expect(controller.state.customMeals, isEmpty);
      expect(controller.state.completedSessions, isEmpty);
      expect(controller.state.bodyMetrics.single.weightKg, equals(82.0));
    });
  });

  group('ProfilePage unauthenticated cloud card', () {
    testWidgets('displays "Iniciar sesión" button and opens /auth when tapped',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final router = GoRouter(
        initialLocation: AppRoutes.profile,
        routes: [
          GoRoute(
            path: AppRoutes.profile,
            builder: (context, state) => const ProfilePage(),
          ),
          GoRoute(
            path: AppRoutes.auth,
            builder: (context, state) => const Scaffold(
              body: Center(child: Text('AUTH_ROUTE')),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supabaseClientProvider.overrideWithValue(null),
            trazofitControllerProvider.overrideWith(
              (ref) => _FakeProfilePageController(AppState.seeded()),
            ),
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
            supportedLocales: const [
              Locale('es'),
              Locale('en'),
            ],
            routerConfig: router,
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Iniciar sesión'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Iniciar sesión'));
      await tester.pumpAndSettle();
      expect(find.text('Iniciar sesión'), findsOneWidget);

      await tester.tap(find.text('Iniciar sesión'));
      await tester.pumpAndSettle();

      expect(find.text('AUTH_ROUTE'), findsOneWidget);
    });
  });
}
