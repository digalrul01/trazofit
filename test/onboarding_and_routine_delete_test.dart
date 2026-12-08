import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/app.dart';
import 'package:trazofit/app/config/app_config.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/data/app_repository.dart';
import 'package:trazofit/core/formatting/app_number_format.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';
import 'package:trazofit/core/nutrition/nutrition_recommendations.dart';
import 'package:trazofit/core/providers/app_providers.dart';
import 'package:trazofit/core/supabase/supabase_sync_service.dart';
import 'package:trazofit/features/auth/presentation/pages/auth_page.dart';
import 'package:trazofit/features/auth/presentation/pages/welcome_page.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/home/presentation/pages/home_page.dart';
import 'package:trazofit/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:trazofit/features/routines/presentation/pages/routines_pages.dart';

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

class _FakeNotificationService implements NotificationService {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Onboarding macro recommendations & sync defaults', () {
    test(
      'NutritionRecommendations calculates transparent targets by gender, weight, frequency and goal',
      () {
        const baseMaleFatLoss = UserProfile(
          id: 'u1',
          email: 'a@b.com',
          displayName: 'Alex',
          username: 'alex',
          bio: '',
          photoUrl: '',
          sex: Sex.male,
          age: 30,
          heightCm: 180,
          weightKg: 80,
          goal: FitnessGoal.fatLoss,
          goalPace: GoalPace.moderate,
          level: TrainingLevel.intermediate,
          activityLevel: ActivityLevel.moderate,
          trainingDaysPerWeek: 4,
          trainingTime: '18:30',
          isPrivate: true,
          onboardingCompleted: false,
        );

        final fatLossGoal = NutritionRecommendations.calculate(baseMaleFatLoss);
        final bulkGoal = NutritionRecommendations.calculate(
          baseMaleFatLoss.copyWith(goal: FitnessGoal.bulk, trainingDaysPerWeek: 5),
        );
        final lighterFemale = NutritionRecommendations.calculate(
          baseMaleFatLoss.copyWith(
            sex: Sex.female,
            age: 26,
            heightCm: 165,
            weightKg: 60,
            goal: FitnessGoal.maintenance,
            trainingDaysPerWeek: 3,
          ),
        );

        expect(fatLossGoal.isCustom, isFalse);
        expect(fatLossGoal.audit, isNotNull);
        expect(fatLossGoal.audit!.proteinMultiplierGPerKg, equals(2.0));
        expect(fatLossGoal.proteinG, equals(160));
        expect(bulkGoal.calories, greaterThan(fatLossGoal.calories));
        expect(bulkGoal.waterMl, greaterThan(fatLossGoal.waterMl));
        expect(fatLossGoal.calories, greaterThan(lighterFemale.calories));
        expect(lighterFemale.proteinG, equals(108));
      },
    );

    test(
      'SupabaseSyncService.resolveProfileSyncDecision keeps onboarding incomplete on first login without remote profile',
      () {
        const baseGoal = NutritionGoal(
          calories: 2000,
          proteinG: 150,
          carbsG: 200,
          fatG: 65,
          waterMl: 2500,
        );
        final firstLogin = SupabaseSyncService.resolveProfileSyncDecision(
          localProfile: null,
          localGoal: baseGoal,
          remoteProfile: null,
          remoteGoal: null,
          userId: 'user-new',
          userEmail: 'nuevo@trazofit.app',
        );
        expect(firstLogin.profile.onboardingCompleted, isFalse);

        final returning = SupabaseSyncService.resolveProfileSyncDecision(
          localProfile: null,
          localGoal: baseGoal,
          remoteProfile: firstLogin.profile.copyWith(
            onboardingCompleted: true,
            updatedAt: DateTime.utc(2026, 12, 1),
          ),
          remoteGoal: baseGoal,
          userId: 'user-new',
          userEmail: 'nuevo@trazofit.app',
        );
        expect(returning.profile.onboardingCompleted, isTrue);
      },
    );

