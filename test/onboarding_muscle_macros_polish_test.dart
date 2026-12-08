import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/app.dart';
import 'package:trazofit/app/config/app_config.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/data/app_repository.dart';
import 'package:trazofit/core/import/import_file_service.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';
import 'package:trazofit/core/providers/app_providers.dart';
import 'package:trazofit/core/widgets/muscle_map_widget.dart';
import 'package:trazofit/core/workout/muscle_heatmap_logic.dart';
import 'package:trazofit/features/history/presentation/pages/history_page.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/home/presentation/pages/home_page.dart';
import 'package:trazofit/features/nutrition/presentation/pages/nutrition_page.dart';
import 'package:trazofit/features/onboarding/presentation/pages/hevy_import_page.dart';
import 'package:trazofit/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:trazofit/features/profile/presentation/pages/profile_page.dart';
import 'package:trazofit/features/routines/presentation/pages/routines_pages.dart';

class _InMemoryRepo implements AppRepository {
  _InMemoryRepo(this.stored);

  AppState stored;

  @override
  Future<AppState> load() async => stored;

  @override
  Future<void> save(AppState state) async {
    stored = state;
  }

  @override
  Future<void> clear() async {
    stored = AppState.cleanSignedOut();
  }
}

class _FakeNotificationService implements NotificationService {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Onboarding Steps 1, 3, 4 & Hevy flow', () {
    testWidgets(
      'Steps 1 and 4 omit Pepe image, Step 3 shows complete non-truncated ES/EN labels, and Hevy import stays inside onboarding until user finishes',
      (tester) async {
        tester.view.physicalSize = const Size(720, 1480); // 360dp wide x 740dp tall
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final baseProfile = const UserProfile(
          id: 'u-onboard',
          email: 'athlete@trazofit.app',
          displayName: 'Sofia',
          username: 'sofia',
          bio: '',
          photoUrl: '',
          sex: Sex.female,
          age: 26,
          heightCm: 166,
          weightKg: 60,
          goal: FitnessGoal.fatLoss,
          level: TrainingLevel.intermediate,
          activityLevel: ActivityLevel.moderate,
          trainingDaysPerWeek: 4,
          trainingTime: '18:30',
          isPrivate: true,
          onboardingCompleted: false,
        );
        final repo = _InMemoryRepo(
          AppState.seeded().copyWith(
            authMode: AuthMode.signedIn,
            bootstrapped: true,
            profile: baseProfile,
            completedSessions: const [],
          ),
        );
        final controller = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await controller.load();

        const sampleCsv = '''
title,start_time,end_time,exercise_title,set_index,set_type,weight_kg,reps
Empuje A,1 Dec 2026 18:00,1 Dec 2026 18:45,Barbell Bench Press,0,warmup,40,10
Empuje A,1 Dec 2026 18:00,1 Dec 2026 18:45,Barbell Bench Press,1,normal,80,8
''';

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
              importFilePickerProvider.overrideWithValue(({
                List<String> allowedExtensions = const ['csv', 'json'],
              }) async {
                return const PickedImportFile(
                  filename: 'workouts.csv',
                  content: sampleCsv,
                  extension: 'csv',
                );
              }),
            ],
            child: const TrazofitApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Step 1: No Pepe image banner, clean Personaliza TrazoFit header
        expect(find.byType(OnboardingPage), findsOneWidget);
        expect(find.text('Personaliza TrazoFit'), findsOneWidget);
        expect(find.byType(Image), findsNothing);

        await tester.tap(find.byKey(const ValueKey('onboarding_next_btn_0')));
        await tester.pumpAndSettle();

        // Step 2 -> Step 3
        await tester.tap(find.byKey(const ValueKey('onboarding_next_btn_1')));
        await tester.pumpAndSettle();

        // Step 3: Clean full labels (never "Proteína objetivo (g)")
        expect(find.text('Calorías (kcal)'), findsOneWidget);
        expect(find.text('Proteína (g)'), findsOneWidget);
        expect(find.text('Carbohidratos (g)'), findsOneWidget);
        expect(find.text('Grasas (g)'), findsOneWidget);
        expect(find.text('Proteína objetivo (g)'), findsNothing);
        expect(find.text('Recalcular según mis datos'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const ValueKey('onboarding_next_btn_2')));
        await tester.pumpAndSettle();

        // Step 4: No Pepe_flex image, onboarding still active
        expect(
          find.byKey(const ValueKey('onboarding_finish_step')),
          findsOneWidget,
        );
        expect(find.byType(Image), findsNothing);
        expect(controller.state.onboardingCompleted, isFalse);

        // Tap "¿Vienes de Hevy? Importar datos": MUST open HevyImportPage
        // WITHOUT completing onboarding or jumping prematurely to HomePage!
        final hevyBtn = find.byKey(const ValueKey('onboarding_import_hevy_btn'));
        await tester.ensureVisible(hevyBtn);
        await tester.pumpAndSettle();
        await tester.tap(hevyBtn);
        await tester.pumpAndSettle();

        expect(find.byType(HevyImportPage), findsOneWidget);
        expect(find.byType(HomePage), findsNothing);
        expect(controller.state.onboardingCompleted, isFalse);

        // Pick & import Hevy file -> returns cleanly to Step 4 of OnboardingPage
        final loadFileBtn = find.byIcon(Icons.upload_file_rounded);
        await tester.ensureVisible(loadFileBtn);
        await tester.pumpAndSettle();
        await tester.tap(loadFileBtn);
        await tester.pumpAndSettle();
        final confirmBtn = find.byIcon(Icons.check_circle_outline);
        await tester.ensureVisible(confirmBtn);
        await tester.pumpAndSettle();
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        expect(controller.state.completedSessions.length, equals(1));
        expect(controller.state.onboardingCompleted, isFalse);
        expect(
          find.byKey(const ValueKey('onboarding_finish_step')),
          findsOneWidget,
        );
        expect(find.byType(HomePage), findsNothing);

        // Explicitly finish onboarding -> now arrives at HomePage
        await tester.tap(
          find.byKey(const ValueKey('onboarding_continue_to_app_btn')),
        );
        await tester.pumpAndSettle();

        expect(controller.state.onboardingCompleted, isTrue);
        expect(find.byType(HomePage), findsOneWidget);
      },
    );

    test('EN translations expose complete Step 3 labels without truncation copy', () {
      final en = AppTranslations(ExerciseCatalogLanguage.english);
      final es = AppTranslations(ExerciseCatalogLanguage.spanish);

      expect(en.onboardingCaloriesFieldLabel, equals('Calories (kcal)'));
      expect(en.onboardingProteinFieldLabel, equals('Protein (g)'));
      expect(en.onboardingCarbsFieldLabel, equals('Carbs (g)'));
      expect(en.onboardingFatsFieldLabel, equals('Fats (g)'));
      expect(en.recalculateFromDataAction, equals('Recalculate from my details'));

      expect(es.onboardingCaloriesFieldLabel, equals('Calorías (kcal)'));
      expect(es.onboardingProteinFieldLabel, equals('Proteína (g)'));
      expect(es.onboardingCarbsFieldLabel, equals('Carbohidratos (g)'));
      expect(es.onboardingFatsFieldLabel, equals('Grasas (g)'));
      expect(es.dailyMacrosMetTitle, isNotEmpty);
      expect(en.dailyMacrosMetTitle, isNotEmpty);
    });
  });

  group('Male & Female anatomical MuscleMap (assets/muscles + TrazoFit green)', () {
    test('buildAnatomyMuscleSvg generates male & female SVGs and colors worked muscles in TrazoFit green', () {
      final maleFront = buildAnatomyMuscleSvg(
        gender: MuscleBodyGender.male,
        side: MuscleBodySide.front,
        isDark: false,
        primarySlugs: const {AnatomySlug.chest},
      );
      final femaleFront = buildAnatomyMuscleSvg(
        gender: MuscleBodyGender.female,
        side: MuscleBodySide.front,
        isDark: false,
        primarySlugs: const {AnatomySlug.chest},
      );
      final femaleBack = buildAnatomyMuscleSvg(
        gender: MuscleBodyGender.female,
        side: MuscleBodySide.back,
        isDark: true,
        heatmapLevels: const {
          AnatomySlug.upperBack: MuscleHeatLevel.high,
          AnatomySlug.gluteal: MuscleHeatLevel.low,
        },
      );

      expect(maleFront, contains('viewBox="0 95 727 1280"'));
      expect(femaleFront, contains('viewBox="0 0 650 1450"'));
      expect(femaleBack, contains('viewBox="823 0 650 1450"'));
      expect(maleFront, contains('fill="#B4F000"'));
      expect(femaleFront, contains('fill="#B4F000"'));
      expect(femaleBack, contains('fill="#B4F000"'));
      expect(femaleBack, contains('fill="#4B610D"'));
      expect(femaleFront, isNot(equals(maleFront)));
    });

    testWidgets(
      'MuscleMapWidget selects silhouette automatically from profile Sex without manual toggle',
      (tester) async {
        final femaleState = AppState.seeded().copyWith(
          profile: AppState.seeded().profile!.copyWith(sex: Sex.female),
        );
        final controller = TrazofitController(
          repository: _InMemoryRepo(femaleState),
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
              home: const Scaffold(
                body: MuscleMapWidget(
                  primaryMuscles: ['Glúteos'],
                  secondaryMuscles: ['Isquiotibiales'],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SvgPicture), findsNWidgets(2));
        expect(
          find.byKey(const ValueKey('muscle_map_gender_male')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('muscle_map_gender_female')),
          findsNothing,
        );

        String currentFrontBytes() {
          final pics =
              tester.widgetList<SvgPicture>(find.byType(SvgPicture)).toList();
          final loader = pics.first.bytesLoader as SvgStringLoader;
          return loader.provideSvg(null);
        }

        // Female silhouette auto-selected from profile.sex == Sex.female
        expect(currentFrontBytes(), contains('viewBox="0 0 650 1450"'));

        // Changing profile sex to male or other automatically switches to male silhouette
        await controller.updateProfile(
          controller.state.profile!.copyWith(sex: Sex.male),
        );
        await tester.pumpAndSettle();
        expect(currentFrontBytes(), contains('viewBox="0 95 727 1280"'));

        await controller.updateProfile(
          controller.state.profile!.copyWith(sex: Sex.other),
        );
        await tester.pumpAndSettle();
        expect(currentFrontBytes(), contains('viewBox="0 95 727 1280"'));
      },
    );

    test('registerMuscleMapLicense exposes MuscleMap MIT license in LicenseRegistry', () async {
      registerMuscleMapLicense();
      final entries = await LicenseRegistry.licenses.toList();
      final match = entries.where(
        (entry) => entry.packages.contains('MuscleMap'),
      );
      expect(match, isNotEmpty);
      final body = match.first.paragraphs.map((p) => p.text).join('\n');
      expect(body, contains('Copyright (c) 2026 Melih Colpan'));
      expect(body, contains('MIT License'));
    });

    testWidgets(
      'RoutinesPage empty state spaces action buttons vertically with zero overflow on 360dp phones',
      (tester) async {
        tester.view.physicalSize = const Size(720, 1280);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final emptyState = AppState.seeded().copyWith(
          authMode: AuthMode.signedIn,
          bootstrapped: true,
          routines: const [],
        );
        final controller = TrazofitController(
          repository: _InMemoryRepo(emptyState),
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

        final genBtn = find.byKey(const ValueKey('routines_open_generator_btn'));
        final tplBtn = find.byKey(const ValueKey('routines_load_template_btn'));
        final createBtn = find.byKey(const ValueKey('routines_create_empty_btn'));
        expect(genBtn, findsOneWidget);
        expect(tplBtn, findsOneWidget);
        expect(createBtn, findsOneWidget);

        final r1 = tester.getRect(genBtn);
        final r2 = tester.getRect(tplBtn);
        final r3 = tester.getRect(createBtn);
        expect(r2.top - r1.bottom, greaterThanOrEqualTo(15.0));
        expect(r3.top - r2.bottom, greaterThanOrEqualTo(15.0));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ProfilePage displays MuscleMap MIT attribution and third-party licenses action',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final state = AppState.seeded().copyWith(
          authMode: AuthMode.signedIn,
          bootstrapped: true,
        );
        final controller = TrazofitController(
          repository: _InMemoryRepo(state),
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
              home: const ProfilePage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final attributionFinder = find.byKey(
          const ValueKey('profile_muscle_map_attribution'),
        );
        await tester.scrollUntilVisible(
          attributionFinder,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(attributionFinder);
        await tester.pumpAndSettle();

        expect(attributionFinder, findsOneWidget);
        expect(find.textContaining('Melih Colpan'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('profile_open_licenses_btn')),
          findsOneWidget,
        );
      },
    );
  });

  group('Daily macro goals completed notification', () {
    test('areDailyMacroTargetsMet checks logged meals and all positive macro goals', () {
      const goal = NutritionGoal(
        calories: 2200,
        proteinG: 150,
        carbsG: 220,
        fatG: 70,
        waterMl: 2500,
      );

      expect(
        areDailyMacroTargetsMet(
          totals: const FoodMacroTotals(
            calories: 2250,
            proteinG: 160,
            carbsG: 230,
            fatG: 75,
          ),
          goal: goal,
          loggedEntriesCount: 0,
        ),
        isFalse,
      );
      expect(
        areDailyMacroTargetsMet(
          totals: const FoodMacroTotals(
            calories: 2100,
            proteinG: 150,
            carbsG: 210,
            fatG: 70,
          ),
          goal: goal,
          loggedEntriesCount: 2,
        ),
        isFalse,
      );
      expect(
        areDailyMacroTargetsMet(
          totals: const FoodMacroTotals(
            calories: 2210,
            proteinG: 150,
            carbsG: 220,
            fatG: 70,
          ),
          goal: goal,
          loggedEntriesCount: 2,
        ),
        isTrue,
      );
    });

    testWidgets(
      'NutritionPage displays macro targets completed banner when met and hides it after editing or deleting a meal',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final state = AppState.seeded().copyWith(
          authMode: AuthMode.signedIn,
          bootstrapped: true,
          foodLogs: const [],
          nutritionGoal: const NutritionGoal(
            calories: 2000,
            proteinG: 100,
            carbsG: 150,
            fatG: 50,
            waterMl: 2500,
          ),
        );
        final controller = TrazofitController(
          repository: _InMemoryRepo(state),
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
              home: const NutritionPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('nutrition_daily_macros_met_banner')),
          findsNothing,
        );

        // Log meal reaching protein >= 100, carbs >= 150, fat >= 50
        await controller.logFood(
          product: const FoodProduct(
            id: 'complete-bowl',
            barcode: '',
            name: 'Bol completo',
            brand: '',
            imageUrl: '',
            caloriesPer100g: 1450,
            proteinPer100g: 105,
            carbsPer100g: 155,
            fatPer100g: 52,
            servingQuantityG: 100,
            servingLabel: '100 g',
          ),
          mealType: MealType.lunch,
          quantityGrams: 100,
          servings: 1,
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('nutrition_daily_macros_met_banner')),
          findsOneWidget,
        );
        expect(
          find.text('Objetivos de macros del día cumplidos'),
          findsOneWidget,
        );

        // Edit meal below target -> banner disappears automatically
        final loggedId = controller.state.foodLogs.single.id;
        await controller.updateFoodLogEntry(
          id: loggedId,
          quantityGrams: 80,
          calories: 1000,
          proteinG: 80,
          carbsG: 155,
          fatG: 52,
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('nutrition_daily_macros_met_banner')),
          findsNothing,
        );

        // Edit back above target, then delete -> appears and disappears cleanly
        await controller.updateFoodLogEntry(
          id: loggedId,
          quantityGrams: 100,
          calories: 1450,
          proteinG: 105,
          carbsG: 155,
          fatG: 52,
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('nutrition_daily_macros_met_banner')),
          findsOneWidget,
        );

        await controller.deleteFoodLog(loggedId);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('nutrition_daily_macros_met_banner')),
          findsNothing,
        );
      },
    );
  });

  group('Routine exercise picker contrast and non-clipping layout', () {
    test(
      'AppTheme ChipThemeData resolves high-contrast label color when selected in light and dark modes',
      () {
        for (final theme in [AppTheme.light(), AppTheme.dark()]) {
          final chipTheme = theme.chipTheme;
          final resolver =
              chipTheme.labelStyle! as WidgetStateProperty<TextStyle>;
          final unselected = resolver.resolve(<WidgetState>{});
          final selected = resolver.resolve({WidgetState.selected});
          expect(unselected.color, isNotNull);
          expect(selected.color, isNotNull);
          expect(selected.color, isNot(equals(chipTheme.selectedColor)));
          expect(chipTheme.checkmarkColor, equals(selected.color));
        }
      },
    );

    testWidgets(
      'RoutineEditorPage exercise search renders long exercise titles without overlap and keeps filter chips readable',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2220);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        const longExercise = Exercise(
          id: 'ex_long_incline',
          name: 'Incline Dumbbell Chest Press Heavy Bench Variation',
          nameTranslations: {
            'es':
                'Press inclinado con mancuernas en banco ajustable a treinta grados',
          },
          muscleGroup: MuscleGroup.chest,
          type: ExerciseType.strength,
          description: '',
          equipment: 'Mancuernas',
          target: 'pectorals',
          instructions: [],
          commonMistakes: [],
          mediaLabel: '',
          primaryMuscles: ['Pectorals'],
        );

        final state = AppState.seeded(
          exercises: const [longExercise],
        ).copyWith(authMode: AuthMode.signedIn, bootstrapped: true);
        final controller = TrazofitController(
          repository: _InMemoryRepo(state),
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
              theme: AppTheme.dark(),
              locale: const Locale('es'),
              localizationsDelegates: const [
                AppTranslations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('es'), Locale('en')],
              home: const RoutineEditorPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Añadir primer ejercicio'));
        await tester.pumpAndSettle();

        final titleFinder = find.text(longExercise.nameForLanguage('es'));
        final subtitleFinder = find.text(
          '${MuscleGroup.chest.label} · Mancuernas',
        );
        expect(titleFinder, findsOneWidget);
        expect(subtitleFinder, findsOneWidget);

        final titleRect = tester.getRect(titleFinder);
        final subtitleRect = tester.getRect(subtitleFinder);
        expect(titleRect.bottom, lessThanOrEqualTo(subtitleRect.top));

        // Tap equipment FilterChip and ensure selected state stays legible and free of overflows
        await tester.tap(find.widgetWithText(FilterChip, 'Mancuernas'));
        await tester.pumpAndSettle();
        expect(titleFinder, findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Post-workout heatmap & Monday–Sunday week reset', () {
    test(
      'calculateWeeklyMuscleHeatmap resets every Monday and maps accented Spanish fallback exercise names',
      () {
        final benchSetSession = WorkoutSession(
          id: 'sun_prev',
          routineId: 'r1',
          routineName: 'Domingo anterior',
          startedAt: DateTime(2026, 12, 6, 19, 0),
          completedAt: DateTime(2026, 12, 6, 19, 45),
          notes: '',
          sets: [
            WorkoutSetEntry(
              id: 's_prev_1',
              exerciseId: 'unknown_triceps',
              exerciseName: 'Extensión de tríceps en polea',
              setNumber: 1,
              isWarmup: false,
              weightKg: 25,
              reps: 12,
              restSeconds: 90,
              completed: true,
              completedAt: DateTime(2026, 12, 6, 19, 30),
            ),
          ],
        );
        final mondaySession = WorkoutSession(
          id: 'mon_curr',
          routineId: 'r1',
          routineName: 'Lunes actual',
          startedAt: DateTime(2026, 12, 7, 8, 30),
          completedAt: DateTime(2026, 12, 7, 9, 15),
          notes: '',
          sets: [
            WorkoutSetEntry(
              id: 's_curr_1',
              exerciseId: 'unknown_triceps',
              exerciseName: 'Extensión de tríceps en polea',
              setNumber: 1,
              isWarmup: false,
              weightKg: 30,
              reps: 10,
              restSeconds: 90,
              completed: true,
              completedAt: DateTime(2026, 12, 7, 9, 0),
            ),
          ],
        );

        // On Sunday night, Sunday workout is in week
        final sundayResult = calculateWeeklyMuscleHeatmap(
          [benchSetSession, mondaySession],
          now: DateTime(2026, 12, 6, 22, 0),
        );
        expect(sundayResult.effectiveSetsCount, equals(1));
        expect(sundayResult.topGroups.first.group, equals(MuscleGroup.triceps));

        // On Monday morning, previous Sunday resets cleanly and Monday session counts
        final mondayResult = calculateWeeklyMuscleHeatmap(
          [benchSetSession, mondaySession],
          now: DateTime(2026, 12, 7, 10, 0),
        );
        expect(mondayResult.effectiveSetsCount, equals(1));
        expect(mondayResult.sessionsCount, equals(1));
        expect(mondayResult.topGroups.first.group, equals(MuscleGroup.triceps));

        // UTC serialized session dates convert cleanly back to local DateTime
        final parsed = WorkoutSession.fromJson({
          ...mondaySession.toJson(),
          'startedAt': mondaySession.startedAt.toUtc().toIso8601String(),
          'completedAt': mondaySession.completedAt!.toUtc().toIso8601String(),
        });
        expect(parsed.startedAt.isUtc, isFalse);
        expect(parsed.completedAt?.isUtc, isFalse);
      },
    );

    testWidgets(
      'Completing a workout immediately updates HistoryPage weekly heatmap with effective sets',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        await tester.runAsync(() => MuscleMapWidget.loadTemplates());

        const chestExercise = Exercise(
          id: 'ex_press',
          name: 'Bench Press',
          nameTranslations: {'es': 'Press de banca'},
          muscleGroup: MuscleGroup.chest,
          type: ExerciseType.strength,
          description: '',
          equipment: 'Barra',
          target: 'pectorals',
          instructions: [],
          commonMistakes: [],
          mediaLabel: '',
          primaryMuscles: ['Pectorals'],
        );
        final routine = Routine(
          id: 'r_push',
          name: 'Empuje rápido',
          notes: '',
          isTemplate: false,
          updatedAt: DateTime(2026, 12, 7),
          exercises: const [
            RoutineExercise(
              id: 're_1',
              exerciseId: 'ex_press',
              order: 0,
              warmupSets: 0,
              workingSets: 2,
              targetReps: 8,
              targetRepsMin: 8,
              targetRepsMax: 8,
              restSeconds: 90,
              notes: '',
            ),
          ],
        );

        final controller = TrazofitController(
          repository: _InMemoryRepo(
            AppState.seeded(
              exercises: const [chestExercise],
            ).copyWith(routines: [routine], completedSessions: const []),
          ),
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await controller.load();
        final active = await controller.startWorkout('r_push');
        expect(active, isNotNull);
        for (final set in active!.sets) {
          await controller.completeWorkoutSet(set.id, 60, 8);
        }
        final finished = await controller.finishWorkout();
        expect(finished, isNotNull);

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
              home: const HistoryPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Mapa muscular semanal (Lun–Dom)'), findsOneWidget);
        expect(find.text('2 series efectivas'), findsOneWidget);
        expect(find.text('Pectorales · 2'), findsOneWidget);
      },
    );

    testWidgets(
      'HistoryPage resets weekly summary every Monday while preserving all past sessions and supports week navigation',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        await tester.runAsync(() => MuscleMapWidget.loadTemplates());

        const chestExercise = Exercise(
          id: 'ex_press',
          name: 'Bench Press',
          nameTranslations: {'es': 'Press de banca'},
          muscleGroup: MuscleGroup.chest,
          type: ExerciseType.strength,
          description: '',
          equipment: 'Barra',
          target: 'pectorals',
          instructions: [],
          commonMistakes: [],
          mediaLabel: '',
          primaryMuscles: ['Pectorals'],
        );

        final thisWeekBounds = calendarWeekBounds(DateTime.now());
        // Saturday 12:00 of the previous Mon–Sun week (strictly before Monday 00:00).
        final previousWeekSaturday =
            thisWeekBounds.start.subtract(const Duration(days: 2)).add(
              const Duration(hours: 12),
            );

        final pastSession = WorkoutSession(
          id: 'past_sat',
          routineId: 'r_push',
          routineName: 'Empuje sábado pasado',
          startedAt: previousWeekSaturday,
          completedAt: previousWeekSaturday.add(const Duration(minutes: 45)),
          notes: '',
          sets: [
            for (var i = 1; i <= 4; i++)
              WorkoutSetEntry(
                id: 'ps_$i',
                exerciseId: 'ex_press',
                exerciseName: 'Press de banca',
                setNumber: i,
                isWarmup: false,
                weightKg: 75,
                reps: 8,
                restSeconds: 90,
                completed: true,
                completedAt: previousWeekSaturday.add(Duration(minutes: i * 5)),
              ),
          ],
        );

        final controller = TrazofitController(
          repository: _InMemoryRepo(
            AppState.seeded(
              exercises: const [chestExercise],
            ).copyWith(completedSessions: [pastSession]),
          ),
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
              home: const HistoryPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Current week resets cleanly to 0 workouts, 0 kg and 0 effective sets
        expect(find.byKey(const ValueKey('history_week_selector')), findsOneWidget);
        expect(find.textContaining('Esta semana (Lun–Dom)'), findsOneWidget);
        expect(find.text('0'), findsOneWidget);
        expect(find.text('0 kg'), findsOneWidget);
        expect(find.text('0 series efectivas'), findsOneWidget);

        final listScrollable = find.descendant(
          of: find.byKey(const ValueKey('history_workouts_list')),
          matching: find.byType(Scrollable),
        );

        // Previous session remains saved & visible in History for consultation
        await tester.scrollUntilVisible(
          find.text('Empuje sábado pasado'),
          200,
          scrollable: listScrollable,
        );
        expect(find.text('Tus sesiones'), findsOneWidget);
        expect(find.text('1 guardadas'), findsOneWidget);
        expect(find.text('Empuje sábado pasado'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('history_week_selector')),
          -200,
          scrollable: listScrollable,
        );

        // Navigate back to previous Monday–Sunday week -> loads prior week metrics & muscles
        await tester.tap(find.byKey(const ValueKey('history_prev_week_btn')));
        await tester.pumpAndSettle();

        expect(find.text('1'), findsOneWidget);
        expect(find.text('2.400 kg'), findsOneWidget);
        expect(find.text('4 series efectivas'), findsOneWidget);
        expect(find.text('Pectorales · 4'), findsOneWidget);

        // Navigate forward returns cleanly to current Monday–Sunday week (reset)
        await tester.tap(find.byKey(const ValueKey('history_next_week_btn')));
        await tester.pumpAndSettle();
        expect(find.text('0 series efectivas'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Empuje sábado pasado'),
          200,
          scrollable: listScrollable,
        );
        expect(find.text('Empuje sábado pasado'), findsOneWidget);
      },
    );
  });

  group('Delete all history & consistent destructive red dialogs', () {
    test(
      'AppTheme colorScheme.error resolves to accessible destructive red in light and dark modes',
      () {
        expect(AppColors.error, equals(AppColors.destructive));
        expect(
          AppTheme.light().colorScheme.error,
          equals(AppColors.destructive),
        );
        expect(AppTheme.light().colorScheme.onError, equals(AppColors.onPrimary));
        expect(
          AppTheme.dark().colorScheme.error,
          equals(AppColors.destructiveDark),
        );
        expect(
          AppTheme.dark().colorScheme.onError,
          equals(AppColors.darkBackground),
        );
      },
    );

    testWidgets(
      'HistoryPage delete all history confirms permanently and uses destructive red on all delete dialogs',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());
        await tester.runAsync(() => MuscleMapWidget.loadTemplates());

        final now = DateTime.now();
        final s1 = WorkoutSession(
          id: 'hist_del_1',
          routineId: 'r1',
          routineName: 'Empuje A',
          startedAt: now.subtract(const Duration(hours: 2)),
          completedAt: now.subtract(const Duration(hours: 1)),
          notes: '',
          sets: [
            WorkoutSetEntry(
              id: 'set_1',
              exerciseId: 'bench',
              exerciseName: 'Press de banca',
              setNumber: 1,
              isWarmup: false,
              weightKg: 80,
              reps: 8,
              restSeconds: 90,
              completed: true,
              completedAt: now.subtract(const Duration(hours: 1)),
            ),
          ],
        );

        final repo = _InMemoryRepo(
          AppState.seeded().copyWith(completedSessions: [s1]),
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
              home: const HistoryPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Single-session delete icon and dialog confirm button use destructive red
        final listScrollable = find.descendant(
          of: find.byKey(const ValueKey('history_workouts_list')),
          matching: find.byType(Scrollable),
        );
        final singleDeleteBtn = find.byKey(
          const ValueKey('delete_history_session_hist_del_1'),
        );
        await tester.scrollUntilVisible(
          singleDeleteBtn,
          200,
          scrollable: listScrollable,
        );
        await tester.ensureVisible(singleDeleteBtn);
        await tester.pumpAndSettle();
        final trashIcon = tester.widget<Icon>(
          find.descendant(
            of: singleDeleteBtn,
            matching: find.byType(Icon),
          ),
        );
        expect(trashIcon.color, equals(AppColors.destructive));

        await tester.tap(singleDeleteBtn);
        await tester.pumpAndSettle();
        expect(find.text('¿Eliminar sesión del historial?'), findsOneWidget);
        final singleConfirmBtn = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Eliminar sesión'),
        );
        expect(
          singleConfirmBtn.style?.backgroundColor?.resolve({}),
          equals(AppColors.destructive),
        );
        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();
        expect(controller.state.completedSessions.length, equals(1));

        // 2. Delete all history menu item & confirm dialog use destructive red
        await tester.tap(find.byKey(const ValueKey('history_more_menu')));
        await tester.pumpAndSettle();
        final menuDeleteAllText = tester.widget<Text>(
          find.text('Borrar todo el historial'),
        );
        expect(menuDeleteAllText.style?.color, equals(AppColors.destructive));
        await tester.tap(
          find.byKey(const ValueKey('history_delete_all_menu_item')),
        );
        await tester.pumpAndSettle();

        expect(find.text('¿Borrar todo el historial?'), findsOneWidget);
        final deleteAllConfirmBtn = tester.widget<FilledButton>(
          find.byKey(const ValueKey('confirm_delete_all_history_btn')),
        );
        expect(
          deleteAllConfirmBtn.style?.backgroundColor?.resolve({}),
          equals(AppColors.destructive),
        );

        // Cancel preserves session
        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();
        expect(controller.state.completedSessions.length, equals(1));

        // Confirm deletes all history from controller & persisted repository
        await tester.tap(find.byKey(const ValueKey('history_more_menu')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('history_delete_all_menu_item')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('confirm_delete_all_history_btn')),
        );
        await tester.pumpAndSettle();

        expect(controller.state.completedSessions, isEmpty);
        final persisted = await repo.load();
        expect(persisted.completedSessions, isEmpty);
      },
    );
  });
}
