import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/core/data/app_repository.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';
import 'package:trazofit/core/nutrition/barcode_cache_service.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/nutrition/data/open_food_facts_service.dart';
import 'package:trazofit/features/nutrition/presentation/pages/food_tracking_pages.dart';

class _InMemoryAppRepository implements AppRepository {
  AppState _stored = AppState.seeded();

  @override
  Future<void> clear() async {}

  @override
  Future<AppState> load() async => _stored;

  @override
  Future<void> save(AppState state) async {
    _stored = state;
  }
}

class _FakeNotificationService implements NotificationService {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _FakeRemoteBarcodeCache implements RemoteBarcodeCache {
  _FakeRemoteBarcodeCache({
    this.initialEntries = const {},
    this.throwOnGet = false,
    this.throwOnUpsert = false,
  }) : store = Map<String, BarcodeCacheEntry>.from(initialEntries);

  final Map<String, BarcodeCacheEntry> initialEntries;
  final Map<String, BarcodeCacheEntry> store;
  final bool throwOnGet;
  final bool throwOnUpsert;

  int getCount = 0;
  int upsertCount = 0;

  @override
  Future<BarcodeCacheEntry?> getByBarcode(String barcode) async {
    getCount++;
    if (throwOnGet) {
      throw Exception('relation "public.tf_barcode_cache" does not exist');
    }
    return store[barcode.trim()];
  }

  @override
  Future<bool> upsert(BarcodeCacheEntry entry) async {
    upsertCount++;
    if (throwOnUpsert) {
      throw Exception('network error');
    }
    store[entry.product.barcode.trim()] = entry;
    return true;
  }
}

class _InMemoryLocalBarcodeCache implements LocalBarcodeCache {
  final Map<String, BarcodeCacheEntry> store = {};

  @override
  Future<BarcodeCacheEntry?> getByBarcode(String barcode) async {
    return store[barcode.trim()];
  }

