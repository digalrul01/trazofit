import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:trazofit/app/router/app_router.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/data/app_repository.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';
import 'package:trazofit/core/providers/app_providers.dart';
import 'package:trazofit/core/supabase/supabase_sync_service.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/home/presentation/pages/home_page.dart';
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

class _FakeSyncService implements SupabaseSyncService {
  _FakeSyncService({required this.onSync});

  final Future<AppState> Function(AppState localState) onSync;

  @override
  bool get hasActiveUser => true;

  @override
  Future<AppState> sync(AppState localState) => onSync(localState);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ProfileActionFakeController extends StateNotifier<AppState>
    implements TrazofitController {
  _ProfileActionFakeController(
    super.initialState, {
    required this.onDeleteAccount,
  });

  final Future<AccountDeletionResult> Function() onDeleteAccount;
  int deleteCalls = 0;

  @override
  Future<AccountDeletionResult> deleteAccount() async {
    deleteCalls++;
    final res = await onDeleteAccount();
    if (res.isSuccess) {
      state = AppState.cleanSignedOut();
    }
    return res;
  }

  @override
  Future<void> signOut() async {
    state = AppState.cleanSignedOut();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _wrapWithAppRouter({
  required TrazofitController controller,
  required GoRouter router,
  Locale locale = const Locale('es'),
}) {
  return ProviderScope(
    overrides: [
      supabaseClientProvider.overrideWithValue(null),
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Home dashboard progress indicators', () {
    testWidgets('AppTheme disables M3 stop indicator dots and track gaps', (
      tester,
    ) async {
      for (final theme in [AppTheme.light(), AppTheme.dark()]) {
        expect(theme.progressIndicatorTheme.stopIndicatorRadius, equals(0));
        expect(theme.progressIndicatorTheme.trackGap, equals(0));
        expect(
          theme.progressIndicatorTheme.circularTrackPadding,
          equals(EdgeInsets.zero),
        );
      }
    });

    testWidgets(
      'HomePage updates cleanly from 0 meals to >= 1 meal without dot/gap artifacts',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final baseState = AppState.seeded().copyWith(
          authMode: AuthMode.signedIn,
          bootstrapped: true,
          deviceLanguage: ExerciseCatalogLanguage.spanish,
          foodLogs: const [],
          nutritionGoal: const NutritionGoal(
            calories: 2852,
            proteinG: 160,
            carbsG: 320,
            fatG: 80,
            waterMl: 2500,
          ),
        );
        final controller = TrazofitController(
          repository: _InMemoryRepo(baseState),
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await controller.load();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              supabaseClientProvider.overrideWithValue(null),
              trazofitControllerProvider.overrideWith((ref) => controller),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              locale: const Locale('es'),
              localizationsDelegates: const [
                AppTranslations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('es'), Locale('en')],
              home: const HomePage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byKey(const ValueKey('home_calorie_ring')),
            matching: find.text('2.852'),
          ),
          findsOneWidget,
        );
        expect(find.text('0 / 2.852 kcal'), findsOneWidget);
        expect(find.text('0 / 160 g'), findsOneWidget);
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey('home_nutrition_food_count')),
              )
              .data,
          equals('0'),
        );

        final zeroRing = tester.widget<CircularProgressIndicator>(
          find.descendant(
            of: find.byKey(const ValueKey('home_calorie_ring')),
            matching: find.byType(CircularProgressIndicator),
          ),
        );
        expect(zeroRing.strokeCap, equals(StrokeCap.butt));
        expect(zeroRing.trackGap, equals(0));
        expect(zeroRing.padding, equals(EdgeInsets.zero));

        final zeroBars = tester
            .widgetList<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .toList();
        expect(zeroBars.length, equals(3));
        for (final bar in zeroBars) {
          expect(bar.stopIndicatorRadius, equals(0));
          expect(bar.trackGap, equals(0));
        }

        await controller.logFood(
          product: const FoodProduct(
            id: 'chicken-1',
            barcode: '',
            name: 'Pechuga de pollo',
            brand: '',
            imageUrl: '',
            caloriesPer100g: 420,
            proteinPer100g: 32,
            carbsPer100g: 10,
            fatPer100g: 12,
            servingQuantityG: 100,
            servingLabel: '100 g',
          ),
          mealType: MealType.lunch,
          quantityGrams: 100,
          servings: 1,
        );
        await tester.pumpAndSettle();

        expect(find.text('2.432'), findsOneWidget);
        expect(find.text('420 / 2.852 kcal'), findsOneWidget);
        expect(find.text('32 / 160 g'), findsOneWidget);
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey('home_nutrition_food_count')),
              )
              .data,
          equals('1'),
        );

        final activeRing = tester.widget<CircularProgressIndicator>(
          find.descendant(
            of: find.byKey(const ValueKey('home_calorie_ring')),
            matching: find.byType(CircularProgressIndicator),
          ),
        );
        expect(activeRing.strokeCap, equals(StrokeCap.round));
        expect(activeRing.trackGap, equals(0));
        expect(activeRing.padding, equals(EdgeInsets.zero));

        for (final bar in tester.widgetList<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        )) {
          expect(bar.stopIndicatorRadius, equals(0));
          expect(bar.trackGap, equals(0));
        }
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Onboarding guard & Supabase profile sync', () {
    test(
      'isUntouchedServerDefaultProfileRow flags trigger stubs and protects real profiles',
      () {
        final triggerRow = <String, dynamic>{
          'user_id': 'u-new',
          'email': 'nuevo@trazofit.app',
          'display_name': 'nuevo',
          'username': 'nuevo',
          'bio': '',
          'photo_url': '',
          'sex': 'other',
          'age': 28,
          'height_cm': 175,
          'weight_kg': 70,
          'goal': 'recomposition',
          'level': 'intermediate',
          'activity_level': 'moderate',
          'training_days_per_week': 4,
          'calories_goal': 2400,
          'protein_goal_g': 150,
          'carbs_goal_g': 290,
          'fat_goal_g': 70,
          'water_goal_ml': 2600,
          'onboarding_completed': true,
          'nutrition_metadata': null,
          'created_at': '2026-12-08T18:00:00.000Z',
          'updated_at': '2026-12-08T18:00:00.250Z',
        };
        expect(
          SupabaseSyncService.isUntouchedServerDefaultProfileRow(triggerRow),
          isTrue,
        );

        // User who completed onboarding later via the app has metadata & diff.
        expect(
          SupabaseSyncService.isUntouchedServerDefaultProfileRow({
            ...triggerRow,
            'nutrition_metadata': {'isCustom': false},
            'updated_at': '2026-12-08T18:05:00.000Z',
          }),
          isFalse,
        );

        // User who modified weight is not treated as an untouched stub.
        expect(
          SupabaseSyncService.isUntouchedServerDefaultProfileRow({
            ...triggerRow,
            'weight_kg': 74.5,
          }),
          isFalse,
        );
      },
    );

    test(
      'resolveProfileSyncDecision preserves unfinished local onboarding even if remote timestamp is ahead',
      () {
        final localProfile = UserProfile(
          id: 'u-1',
          email: 'new@trazofit.app',
          displayName: 'new',
          username: 'new',
          bio: '',
          photoUrl: '',
          sex: Sex.other,
          age: 28,
          heightCm: 175,
          weightKg: 75,
          goal: FitnessGoal.recomposition,
          level: TrainingLevel.intermediate,
          activityLevel: ActivityLevel.moderate,
          trainingDaysPerWeek: 4,
          trainingTime: '18:30',
          isPrivate: true,
          onboardingCompleted: false,
          exerciseLanguage: ExerciseCatalogLanguage.spanish,
          updatedAt: DateTime.utc(2026, 12, 8, 18, 0, 0),
        );
        final remoteProfile = localProfile.copyWith(
          displayName: 'new',
          onboardingCompleted: false,
          updatedAt: DateTime.utc(2026, 12, 8, 18, 0, 5),
        );
        final decision = SupabaseSyncService.resolveProfileSyncDecision(
          localProfile: localProfile,
          localGoal: calculateNutritionGoal(localProfile),
          remoteProfile: remoteProfile,
          remoteGoal: null,
          userId: 'u-1',
          userEmail: 'new@trazofit.app',
        );

        expect(decision.profile.onboardingCompleted, isFalse);
        expect(decision.shouldPush, isTrue);
      },
    );

    test(
      'registerWithEmail & signInWithEmail emit signedIn state once after sync without flashing onboardingCompleted=true',
      () async {
        final repo = _InMemoryRepo(AppState.cleanSignedOut());
        final syncService = _FakeSyncService(
          onSync: (localState) async {
            return localState.copyWith(
              profile: (localState.profile ??
                      const UserProfile(
                        id: 'u-new',
                        email: 'nuevo@trazofit.app',
                        displayName: 'nuevo',
                        username: 'nuevo',
                        bio: '',
                        photoUrl: '',
                        sex: Sex.other,
                        age: 28,
                        heightCm: 175,
                        weightKg: 70,
                        goal: FitnessGoal.recomposition,
                        level: TrainingLevel.intermediate,
                        activityLevel: ActivityLevel.moderate,
                        trainingDaysPerWeek: 4,
                        trainingTime: '18:30',
                        isPrivate: true,
                        onboardingCompleted: false,
                      ))
                  .copyWith(onboardingCompleted: false),
            );
          },
        );
        final controller = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
          syncService: syncService,
        );
        await controller.load();

        final transitions = <AppState>[];
        final sub = controller.addListener(transitions.add, fireImmediately: false);
        addTearDown(sub);

        await controller.registerWithEmail('nuevo@trazofit.app', 'secret123');

        final signedInTransitions = transitions
            .where((s) => s.authMode == AuthMode.signedIn)
            .toList();
        expect(signedInTransitions.length, equals(1));
        expect(controller.state.onboardingCompleted, isFalse);

        transitions.clear();
        await controller.signOut();
        transitions.clear();

        await controller.signInWithEmail('nuevo@trazofit.app', 'secret123');
        final signInTransitions = transitions
            .where((s) => s.authMode == AuthMode.signedIn)
            .toList();
        expect(signInTransitions.length, equals(1));
        expect(controller.state.onboardingCompleted, isFalse);
      },
    );
  });

  group('Delete account flow & ProfilePage UI', () {
    test(
      'isMissingDeleteAccountRpcError recognizes missing Supabase RPC codes',
      () {
        expect(
          SupabaseSyncService.isMissingDeleteAccountRpcError(
            const PostgrestException(
              message:
                  'Could not find the function public.tf_delete_own_account without parameters in the schema cache',
              code: 'PGRST202',
            ),
          ),
          isTrue,
        );
        expect(
          SupabaseSyncService.isMissingDeleteAccountRpcError(
            const PostgrestException(
              message: 'function public.tf_delete_own_account() does not exist',
              code: '42883',
            ),
          ),
          isTrue,
        );
        expect(
          SupabaseSyncService.isMissingDeleteAccountRpcError(
            const PostgrestException(message: 'network error', code: '500'),
          ),
          isFalse,
        );
      },
    );

    test(
      'deleteAccount() clears all local user state while keeping device prefs',
      () async {
        final baseSeeded = AppState.seeded();
        final seeded = baseSeeded.copyWith(
          authMode: AuthMode.signedIn,
          profile: baseSeeded.profile!.copyWith(
            exerciseLanguage: ExerciseCatalogLanguage.english,
          ),
          deviceLanguage: ExerciseCatalogLanguage.english,
          foodScoringMode: FoodScoringMode.fitness,
        );
        final repo = _InMemoryRepo(seeded);
        final controller = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await controller.load();

        final res = await controller.deleteAccount();

        expect(res.isSuccess, isTrue);
        expect(repo.clearCalls, greaterThanOrEqualTo(1));
        expect(controller.state.authMode, equals(AuthMode.signedOut));
        expect(controller.state.profile, isNull);
        expect(controller.state.routines, isEmpty);
        expect(controller.state.foodLogs, isEmpty);
        expect(
          controller.state.deviceLanguage,
          equals(ExerciseCatalogLanguage.english),
        );
        expect(controller.state.foodScoringMode, equals(FoodScoringMode.fitness));
      },
    );

    testWidgets(
      'ProfilePage shows Delete account in ES, confirms cleanly, and preserves session if server RPC is unavailable',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final controller = _ProfileActionFakeController(
          AppState.seeded().copyWith(
            authMode: AuthMode.signedIn,
            bootstrapped: true,
          ),
          onDeleteAccount: () async => const AccountDeletionResult(
            status: AccountDeletionStatus.authRpcUnavailable,
          ),
        );

        final router = GoRouter(
          initialLocation: AppRoutes.profile,
          routes: [
            GoRoute(
              path: AppRoutes.profile,
              builder: (_, _) => const ProfilePage(),
            ),
            GoRoute(
              path: AppRoutes.welcome,
              builder: (_, _) => const Scaffold(body: Text('WELCOME_ROUTE')),
            ),
          ],
        );

        await tester.pumpWidget(
          _wrapWithAppRouter(controller: controller, router: router),
        );
        await tester.pumpAndSettle();

        final deleteBtn = find.byKey(
          const ValueKey('profile_delete_account_button'),
        );
        await tester.scrollUntilVisible(
          deleteBtn,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(deleteBtn);
        await tester.pumpAndSettle();
        expect(deleteBtn, findsOneWidget);
        expect(find.text('Eliminar cuenta'), findsOneWidget);

        // Cancel preserves account & session.
        await tester.tap(deleteBtn);
        await tester.pumpAndSettle();
        expect(find.text('¿Eliminar datos locales de la cuenta?'), findsOneWidget);
        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();
        expect(controller.deleteCalls, equals(0));
        expect(controller.state.authMode, equals(AuthMode.signedIn));

        // Confirm with unavailable RPC shows honest message & keeps session intact.
        await tester.tap(deleteBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Eliminar definitivamente'));
        await tester.pumpAndSettle();

        expect(controller.deleteCalls, equals(1));
        expect(
          find.textContaining('tf_delete_own_account'),
          findsOneWidget,
        );
        expect(controller.state.authMode, equals(AuthMode.signedIn));
        expect(find.text('WELCOME_ROUTE'), findsNothing);
      },
    );

    testWidgets(
      'ProfilePage Delete account in EN navigates to /welcome after deletion succeeds',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final controller = _ProfileActionFakeController(
          AppState.seeded().copyWith(
            authMode: AuthMode.signedIn,
            bootstrapped: true,
            deviceLanguage: ExerciseCatalogLanguage.english,
          ),
          onDeleteAccount: () async => const AccountDeletionResult(
            status: AccountDeletionStatus.deleted,
          ),
        );

        final router = GoRouter(
          initialLocation: AppRoutes.profile,
          routes: [
            GoRoute(
              path: AppRoutes.profile,
              builder: (_, _) => const ProfilePage(),
            ),
            GoRoute(
              path: AppRoutes.welcome,
              builder: (_, _) => const Scaffold(body: Text('WELCOME_ROUTE')),
            ),
          ],
        );

        await tester.pumpWidget(
          _wrapWithAppRouter(
            controller: controller,
            router: router,
            locale: const Locale('en'),
          ),
        );
        await tester.pumpAndSettle();

        final deleteBtn = find.byKey(
          const ValueKey('profile_delete_account_button'),
        );
        await tester.scrollUntilVisible(
          deleteBtn,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(deleteBtn);
        await tester.pumpAndSettle();
        expect(find.text('Delete account'), findsOneWidget);

        await tester.tap(deleteBtn);
        await tester.pumpAndSettle();
        expect(find.text('Delete local account data?'), findsOneWidget);

        await tester.tap(find.text('Delete permanently'));
        await tester.pumpAndSettle();

        expect(controller.deleteCalls, equals(1));
        expect(controller.state.authMode, equals(AuthMode.signedOut));
        expect(find.text('WELCOME_ROUTE'), findsOneWidget);
      },
    );

    testWidgets(
      'ProfilePage displays error detail cleanly when account deletion fails without clearing session',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final controller = _ProfileActionFakeController(
          AppState.seeded().copyWith(
            authMode: AuthMode.signedIn,
            bootstrapped: true,
          ),
          onDeleteAccount: () async => const AccountDeletionResult(
            status: AccountDeletionStatus.failed,
            errorDetail: '42703: column user_id does not exist',
          ),
        );

        final router = GoRouter(
          initialLocation: AppRoutes.profile,
          routes: [
            GoRoute(
              path: AppRoutes.profile,
              builder: (_, _) => const ProfilePage(),
            ),
            GoRoute(
              path: AppRoutes.welcome,
              builder: (_, _) => const Scaffold(body: Text('WELCOME_ROUTE')),
            ),
          ],
        );

        await tester.pumpWidget(
          _wrapWithAppRouter(controller: controller, router: router),
        );
        await tester.pumpAndSettle();

        final deleteBtn = find.byKey(
          const ValueKey('profile_delete_account_button'),
        );
        await tester.scrollUntilVisible(
          deleteBtn,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(deleteBtn);
        await tester.pumpAndSettle();

        await tester.tap(deleteBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Eliminar definitivamente'));
        await tester.pumpAndSettle();

        expect(controller.deleteCalls, equals(1));
        expect(
          find.textContaining('42703: column user_id does not exist'),
          findsOneWidget,
        );
        expect(controller.state.authMode, equals(AuthMode.signedIn));
      },
    );
  });
}
