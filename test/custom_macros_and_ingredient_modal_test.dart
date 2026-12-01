import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/data/app_repository.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';
import 'package:trazofit/core/supabase/supabase_sync_service.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/nutrition/presentation/pages/custom_meals_pages.dart';
import 'package:trazofit/features/profile/presentation/pages/profile_page.dart';

class _InMemoryRepo implements AppRepository {
  AppState stored = AppState.seeded();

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
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeSyncService implements SupabaseSyncService {
  final List<(UserProfile, NutritionGoal)> pushed = [];

  @override
  bool get hasActiveUser => true;

  @override
  Future<AppState> sync(AppState localState) async => localState;

  @override
  Future<void> pushProfile(UserProfile profile, NutritionGoal goal) async {
    pushed.add((profile, goal));
  }

  @override
  Future<void> pushSingleBodyWeight({
    required double weightKg,
    required String day,
    String notes = '',
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Custom macro targets in EditProfilePage & TrazofitController', () {
    test('NutritionGoal JSON serializes and restores isCustom flag', () {
      const custom = NutritionGoal(
        calories: 2150,
        proteinG: 185,
        fatG: 65,
        carbsG: 205,
        waterMl: 2800,
        isCustom: true,
      );
      final roundTrip = NutritionGoal.fromJson(custom.toJson());
      expect(roundTrip.calories, equals(2150));
      expect(roundTrip.proteinG, equals(185));
      expect(roundTrip.fatG, equals(65));
      expect(roundTrip.carbsG, equals(205));
      expect(roundTrip.isCustom, isTrue);
    });

    testWidgets(
        'allows editing calories and macros independently, preserves across weight logs, and supports auto recalculate',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _InMemoryRepo();
      final fakeSync = _FakeSyncService();
      final controller = TrazofitController(
        repository: repo,
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
        syncService: fakeSync,
      );
      await controller.load();

      Widget buildApp() {
        final router = GoRouter(
          initialLocation: '/home',
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, _) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => context.push('/edit'),
                    child: const Text('OPEN_EDIT'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/edit',
              builder: (_, _) => const EditProfilePage(),
            ),
          ],
        );
        return ProviderScope(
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
        );
      }

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('OPEN_EDIT'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Recalcular automático'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Objetivos nutricionales'), findsOneWidget);
      expect(find.text('Recalcular automático'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Calorías (kcal)'),
        '2150',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Proteína (g)'),
        '185',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Carbohidratos (g)'),
        '205',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Grasas (g)'),
        '65',
      );

      await tester.scrollUntilVisible(
        find.text('Guardar cambios'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();

      expect(controller.state.nutritionGoal.calories, equals(2150));
      expect(controller.state.nutritionGoal.proteinG, equals(185));
      expect(controller.state.nutritionGoal.carbsG, equals(205));
      expect(controller.state.nutritionGoal.fatG, equals(65));
      expect(controller.state.nutritionGoal.isCustom, isTrue);
      expect(fakeSync.pushed.last.$2.calories, equals(2150));
      expect(fakeSync.pushed.last.$2.proteinG, equals(185));

      // Logging body weight must NOT overwrite custom dietitian macros.
      await controller.addBodyWeight(72.5, notes: 'Mañana');
      expect(controller.state.nutritionGoal.calories, equals(2150));
      expect(controller.state.nutritionGoal.proteinG, equals(185));
      expect(controller.state.nutritionGoal.carbsG, equals(205));
      expect(controller.state.nutritionGoal.fatG, equals(65));
      expect(controller.state.nutritionGoal.isCustom, isTrue);

      // Re-open EditProfilePage and tap "Recalcular automático".
      await tester.tap(find.text('OPEN_EDIT'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Recalcular automático'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Recalcular automático'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Recalcular automático'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Guardar cambios'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));

      final expectedAuto = calculateNutritionGoal(controller.state.profile!);
      expect(controller.state.nutritionGoal.isCustom, isFalse);
      expect(controller.state.nutritionGoal.calories, equals(expectedAuto.calories));
      expect(controller.state.nutritionGoal.proteinG, equals(expectedAuto.proteinG));
      expect(controller.state.nutritionGoal.carbsG, equals(expectedAuto.carbsG));
      expect(controller.state.nutritionGoal.fatG, equals(expectedAuto.fatG));
    });
  });

  group('Ingredient modal barcode scan & short macro labels', () {
    testWidgets(
        'renders "Macros por 100 g" with Prot (g), Carbs (g), Grasas (g) and autofills from barcode scanner',
        (tester) async {
      tester.view.physicalSize = const Size(960, 2000);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      const scannedFood = FoodProduct(
        id: 'off_8412345678901',
        barcode: '8412345678901',
        name: 'Avena Integral Hacendado',
        brand: 'Hacendado',
        imageUrl: '',
        caloriesPer100g: 372,
        proteinPer100g: 13.5,
        carbsPer100g: 59.2,
        fatPer100g: 7.1,
        servingQuantityG: 100,
        servingLabel: '100g',
      );

      final repo = _InMemoryRepo();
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
            home: CustomMealEditorPage(
              scanIngredientProduct: (_) async => scannedFood,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Añadir'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Añadir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Añadir'));
      await tester.pumpAndSettle();

      expect(find.text('Buscar en Open Food Facts...'), findsOneWidget);
      expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);
      expect(find.text('Macros por 100 g'), findsOneWidget);
      expect(find.text('Prot (g)'), findsOneWidget);
      expect(find.text('Carbs (g)'), findsOneWidget);
      expect(find.text('Grasas (g)'), findsOneWidget);
      expect(find.text('Prot / 100g'), findsNothing);
      expect(find.text('Carb / 100g'), findsNothing);
      expect(find.text('Grasa / 100g'), findsNothing);

      await tester.tap(find.byIcon(Icons.qr_code_scanner));
      await tester.pumpAndSettle();

      expect(find.text('Avena Integral Hacendado'), findsOneWidget);
      expect(find.text('372'), findsOneWidget);
      expect(find.text('13.5'), findsOneWidget);
      expect(find.text('59.2'), findsOneWidget);
      expect(find.text('7.1'), findsOneWidget);
    });
  });
}