  @override
  Future<void> save(BarcodeCacheEntry entry) async {
    store[entry.product.barcode.trim()] = entry;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('BarcodeCacheEntry serialization', () {
    test('round-trips FoodProduct through Supabase row mapping', () {
      const product = FoodProduct(
        id: '8412345678901',
        barcode: '8412345678901',
        name: 'Yogur Proteico Hacendado',
        brand: 'Hacendado',
        imageUrl: 'https://example.com/yogur.jpg',
        caloriesPer100g: 60,
        proteinPer100g: 10.2,
        carbsPer100g: 3.8,
        fatPer100g: 0.4,
        servingQuantityG: 125,
        servingLabel: '1 vaso (125 g)',
        novaGroup: 1,
        nutriscoreGrade: 'a',
        nutriscoreScore: -2,
        additivesCount: 0,
      );

      final row = const BarcodeCacheEntry(
        product: product,
        source: 'user_corrected',
      ).toSupabaseRow(updatedByUserId: 'user-1');

      expect(row['barcode'], '8412345678901');
      expect(row['source'], 'user_corrected');
      expect(row['updated_by'], 'user-1');

      final parsed = BarcodeCacheEntry.fromSupabaseRow({
        ...row,
        'updated_at': '2026-12-01T12:00:00Z',
      });
      expect(parsed.product.barcode, '8412345678901');
      expect(parsed.product.name, 'Yogur Proteico Hacendado');
      expect(parsed.product.caloriesPer100g, 60);
      expect(parsed.product.proteinPer100g, 10.2);
      expect(parsed.product.servingQuantityG, 125);
      expect(parsed.isUserCorrected, isTrue);
      expect(parsed.product.isUserCreated, isTrue);
    });
  });

  group('BarcodeCacheService lookup and fallback', () {
    test(
        'returns cached product from Supabase immediately without calling Open Food Facts and mirrors locally',
        () async {
      const cachedProduct = FoodProduct(
        id: '8480000123456',
        barcode: '8480000123456',
        name: 'Leche Desnatada Caché',
        brand: 'Hacendado',
        imageUrl: '',
        caloriesPer100g: 34,
        proteinPer100g: 3.3,
        carbsPer100g: 4.9,
        fatPer100g: 0.1,
        servingQuantityG: 200,
        servingLabel: '200 ml',
      );

      var offCalled = false;
      final offService = OpenFoodFactsService(
        client: MockClient((request) async {
          offCalled = true;
          return http.Response('{}', 500);
        }),
      );
      final remote = _FakeRemoteBarcodeCache(
        initialEntries: {
          '8480000123456': const BarcodeCacheEntry(
            product: cachedProduct,
            source: 'user_corrected',
          ),
        },
      );
      final local = _InMemoryLocalBarcodeCache();
      final service = BarcodeCacheService(
        openFoodFacts: offService,
        remoteCache: remote,
        localCache: local,
      );

      final result = await service.lookupByBarcode('8480000123456');
      expect(result, isNotNull);
      expect(result!.source, BarcodeProductSource.supabaseCache);
      expect(result.isFromCache, isTrue);
      expect(result.isUserCorrected, isTrue);
      expect(result.product.name, 'Leche Desnatada Caché');
      expect(offCalled, isFalse);
      expect(remote.getCount, 1);

      // Mirrored to local cache
      final localEntry = await local.getByBarcode('8480000123456');
      expect(localEntry, isNotNull);
      expect(localEntry!.product.name, 'Leche Desnatada Caché');
    });

    test(
        'falls back directly to Open Food Facts when Supabase throws (missing table or network) and persists to caches',
        () async {
      var offCalls = 0;
      final offService = OpenFoodFactsService(
        client: MockClient((request) async {
          offCalls++;
          return http.Response(
            jsonEncode({
              'status': 1,
              'product': {
                'code': '8410000999999',
                'product_name_es': 'Atún Claro Natural',
                'brands': 'Calvo',
                'nutriments': {
                  'energy-kcal_100g': 98,
                  'proteins_100g': 23.0,
                  'carbohydrates_100g': 0.0,
                  'fat_100g': 0.7,
                },
                'serving_quantity': 56,
                'serving_size': '56 g',
              },
            }),
            200,
          );
        }),
      );
      final remote = _FakeRemoteBarcodeCache(throwOnGet: true);
      final local = _InMemoryLocalBarcodeCache();
      final service = BarcodeCacheService(
        openFoodFacts: offService,
        remoteCache: remote,
        localCache: local,
      );

      final result = await service.lookupByBarcode('8410000999999');
      expect(result, isNotNull);
      expect(result!.source, BarcodeProductSource.openFoodFacts);
      expect(result.isFromCache, isFalse);
      expect(result.product.name, 'Atún Claro Natural');
      expect(result.product.proteinPer100g, 23.0);
      expect(offCalls, 1);
      expect(remote.upsertCount, 1);
      expect(remote.store['8410000999999']?.product.name, 'Atún Claro Natural');
      expect((await local.getByBarcode('8410000999999'))?.product.name, 'Atún Claro Natural');
    });

    test('saveCorrectedProduct updates local and Supabase cache and tolerates remote failure', () async {
      const editedProduct = FoodProduct(
        id: '8412345000001',
        barcode: '8412345000001',
        name: 'Queso Fresco Batido Corregido',
        brand: 'Hacendado',
        imageUrl: '',
        caloriesPer100g: 46,
        proteinPer100g: 8.5,
        carbsPer100g: 3.5,
        fatPer100g: 0.1,
        servingQuantityG: 120,
        servingLabel: '120 g',
      );

      final remoteSuccess = _FakeRemoteBarcodeCache();
      final local = _InMemoryLocalBarcodeCache();
      final serviceOk = BarcodeCacheService(
        openFoodFacts: OpenFoodFactsService(
          client: MockClient((_) async => http.Response('{}', 404)),
        ),
        remoteCache: remoteSuccess,
        localCache: local,
      );

      final synced = await serviceOk.saveCorrectedProduct(editedProduct);
      expect(synced, isTrue);
      expect(remoteSuccess.store['8412345000001']?.isUserCorrected, isTrue);
      expect(
        remoteSuccess.store['8412345000001']?.product.name,
        'Queso Fresco Batido Corregido',
      );

      final remoteFail = _FakeRemoteBarcodeCache(throwOnUpsert: true);
      final localOffline = _InMemoryLocalBarcodeCache();
      final serviceOffline = BarcodeCacheService(
        openFoodFacts: OpenFoodFactsService(
          client: MockClient((_) async => http.Response('{}', 404)),
        ),
        remoteCache: remoteFail,
        localCache: localOffline,
      );

      final syncedOffline = await serviceOffline.saveCorrectedProduct(editedProduct);
      expect(syncedOffline, isFalse);
      final cachedOffline = await serviceOffline.lookupByBarcode('8412345000001');
      expect(cachedOffline?.source, BarcodeProductSource.localCache);
      expect(cachedOffline?.product.proteinPer100g, 8.5);
    });

    test(
        'legacy cache JSON without schemaVersion and all-zero sugars/salt/saturatedFat reads them as null and refreshes in background from Open Food Facts',
        () async {
      const legacyBarcode = '8499990001112';
      SharedPreferences.setMockInitialValues({
        'trazofit.barcode_cache.v1': jsonEncode({
          legacyBarcode: {
            'product': {
              'id': legacyBarcode,
              'barcode': legacyBarcode,
              'name': 'Producto Legado',
              'brand': 'Marca',
              'imageUrl': '',
              'caloriesPer100g': 220,
              'proteinPer100g': 8,
              'carbsPer100g': 30,
              'fatPer100g': 7,
              'servingQuantityG': 100,
              'servingLabel': '100 g',
              'sugarsPer100g': 0,
              'fiberPer100g': 2,
              'saltPer100g': 0,
              'sodiumPer100g': 0,
              'saturatedFatPer100g': 0,
              'novaGroup': 3,
              'nutriscoreGrade': 'c',
              'additivesCount': 1,
            },
            'source': 'openfoodfacts',
            'updatedAt': '2026-10-01T10:00:00Z',
          },
        }),
      });

      final local = IsarLocalBarcodeCache();
      final legacyEntry = await local.getByBarcode(legacyBarcode);
      expect(legacyEntry, isNotNull);
      expect(legacyEntry!.schemaVersion, 1);
      expect(legacyEntry.needsBackgroundRefresh, isTrue);
      expect(legacyEntry.product.sugarsPer100g, isNull);
      expect(legacyEntry.product.saltPer100g, isNull);
      expect(legacyEntry.product.saturatedFatPer100g, isNull);

      var offCalls = 0;
      final offService = OpenFoodFactsService(
        client: MockClient((request) async {
          offCalls++;
          return http.Response(
            jsonEncode({
              'status': 1,
              'product': {
                'code': legacyBarcode,
                'product_name_es': 'Producto Legado Actualizado',
                'brands': 'Marca',
                'nutriments': {
                  'energy-kcal_100g': 220,
                  'proteins_100g': 8,
                  'carbohydrates_100g': 30,
                  'fat_100g': 7,
                  'sugars_100g': 12.5,
                  'salt_100g': 1.1,
                  'saturated-fat_100g': 3.2,
                },
                'nova_group': 3,
                'nutriscore_grade': 'c',
              },
            }),
            200,
          );
        }),
      );
      final remote = _FakeRemoteBarcodeCache();
      final service = BarcodeCacheService(
        openFoodFacts: offService,
        remoteCache: remote,
        localCache: local,
      );

      // Immediate lookup returns cached product with unknown (null) unreliable macros
      final firstLookup = await service.lookupByBarcode(legacyBarcode);
      expect(firstLookup, isNotNull);
      expect(firstLookup!.source, BarcodeProductSource.localCache);
      expect(firstLookup.product.sugarsPer100g, isNull);
      expect(firstLookup.product.saltPer100g, isNull);
      expect(firstLookup.product.saturatedFatPer100g, isNull);

      // Allow unawaited background refresh to complete
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(offCalls, 1);

      final refreshedLocal = await local.getByBarcode(legacyBarcode);
      expect(refreshedLocal, isNotNull);
      expect(refreshedLocal!.schemaVersion, BarcodeCacheEntry.currentSchemaVersion);
      expect(refreshedLocal.needsBackgroundRefresh, isFalse);
      expect(refreshedLocal.product.sugarsPer100g, 12.5);
      expect(refreshedLocal.product.saltPer100g, 1.1);
      expect(refreshedLocal.product.saturatedFatPer100g, 3.2);

      // New v2 entries with explicit 0.0 values keep 0.0 instead of turning null
      const realZeroBarcode = '8499990002223';
      const realZeroProduct = FoodProduct(
        id: realZeroBarcode,
        barcode: realZeroBarcode,
        name: 'Agua Mineral',
        brand: 'Fuente',
        imageUrl: '',
        caloriesPer100g: 0,
        proteinPer100g: 0,
        carbsPer100g: 0,
        fatPer100g: 0,
        servingQuantityG: 250,
        servingLabel: '250 ml',
        sugarsPer100g: 0.0,
        saltPer100g: 0.0,
        saturatedFatPer100g: 0.0,
        novaGroup: 1,
        nutriscoreGrade: 'a',
      );
      await local.save(BarcodeCacheEntry(product: realZeroProduct));
      final restoredZero = await local.getByBarcode(realZeroBarcode);
      expect(restoredZero, isNotNull);
      expect(restoredZero!.schemaVersion, BarcodeCacheEntry.currentSchemaVersion);
      expect(restoredZero.needsBackgroundRefresh, isFalse);
      expect(restoredZero.product.sugarsPer100g, 0.0);
      expect(restoredZero.product.saltPer100g, 0.0);
      expect(restoredZero.product.saturatedFatPer100g, 0.0);
    });
  });

  group('FoodLogEditorPage barcode cache UI & macro persistence', () {
    testWidgets(
        'renders discreet cache badge and persists edited product name/macros to Supabase cache',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      const scannedProduct = FoodProduct(
        id: '8411111222233',
        barcode: '8411111222233',
        name: 'Claras Líquidas',
        brand: 'Pascual',
        imageUrl: '',
        caloriesPer100g: 50,
        proteinPer100g: 11.0,
        carbsPer100g: 0.7,
        fatPer100g: 0.0,
        servingQuantityG: 100,
        servingLabel: '100 g',
      );

      final controller = TrazofitController(
        repository: _InMemoryAppRepository(),
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await controller.load();

      final remoteCache = _FakeRemoteBarcodeCache();
      final localCache = _InMemoryLocalBarcodeCache();
      final cacheService = BarcodeCacheService(
        openFoodFacts: OpenFoodFactsService(
          client: MockClient((_) async => http.Response('{}', 404)),
        ),
        remoteCache: remoteCache,
        localCache: localCache,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) => controller),
            barcodeCacheServiceProvider.overrideWithValue(cacheService),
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
              product: scannedProduct,
              initialMealType: MealType.breakfast,
              barcodeSource: BarcodeProductSource.supabaseCache,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Discreet cache badge is displayed
      expect(find.text('Desde caché'), findsOneWidget);

      // Open editor and modify name + protein
      await tester.scrollUntilVisible(
        find.text('Ajustar valores / 100g'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Ajustar valores / 100g'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Nombre del producto'),
        'Claras de Huevo 100%',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Proteína'),
        '11.8',
      );
      await tester.pumpAndSettle();

      // Save updated macros to barcode cache
      await tester.scrollUntilVisible(
        find.text('Actualizar macros en caché'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Actualizar macros en caché'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Actualizar macros en caché'));
      await tester.pumpAndSettle();

      expect(remoteCache.upsertCount, 1);
      final savedEntry = remoteCache.store['8411111222233'];
      expect(savedEntry, isNotNull);
      expect(savedEntry!.isUserCorrected, isTrue);
      expect(savedEntry.product.name, 'Claras de Huevo 100%');
      expect(savedEntry.product.proteinPer100g, 11.8);
      expect(
        find.text('Macros del código guardados en caché para futuros escaneos.'),
        findsOneWidget,
      );

      // Scroll back to header to verify updated cache badge
      await tester.drag(find.byType(ListView).first, const Offset(0, 600));
      await tester.pumpAndSettle();
      expect(find.text('Caché · Corregido'), findsOneWidget);
    });
  });
}
