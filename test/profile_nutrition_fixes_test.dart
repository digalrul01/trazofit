import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/supabase/supabase_sync_service.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/home/presentation/pages/home_page.dart';
import 'package:trazofit/features/nutrition/presentation/pages/nutrition_page.dart';
import 'package:trazofit/features/nutrition/presentation/widgets/add_meal_sheet.dart';
import 'package:trazofit/features/profile/presentation/pages/profile_page.dart';

class _TestController extends StateNotifier<AppState>
    implements TrazofitController {
  _TestController(super.initialState);

  NutritionGoal? lastUpdatedGoal;

  @override
  Future<void> updateNutrition(NutritionGoal goal) async {
    lastUpdatedGoal = goal;
    state = state.copyWith(nutritionGoal: goal);
  }

  @override
  FoodMacroTotals foodTotalsForDay(DateTime date) => const FoodMacroTotals(
    calories: 1450,
    proteinG: 110,
    carbsG: 160,
    fatG: 45,
  );

  @override
  List<FoodLogEntry> foodLogsForDay(DateTime date) => const [];

  @override
  int waterForDay(DateTime date) => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _wrapWithApp(
  Widget child, {
  required _TestController controller,
  ThemeData? theme,
}) {
  return ProviderScope(
    overrides: [trazofitControllerProvider.overrideWith((ref) => controller)],
    child: MaterialApp(
      theme: theme ?? AppTheme.light(),
      locale: const Locale('es'),
      localizationsDelegates: const [
        AppTranslations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('es'), Locale('en')],
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'formatWaterLiters formats ml cleanly with 1-2 decimals (ES comma / EN dot)',
    () {
      expect(formatWaterLiters(0), '0,0 L');
      expect(formatWaterLiters(250), '0,25 L');
      expect(formatWaterLiters(500), '0,5 L');
      expect(formatWaterLiters(1250), '1,25 L');
      expect(formatWaterLiters(3600), '3,6 L');
      expect(formatWaterLiters(3630), '3,63 L');
      expect(formatWaterLiters(1250, isEnglish: true), '1.25 L');
    },
  );

  test('UserProfile serialization preserves updatedAt timestamp', () {
    final ts = DateTime.utc(2026, 5, 10, 14, 30);
    final base = AppState.seeded().profile!.copyWith(
      weightKg: 82.5,
      updatedAt: ts,
    );
    final decoded = UserProfile.fromJson(base.toJson());
    expect(decoded.weightKg, 82.5);
    expect(decoded.updatedAt, ts);
  });

  test(
    'resolveProfileSyncDecision keeps newer local weight & custom macros',
    () {
      final base = AppState.seeded().profile!;
      final olderRemote = base.copyWith(
        displayName: 'Pepe',
        weightKg: 75.0,
        onboardingCompleted: true,
        updatedAt: DateTime.utc(2026, 5, 1, 10, 0),
      );
      final newerLocal = base.copyWith(
        displayName: 'Pepe',
        weightKg: 83.0,
        onboardingCompleted: true,
        updatedAt: DateTime.utc(2026, 5, 2, 12, 0),
      );
      const localCustomGoal = NutritionGoal(
        calories: 2750,
        proteinG: 190,
        carbsG: 310,
        fatG: 80,
        waterMl: 3600,
        isCustom: true,
      );
      const remoteOlderGoal = NutritionGoal(
        calories: 2400,
        proteinG: 150,
        carbsG: 290,
        fatG: 70,
        waterMl: 2600,
      );

      final decision = SupabaseSyncService.resolveProfileSyncDecision(
        localProfile: newerLocal,
        localGoal: localCustomGoal,
        remoteProfile: olderRemote,
        remoteGoal: remoteOlderGoal,
        userId: 'user-1',
      );

      expect(decision.shouldPush, isTrue);
      expect(decision.profile.weightKg, 83.0);
      expect(decision.goal.calories, 2750);
      expect(decision.goal.waterMl, 3600);
    },
  );

  testWidgets('ProfilePage opens quick macro editor modal and saves liters', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final seeded = AppState.seeded();
    final state = seeded.copyWith(
      profile: seeded.profile!.copyWith(weightKg: 80.0),
      nutritionGoal: const NutritionGoal(
        calories: 2500,
        proteinG: 180,
        carbsG: 280,
        fatG: 75,
        waterMl: 3600,
      ),
    );
    final controller = _TestController(state);

    await tester.pumpWidget(
      _wrapWithApp(const ProfilePage(), controller: controller),
    );
    await tester.pumpAndSettle();

    // Displays water goal in Liters on ProfilePage
    expect(find.text('3,6 L'), findsOneWidget);
    // Tap calories MetricCard to open quick nutrition goal modal
    await tester.tap(find.text('2.500 kcal'));
    await tester.pumpAndSettle();

    expect(find.text('Objetivos nutricionales'), findsOneWidget);
    expect(find.text('Agua (L)'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Calorías (kcal)'),
      '2650',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Agua (L)'), '3.8');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(controller.lastUpdatedGoal, isNotNull);
    expect(controller.lastUpdatedGoal!.calories, 2650);
    expect(controller.lastUpdatedGoal!.waterMl, 3800);
    expect(controller.lastUpdatedGoal!.isCustom, isTrue);

    await tester.scrollUntilVisible(
      find.text('Fuentes y atribuciones'),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Open Food Facts'), findsOneWidget);
    expect(find.textContaining('Gym visual'), findsOneWidget);
  });

  testWidgets(
    'Profile nutrition goals header and water goal remain balanced on a narrow screen',
    (tester) async {
      tester.view.physicalSize = const Size(640, 1800);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final state = AppState.seeded().copyWith(
        nutritionGoal: const NutritionGoal(
          calories: 2200,
          proteinG: 160,
          carbsG: 220,
          fatG: 70,
          waterMl: 3360,
        ),
      );
      final controller = _TestController(state);
      await tester.pumpWidget(
        _wrapWithApp(const ProfilePage(), controller: controller),
      );
      await tester.pumpAndSettle();

      final title = find.text('Objetivos diarios de nutrición');
      await tester.ensureVisible(title);
      await tester.pumpAndSettle();
      expect(tester.getSize(title).height, lessThan(64));
      expect(find.text('¿Cómo se calcula?'), findsOneWidget);
      expect(find.byKey(const ValueKey('profile_water_goal')), findsOneWidget);
      expect(find.text('3,36 L'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('NutritionPage shows edit goals shortcut and liter readout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final state = AppState.seeded().copyWith(
      nutritionGoal: const NutritionGoal(
        calories: 2300,
        proteinG: 165,
        carbsG: 250,
        fatG: 70,
        waterMl: 3600,
      ),
    );
    final controller = _TestController(state);

    await tester.pumpWidget(
      _wrapWithApp(const NutritionPage(), controller: controller),
    );
    await tester.pumpAndSettle();

    expect(find.text('0,0 L / 3,6 L'), findsOneWidget);

    await tester.tap(find.byTooltip('Editar objetivos nutricionales'));
    await tester.pumpAndSettle();

    expect(find.text('Objetivos nutricionales'), findsOneWidget);
  });

  testWidgets('AddMealBottomSheet fixes contrast, tab sizing and Carbs label', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final controller = _TestController(AppState.seeded());
    await tester.pumpWidget(
      _wrapWithApp(
        Scaffold(
          body: AddMealBottomSheet(
            mealType: MealType.breakfast,
            date: DateTime(2026, 5, 10),
          ),
        ),
        controller: controller,
        theme: AppTheme.light(),
      ),
    );
    await tester.pumpAndSettle();

    final tabBar = tester.widget<TabBar>(find.byType(TabBar));
    expect(tabBar.labelColor, AppColors.onPrimary);
    expect(find.text('Mis Comidas'), findsOneWidget);
    expect(find.text('Buscador'), findsOneWidget);
    expect(find.text('Rápido'), findsOneWidget);

    // Meal dropdown closed label uses high contrast ink instead of lime
    final dropdownText = tester.widgetList<Text>(find.text('Desayuno')).first;
    expect(dropdownText.style?.color, AppColors.onPrimary);

    // Quick log tab shows Carbs (g)
    await tester.tap(find.text('Rápido'));
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate(
        (widget) => widget is TextField && widget.decoration?.hintText == '0,0',
      ),
      findsNWidgets(4),
    );
    expect(find.text('Carbs (g) (opc.)'), findsOneWidget);
    expect(find.text('Carbohidratos (opc)'), findsNothing);
  });

  testWidgets(
    'Nutrition +, SwitchTheme, and Profile card icons have high contrast in light & dark',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      for (final theme in [AppTheme.light(), AppTheme.dark()]) {
        // SwitchTheme contrast in ON and OFF states
        final switchTheme = theme.switchTheme;
        final selectedThumb = switchTheme.thumbColor?.resolve({
          WidgetState.selected,
        });
        final selectedTrack = switchTheme.trackColor?.resolve({
          WidgetState.selected,
        });
        final offThumb = switchTheme.thumbColor?.resolve({});
        final offTrack = switchTheme.trackColor?.resolve({});
        expect(selectedThumb, isNot(equals(selectedTrack)));
        expect(offThumb, isNot(equals(offTrack)));
        expect(selectedThumb, theme.colorScheme.onPrimary);
        expect(selectedTrack, theme.colorScheme.primary);

        // Nutrition '+' circular buttons
        final nutritionController = _TestController(AppState.seeded());
        await tester.pumpWidget(
          _wrapWithApp(
            const NutritionPage(),
            controller: nutritionController,
            theme: theme,
          ),
        );
        await tester.pumpAndSettle();

        final addIcons = tester.widgetList<Icon>(find.byIcon(Icons.add));
        expect(addIcons, isNotEmpty);
        for (final icon in addIcons) {
          expect(icon.color, theme.colorScheme.onPrimary);
        }
        final firstAddMaterial = tester.widget<Material>(
          find
              .ancestor(
                of: find.byIcon(Icons.add).first,
                matching: find.byType(Material),
              )
              .first,
        );
        expect(firstAddMaterial.color, theme.colorScheme.primary);

        // ProfilePage card icons use onSurface on light/dark neutral iconTile
        final profileController = _TestController(AppState.seeded());
        await tester.pumpWidget(
          _wrapWithApp(
            const ProfilePage(),
            controller: profileController,
            theme: theme,
          ),
        );
        await tester.pumpAndSettle();

        for (final iconData in [
          Icons.menu_book_rounded,
          Icons.translate_rounded,
          Icons.star_rate_rounded,
          Icons.download_rounded,
          Icons.upload_rounded,
          Icons.upload_file_rounded,
        ]) {
          final finder = find.byIcon(iconData);
          await tester.scrollUntilVisible(
            finder,
            300,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          final icon = tester.widget<Icon>(finder);
          expect(
            icon.color,
            theme.colorScheme.onSurface,
            reason: 'Icon $iconData contrast in ${theme.brightness}',
          );
        }
      }
    },
  );

  testWidgets(
    'HomePage and ProfilePage format calories and liters consistently in ES and EN',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final state = AppState.seeded().copyWith(
        nutritionGoal: const NutritionGoal(
          calories: 3032,
          proteinG: 180,
          carbsG: 360,
          fatG: 85,
          waterMl: 3360,
        ),
      );

      for (final item in [
        (
          const Locale('es'),
          ExerciseCatalogLanguage.spanish,
          '3.032 kcal',
          '3,36 L',
          'comidas hoy',
        ),
        (
          const Locale('en'),
          ExerciseCatalogLanguage.english,
          '3,032 kcal',
          '3.36 L',
          'meals today',
        ),
      ]) {
        final localizedState = state.copyWith(
          profile: state.profile!.copyWith(exerciseLanguage: item.$2),
          deviceLanguage: item.$2,
        );
        final homeController = _TestController(localizedState);
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey('home_${item.$1.languageCode}'),
            overrides: [
              trazofitControllerProvider.overrideWith((ref) => homeController),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              locale: item.$1,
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

        expect(find.textContaining(item.$3), findsAtLeastNWidgets(1));
        expect(find.textContaining(item.$4), findsAtLeastNWidgets(1));
        expect(find.text(item.$5), findsOneWidget);

        final profileController = _TestController(localizedState);
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey('profile_${item.$1.languageCode}'),
            overrides: [
              trazofitControllerProvider.overrideWith((ref) => profileController),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              locale: item.$1,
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

        expect(find.text(item.$3), findsOneWidget);
        expect(find.text(item.$4), findsOneWidget);
      }
    },
  );

  testWidgets(
    'ProfilePage uses clean white grouped cards without gray box fills and keeps destructive actions red',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final controller = _TestController(AppState.seeded());
      await tester.pumpWidget(
        _wrapWithApp(
          const ProfilePage(),
          controller: controller,
          theme: AppTheme.light(),
        ),
      );
      await tester.pumpAndSettle();

      // Water goal row card uses clean white background rather than gray surfaceContainerLow.
      final waterInkWell = find.byKey(const ValueKey('profile_water_goal'));
      final waterContainer = tester
          .widgetList<Container>(
            find.ancestor(of: waterInkWell, matching: find.byType(Container)),
          )
          .firstWhere((c) => c.decoration is BoxDecoration);
      final waterDecoration = waterContainer.decoration! as BoxDecoration;
      expect(waterDecoration.color, equals(AppColors.lightBackground));

      // Export & Hevy import rows live inside a clean white container with chevrons.
      final mainScrollable = find.byType(Scrollable).first;
      final exportTile = find.text('Exportar datos (JSON / CSV)');
      await tester.scrollUntilVisible(
        exportTile,
        300,
        scrollable: mainScrollable,
      );
      await tester.ensureVisible(exportTile);
      await tester.pumpAndSettle();
      final backupCard = tester
          .widgetList<Container>(
            find.ancestor(of: exportTile, matching: find.byType(Container)),
          )
          .firstWhere((c) => c.decoration is BoxDecoration);
      final backupDecoration = backupCard.decoration! as BoxDecoration;
      expect(backupDecoration.color, equals(AppColors.lightBackground));
      expect(find.byIcon(Icons.chevron_right_rounded), findsAtLeastNWidgets(3));

      // Delete account action stays destructive red.
      final deleteBtnFinder = find.byKey(
        const ValueKey('profile_delete_account_button'),
      );
      await tester.scrollUntilVisible(
        deleteBtnFinder,
        350,
        scrollable: mainScrollable,
      );
      await tester.ensureVisible(deleteBtnFinder);
      await tester.pumpAndSettle();
      final deleteBtn = tester.widget<TextButton>(deleteBtnFinder);
      expect(
        deleteBtn.style?.foregroundColor?.resolve({}),
        equals(AppColors.destructive),
      );
    },
  );
}