    test(
      'registerWithEmail & signInWithEmail require onboarding until completeOnboarding persists profile & nutritionGoal',
      () async {
        final repo = _InMemoryRepo(AppState.cleanSignedOut());
        final controller = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await controller.load();

        await controller.registerWithEmail('pepefit@trazofit.app', 'secret123');
        expect(controller.state.isAuthenticated, isTrue);
        expect(controller.state.onboardingCompleted, isFalse);

        // First-time signInWithEmail without completed profile also requires onboarding
        await controller.signInWithEmail('firstlogin@trazofit.app', 'secret123');
        expect(controller.state.isAuthenticated, isTrue);
        expect(controller.state.onboardingCompleted, isFalse);

        const customGoal = NutritionGoal(
          calories: 2550,
          proteinG: 175,
          carbsG: 290,
          fatG: 75,
          waterMl: 3200,
          isCustom: true,
        );
        await controller.completeOnboarding(
          displayName: 'Diego',
          sex: Sex.male,
          age: 29,
          heightCm: 178,
          weightKg: 78,
          goal: FitnessGoal.bulk,
          goalPace: GoalPace.gentle,
          level: TrainingLevel.intermediate,
          activityLevel: ActivityLevel.moderate,
          trainingDaysPerWeek: 5,
          trainingTime: '19:00',
          nutritionGoal: customGoal,
        );

        expect(controller.state.onboardingCompleted, isTrue);
        expect(controller.state.profile?.displayName, equals('Diego'));
        expect(controller.state.profile?.sex, equals(Sex.male));
        expect(controller.state.profile?.trainingDaysPerWeek, equals(5));
        expect(controller.state.nutritionGoal.calories, equals(2550));
        expect(controller.state.nutritionGoal.proteinG, equals(175));
        expect(controller.state.nutritionGoal.waterMl, equals(3200));

        final persisted = await repo.load();
        expect(persisted.onboardingCompleted, isTrue);
        expect(persisted.nutritionGoal.calories, equals(2550));
        expect(persisted.bodyMetrics.last.weightKg, equals(78));
      },
    );
  });

  group('Welcome -> Auth -> Onboarding personalization & finish flow', () {
    testWidgets(
      'email signup launches clean white onboarding with Pepe, editable macros, preguntas_fin screen, and never repeats after completion',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final repo = _InMemoryRepo(AppState.cleanSignedOut());
        final controller = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await controller.load();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(
                const AppConfig(
                  supabaseUrl: '',
                  supabaseAnonKey: '',
                  authRedirectUrl: 'trazofit://auth',
                  environment: 'test',
                ),
              ),
              trazofitControllerProvider.overrideWith((ref) => controller),
            ],
            child: const TrazofitApp(),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Welcome screen shows gym Pepe background & email sign up CTA
        expect(find.byType(WelcomePage), findsOneWidget);
        expect(find.text('Registrarse con correo'), findsOneWidget);
        await tester.tap(find.text('Registrarse con correo'));
        await tester.pumpAndSettle();

        // 2. Register with email and password -> goes directly to OnboardingPage
        expect(find.byType(AuthPage), findsOneWidget);
        await tester.enterText(
          find.widgetWithText(TextField, 'Correo electrónico'),
          'nuevo@trazofit.app',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Contraseña (mínimo 6 caracteres)'),
          'secreto123',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Crear cuenta'));
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingPage), findsOneWidget);
        final onboardingScaffold = tester.widget<Scaffold>(
          find.descendant(
            of: find.byType(OnboardingPage),
            matching: find.byType(Scaffold),
          ),
        );
        expect(
          onboardingScaffold.backgroundColor,
          equals(AppTheme.light().scaffoldBackgroundColor),
        );

        // Step 1/4: Baseline details (gender, age, height, weight)
        expect(find.text('Paso 1 de 4'), findsOneWidget);
        await tester.enterText(
          find.widgetWithText(TextField, 'Nombre visible'),
          'Lucia',
        );
        await tester.tap(find.byKey(const ValueKey('onboarding_sex_female')));
        await tester.enterText(
          find.byKey(const ValueKey('onboarding_age_field')),
          '27',
        );
        await tester.enterText(
          find.byKey(const ValueKey('onboarding_height_field')),
          '168',
        );
        await tester.enterText(
          find.byKey(const ValueKey('onboarding_weight_field')),
          '62',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('onboarding_next_btn_0')));
        await tester.pumpAndSettle();

        // Step 2/4: Goal & weekly training frequency
        expect(find.text('Paso 2 de 4'), findsOneWidget);
        await tester.tap(
          find.byKey(const ValueKey('onboarding_goal_fatLoss')),
        );
        await tester.tap(find.byKey(const ValueKey('onboarding_days_4')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('onboarding_next_btn_1')));
        await tester.pumpAndSettle();

        // Step 3/4: Transparent calculated macros + editable targets
        expect(find.text('Paso 3 de 4'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('onboarding_macro_audit_card')),
          findsOneWidget,
        );
        final expectedGoal = NutritionRecommendations.calculate(
          const UserProfile(
            id: 'tmp',
            email: 'nuevo@trazofit.app',
            displayName: 'Lucia',
            username: 'lucia',
            bio: '',
            photoUrl: '',
            sex: Sex.female,
            age: 27,
            heightCm: 168,
            weightKg: 62,
            goal: FitnessGoal.fatLoss,
            goalPace: GoalPace.moderate,
            level: TrainingLevel.intermediate,
            activityLevel: ActivityLevel.moderate,
            trainingDaysPerWeek: 4,
            trainingTime: '18:30',
            isPrivate: true,
            onboardingCompleted: false,
          ),
        );
        expect(find.text('${expectedGoal.calories}'), findsOneWidget);
        expect(find.text('${expectedGoal.proteinG}'), findsOneWidget);

        // User edits calories manually, verifies recalculate resets formula, then sets 1850
        await tester.enterText(
          find.byKey(const ValueKey('onboarding_calories_field')),
          '1850',
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('onboarding_recalculate_btn')),
        );
        await tester.pumpAndSettle();
        expect(find.text('${expectedGoal.calories}'), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('onboarding_calories_field')),
          '1850',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('onboarding_next_btn_2')));
        await tester.pumpAndSettle();

        // Step 4/4: Final preguntas_fin screen
        expect(
          find.byKey(const ValueKey('onboarding_finish_step')),
          findsOneWidget,
        );
        expect(find.text('PLAN LISTO'), findsOneWidget);
        expect(find.text('¡Todo listo, Lucia!'), findsOneWidget);
        expect(
          find.text('${formatGroupedInt(1850, isEnglish: false)} kcal'),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey('onboarding_continue_to_app_btn')),
        );
        await tester.pumpAndSettle();

        // Arrives at HomePage with completed onboarding & saved profile
        expect(find.byType(HomePage), findsOneWidget);
        expect(controller.state.onboardingCompleted, isTrue);
        expect(controller.state.profile?.sex, equals(Sex.female));
        expect(controller.state.profile?.weightKg, equals(62));
        expect(controller.state.nutritionGoal.calories, equals(1850));

        // Cold relaunch loading persisted state from repo does NOT repeat onboarding
        final relaunchController = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await relaunchController.load();
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('relaunch_after_onboarding'),
            overrides: [
              appConfigProvider.overrideWithValue(
                const AppConfig(
                  supabaseUrl: '',
                  supabaseAnonKey: '',
                  authRedirectUrl: 'trazofit://auth',
                  environment: 'test',
                ),
              ),
              trazofitControllerProvider.overrideWith(
                (ref) => relaunchController,
              ),
            ],
            child: const TrazofitApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(OnboardingPage), findsNothing);
        expect(find.byType(HomePage), findsOneWidget);
      },
    );
  });

  group('RoutinesPage quick delete without opening detail', () {
    testWidgets(
      'deletes routine directly from card menu after confirmation and persists change',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final routineA = Routine(
          id: 'r_upper',
          name: 'Torso Superior',
          notes: 'Día A',
          isTemplate: false,
          exercises: const [],
          updatedAt: DateTime(2026, 12, 1),
        );
        final routineB = Routine(
          id: 'r_lower',
          name: 'Pierna Completa',
          notes: 'Día B',
          isTemplate: false,
          exercises: const [],
          updatedAt: DateTime(2026, 12, 1),
        );
        final repo = _InMemoryRepo(
          AppState.seeded().copyWith(routines: [routineA, routineB]),
        );
        final controller = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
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
              locale: const Locale('es'),
              localizationsDelegates: const [
                AppTranslations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('es'), Locale('en')],
              home: const RoutinesPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Torso Superior'), findsOneWidget);
        expect(find.text('Pierna Completa'), findsOneWidget);

        // Open menu on first routine card & cancel -> keeps routine
        await tester.tap(find.byKey(const ValueKey('routine_menu_r_upper')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Eliminar rutina'));
        await tester.pumpAndSettle();
        expect(find.text('¿Eliminar rutina?'), findsOneWidget);
        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();
        expect(find.text('Torso Superior'), findsOneWidget);

        // Open menu again & confirm -> deletes directly from list & persists
        await tester.tap(find.byKey(const ValueKey('routine_menu_r_upper')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Eliminar rutina'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
        await tester.pumpAndSettle();

        expect(find.text('Torso Superior'), findsNothing);
        expect(find.text('Pierna Completa'), findsOneWidget);
        expect(controller.state.routines.map((r) => r.id), equals(['r_lower']));
        final persisted = await repo.load();
        expect(persisted.routines.map((r) => r.id), equals(['r_lower']));
      },
    );
  });
}
