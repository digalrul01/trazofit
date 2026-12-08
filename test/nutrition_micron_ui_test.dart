import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/nutrition/data/nutrition_ocr_service.dart';
import 'package:trazofit/features/nutrition/presentation/pages/food_tracking_pages.dart';
import 'package:trazofit/features/nutrition/presentation/pages/nutrition_page.dart';
import 'package:trazofit/features/nutrition/presentation/widgets/add_meal_sheet.dart';

class FakeNutritionController extends StateNotifier<AppState>
    implements TrazofitController {
  FakeNutritionController(
    super.initialState, {
    this.totals = const FoodMacroTotals(
      calories: 1450,
      proteinG: 110,
      carbsG: 160,
      fatG: 45,
    ),
    this.waterMl = 1250,
  });

  final FoodMacroTotals totals;
  final int waterMl;

  @override
  FoodMacroTotals foodTotalsForDay(DateTime date) => totals;

  @override
  List<FoodLogEntry> foodLogsForDay(DateTime date) {
    return [];
  }

  @override
  int waterForDay(DateTime date) => waterMl;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('NutritionPage renders readable calorie, macro and water cards', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final state = AppState.seeded().copyWith(
      nutritionGoal: const NutritionGoal(
        calories: 2200,
        proteinG: 160,
        carbsG: 220,
        fatG: 70,
        waterMl: 2500,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trazofitControllerProvider.overrideWith((ref) {
            return FakeNutritionController(state);
          }),
        ],
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: [
            AppTranslations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('es'), Locale('en')],
          home: NutritionPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify protagonist calories and remaining amount (2200 - 1450 = 750).
    expect(find.text('Calorías'), findsWidgets);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('nutrition_calorie_delta')))
          .data,
      '750',
    );
    expect(find.text('kcal restantes'), findsOneWidget);
    expect(tester.widget<AppBar>(find.byType(AppBar)).actions ?? [], isEmpty);
    expect(find.text('Déficit'), findsNothing);

    // Macros use compact circular rings; water lives in a separate card.
    expect(find.byKey(const ValueKey('nutrition_calorie_ring')), findsOneWidget);
    expect(find.text('Proteína'), findsOneWidget);
    expect(find.text('Carbos'), findsOneWidget);
    expect(find.text('Grasas'), findsOneWidget);
    expect(find.text('Agua'), findsOneWidget);
    expect(find.text('110 g'), findsOneWidget);
    expect(find.text('160 g'), findsOneWidget);
    expect(find.text('45 g'), findsOneWidget);

    expect(find.byKey(const ValueKey('water_intake_card')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('nutrition_macro_card')),
        matching: find.byKey(const ValueKey('water_intake_card')),
      ),
      findsNothing,
    );

    // Verify water quick buttons in liters (ES decimal comma).
    expect(find.text('+0,25 L'), findsOneWidget);
    expect(find.text('+0,5 L'), findsOneWidget);
    expect(find.text('1,25 L / 2,5 L'), findsOneWidget);
  });

  testWidgets('zero calorie and macro values remain explicit inside circular rings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1600);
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
        waterMl: 2500,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trazofitControllerProvider.overrideWith((ref) {
            return FakeNutritionController(
              state,
              totals: const FoodMacroTotals(
                calories: 0,
                proteinG: 0,
                carbsG: 0,
                fatG: 0,
              ),
              waterMl: 0,
            );
          }),
        ],
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: [
            AppTranslations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('es'), Locale('en')],
          home: NutritionPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final calories = tester.widget<RichText>(
      find.byKey(const ValueKey('nutrition_calories_total')),
    );
    expect(calories.text.toPlainText(), '0 / 2.200 kcal');
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('nutrition_calorie_delta')))
          .data,
      '2.200',
    );
    expect(find.text('kcal restantes'), findsOneWidget);
    expect(find.text('0 g'), findsNWidgets(3));
    expect(find.byKey(const ValueKey('water_intake_card')), findsOneWidget);
    expect(find.text('0,0 L / 2,5 L'), findsOneWidget);

    final calorieRing = find.byKey(const ValueKey('nutrition_calorie_ring'));
    expect(calorieRing, findsOneWidget);
    expect(
      tester
          .widget<CircularProgressIndicator>(
            find.descendant(
              of: calorieRing,
              matching: find.byType(CircularProgressIndicator),
            ),
          )
          .value,
      0,
    );

    for (final macro in ['protein', 'carbs', 'fat']) {
      final ring = find.byKey(ValueKey('macro_progress_$macro'));
      expect(ring, findsOneWidget);
      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.descendant(
                of: ring,
                matching: find.byType(CircularProgressIndicator),
              ),
            )
            .value,
        0,
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'nutrition action chips open the shared add food sheet on narrow screens',
    (tester) async {
      tester.view.physicalSize = const Size(640, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) {
              return FakeNutritionController(AppState.seeded());
            }),
          ],
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: [
              AppTranslations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: [Locale('es'), Locale('en')],
            home: NutritionPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('nutrition_action_scan')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nutrition_action_scan')));
      await tester.pumpAndSettle();
      expect(find.text('Añadir a:'), findsOneWidget);
      expect(find.byTooltip('Escanear código de barras'), findsOneWidget);
      expect(find.byType(TabBar), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close).last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('nutrition_action_my_meals')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nutrition_action_my_meals')));
      await tester.pumpAndSettle();
      expect(find.text('Añadir a:'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(TabBar),
          matching: find.text('Mis Comidas'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'FoodLogEditorPage renders header stepper, grams badge and 3 Bento cards',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      const product = FoodProduct(
        id: 'test_food_1',
        barcode: '1234567890123',
        name: 'Pechuga de Pollo',
        brand: 'Granja',
        imageUrl: '',
        caloriesPer100g: 165,
        proteinPer100g: 31,
        carbsPer100g: 0,
        fatPer100g: 3.6,
        servingQuantityG: 150,
        servingLabel: '1 portion (150 g)',
      );

      final state = AppState.seeded();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) {
              return FakeNutritionController(state);
            }),
          ],
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: [
              AppTranslations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: [Locale('es'), Locale('en')],
            home: FoodLogEditorPage(
              product: product,
              initialMealType: MealType.lunch,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify header product name and localized serving chip (no English "portion" in ES)
      expect(find.text('Pechuga de Pollo'), findsOneWidget);
      expect(find.text('1 porción (150 g)'), findsOneWidget);
      expect(find.textContaining('portion'), findsNothing);

      // Verify stepper and grams badge
      expect(find.byIcon(Icons.remove_rounded), findsOneWidget);
      expect(find.byIcon(Icons.add_rounded), findsOneWidget);
      expect(find.text('150'), findsOneWidget);
      final gramsField = tester.widget<TextField>(
        find.byKey(const ValueKey('food_editor_grams_field')),
      );
      expect(gramsField.enableInteractiveSelection, isFalse);
      expect(gramsField.decoration?.filled, isFalse);
      expect(gramsField.decoration?.border, InputBorder.none);
      expect(gramsField.decoration?.enabledBorder, InputBorder.none);
      expect(gramsField.decoration?.focusedBorder, InputBorder.none);

      // Quick amount chip uses localized AppNumberFormat & editing keeps unit aligned
      await tester.tap(find.text('100 g'));
      await tester.pumpAndSettle();
      expect(find.text('100'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('food_editor_grams_field')),
        '125,5',
      );
      await tester.pumpAndSettle();
      expect(find.text('125,5'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Verify Macronutrients section
      expect(find.text('Macronutrientes'), findsOneWidget);
      expect(find.text('Proteína'), findsOneWidget);
      expect(find.text('Carbohidratos'), findsOneWidget);
      expect(find.text('Grasas'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      expect(find.text('31,0'), findsOneWidget);
      expect(find.text('3,6'), findsOneWidget);

      // The expanded editor remains scrollable; saving is covered by controller tests.
    },
  );

  testWidgets('Nutrition quick actions wrap without horizontal clipping on 360dp', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final state = AppState.seeded();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trazofitControllerProvider.overrideWith((ref) {
            return FakeNutritionController(state);
          }),
        ],
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: [
            AppTranslations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('es'), Locale('en')],
          home: NutritionPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final ratePill = find.byKey(const ValueKey('nutrition_action_rate'));
    await tester.scrollUntilVisible(
      ratePill,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    final rateBox = tester.getRect(ratePill);
    expect(rateBox.left, greaterThanOrEqualTo(0));
    expect(rateBox.right, lessThanOrEqualTo(360));
    expect(find.text('Valorar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'AddMealBottomSheet Mis Comidas renders readable 0,5×, 1× and 1,5× portion chips in light and dark themes',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final meal = CustomMeal(
        id: 'meal_1',
        name: 'Bol de avena proteico',
        calories: 480,
        proteinG: 32,
        carbsG: 54,
        fatG: 12,
        createdAt: DateTime(2026, 12, 1),
      );
      final state = AppState.seeded().copyWith(customMeals: [meal]);

      for (final config in [
        (theme: AppTheme.light(), locale: const Locale('es')),
        (theme: AppTheme.dark(), locale: const Locale('en')),
      ]) {
        final isEn = config.locale.languageCode == 'en';
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trazofitControllerProvider.overrideWith((ref) {
                return FakeNutritionController(state);
              }),
            ],
            child: MaterialApp(
              theme: config.theme,
              locale: config.locale,
              localizationsDelegates: const [
                AppTranslations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('es'), Locale('en')],
              home: Scaffold(
                body: AddMealBottomSheet(
                  mealType: MealType.lunch,
                  date: DateTime(2026, 12, 7),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(isEn ? 'Portion:' : 'Porción:'), findsOneWidget);
        expect(find.text(isEn ? '0.5×' : '0,5×'), findsOneWidget);
        expect(find.text('1×'), findsOneWidget);
        expect(find.text(isEn ? '1.5×' : '1,5×'), findsOneWidget);

        final primaryLabel = tester.widget<Text>(find.text('1×'));
        expect(primaryLabel.style?.color, config.theme.colorScheme.onPrimary);
        final primaryContainer = tester.widget<Container>(
          find
              .ancestor(
                of: find.text('1×'),
                matching: find.byType(Container),
              )
              .first,
        );
        final boxDecoration = primaryContainer.decoration! as BoxDecoration;
        expect(boxDecoration.color, config.theme.colorScheme.primary);
        expect(boxDecoration.color, isNot(equals(primaryLabel.style?.color)));
      }
    },
  );

  testWidgets(
    'CreateFoodProductPage supports camera and gallery selection, safe cancellation and OCR extraction',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final tempDir = Directory.systemTemp.createTempSync('trazofit_ocr_test_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final pngBytes = <int>[
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
        0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
        0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
        0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
      ];
      final frontFile = File('${tempDir.path}/front_gallery.png')
        ..writeAsBytesSync(pngBytes);
      final nutritionFile = File('${tempDir.path}/nutrition_camera.png')
        ..writeAsBytesSync(pngBytes);

      var returnEmptyDraft = true;
      var cancelNextPick = true;
      ImageSource? capturedFrontSource;
      ImageSource? capturedNutritionSource;

      final fakeOcr = _FakeNutritionOcrService(() {
        if (returnEmptyDraft) {
          return const NutritionOcrDraft(
            name: '',
            brand: '',
            servingQuantityG: 0,
            calories: 0,
            fatG: 0,
            carbsG: 0,
            sugarsG: 0,
            fiberG: 0,
            proteinG: 0,
            saltG: 0,
            sodiumG: 0,
          );
        }
        return const NutritionOcrDraft(
          name: 'Pechuga de pavo 92%',
          brand: 'Granja',
          servingQuantityG: 100,
          calories: 89,
          fatG: 1.3,
          carbsG: 1.0,
          sugarsG: 0.8,
          fiberG: 0,
          proteinG: 19.5,
          saltG: 1.9,
          sodiumG: 0,
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) {
              return FakeNutritionController(AppState.seeded());
            }),
            nutritionOcrServiceProvider.overrideWithValue(fakeOcr),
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
            home: CreateFoodProductPage(
              pickImageOverride: ({required front, required source}) async {
                if (cancelNextPick) return null;
                if (front) {
                  capturedFrontSource = source;
                  return frontFile.path;
                }
                capturedNutritionSource = source;
                return nutritionFile.path;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially Extract data is disabled
      var extractBtn = tester.widget<FilledButton>(
        find.byKey(const ValueKey('extract_product_data_button')),
      );
      expect(extractBtn.onPressed, isNull);

      // 1. Open Frontal source sheet -> shows Camera & Gallery -> cancel safely
      await tester.tap(find.byKey(const ValueKey('create_product_front_card')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('pick_image_camera_option')), findsOneWidget);
      expect(find.byKey(const ValueKey('pick_image_gallery_option')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('pick_image_gallery_option')));
      await tester.pumpAndSettle();
      expect(find.text('Cambiar'), findsNothing);

      // 2. Pick Frontal from Gallery
      cancelNextPick = false;
      await tester.tap(find.byKey(const ValueKey('create_product_front_card')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('pick_image_gallery_option')));
      await tester.pumpAndSettle();
      expect(capturedFrontSource, ImageSource.gallery);
      expect(find.text('Cambiar'), findsOneWidget);

      // 3. Pick Nutrición from Camera
      await tester.tap(find.byKey(const ValueKey('create_product_nutrition_card')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('pick_image_camera_option')));
      await tester.pumpAndSettle();
      expect(capturedNutritionSource, ImageSource.camera);
      expect(find.text('Cambiar'), findsNWidgets(2));

      // Extract data is now enabled
      extractBtn = tester.widget<FilledButton>(
        find.byKey(const ValueKey('extract_product_data_button')),
      );
      expect(extractBtn.onPressed, isNotNull);

      // 4. Unreadable image draft warns user safely without losing manual entry
      await tester.tap(find.byKey(const ValueKey('extract_product_data_button')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('No se detectaron datos legibles'),
        findsOneWidget,
      );

      // 5. Readable gallery/camera OCR fills fields cleanly
      returnEmptyDraft = false;
      await tester.tap(find.byKey(const ValueKey('extract_product_data_button')));
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Pechuga de pavo 92%'), findsOneWidget);
      expect(find.text('19.5'), findsOneWidget);
      expect(find.text('89'), findsOneWidget);
    },
  );
}

class _FakeNutritionOcrService extends NutritionOcrService {
  _FakeNutritionOcrService(this._builder);

  final NutritionOcrDraft Function() _builder;

  @override
  Future<NutritionOcrDraft> extractDraft({
    required String frontImagePath,
    required String nutritionImagePath,
  }) async {
    return _builder();
  }
}
