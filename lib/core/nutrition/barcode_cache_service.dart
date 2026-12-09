import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/nutrition/data/open_food_facts_service.dart';
import '../database/app_cache_entry.dart';
import '../database/isar_service.dart';
import '../models/app_models.dart';
import '../providers/app_providers.dart';

/// Origin where a barcode lookup resolved.
enum BarcodeProductSource {
  supabaseCache,
  localCache,
  openFoodFacts,
}

/// Result returned when resolving a scanned or typed product barcode.
class BarcodeLookupResult {
  const BarcodeLookupResult({
    required this.product,
    required this.source,
    this.isUserCorrected = false,
  });

  final FoodProduct product;
  final BarcodeProductSource source;
  final bool isUserCorrected;

  /// True when the product came from Supabase or local cache rather than Open Food Facts.
  bool get isFromCache =>
      source == BarcodeProductSource.supabaseCache ||
      source == BarcodeProductSource.localCache;
}

/// Serializes a cached barcode entry for `public.tf_barcode_cache`.
class BarcodeCacheEntry {
  static const int currentSchemaVersion = 2;

  const BarcodeCacheEntry({
    required this.product,
    this.source = 'openfoodfacts',
    this.updatedAt,
    this.schemaVersion = currentSchemaVersion,
    this.needsBackgroundRefresh = false,
  });

  final FoodProduct product;
  final String source;
  final DateTime? updatedAt;
  final int schemaVersion;
  final bool needsBackgroundRefresh;

  bool get isUserCorrected => source == 'user_corrected';

  Map<String, dynamic> toSupabaseRow({String? updatedByUserId}) {
    final cleanBarcode = product.barcode.trim();
    return {
      'barcode': cleanBarcode,
      'product_name': product.name.trim().isEmpty ? 'Alimento' : product.name.trim(),
      'brand': product.brand.trim(),
      'image_url': product.imageUrl.trim(),
      'calories_per_100g': product.caloriesPer100g < 0 ? 0.0 : product.caloriesPer100g,
      'protein_per_100g': product.proteinPer100g < 0 ? 0.0 : product.proteinPer100g,
      'carbs_per_100g': product.carbsPer100g < 0 ? 0.0 : product.carbsPer100g,
      'fat_per_100g': product.fatPer100g < 0 ? 0.0 : product.fatPer100g,
      'sugars_per_100g': (product.sugarsPer100g ?? 0) < 0
          ? 0.0
          : (product.sugarsPer100g ?? 0),
      'fiber_per_100g': product.fiberPer100g < 0 ? 0.0 : product.fiberPer100g,
      'salt_per_100g': (product.saltPer100g ?? 0) < 0
          ? 0.0
          : (product.saltPer100g ?? 0),
      'sodium_per_100g': product.sodiumPer100g < 0 ? 0.0 : product.sodiumPer100g,
      'saturated_fat_per_100g': (product.saturatedFatPer100g ?? 0) < 0
          ? 0.0
          : (product.saturatedFatPer100g ?? 0),
      'serving_quantity_g':
          product.servingQuantityG > 0 ? product.servingQuantityG : 100.0,
      'serving_label': product.servingLabel.trim().isEmpty
          ? '100 g'
          : product.servingLabel.trim(),
      'nova_group': product.novaGroup,
      'nutriscore_grade': product.nutriscoreGrade,
      'nutriscore_score': product.nutriscoreScore,
      'additives_count': product.additivesCount < 0 ? 0 : product.additivesCount,
      'source': source,
      if (updatedByUserId != null && updatedByUserId.isNotEmpty)
        'updated_by': updatedByUserId,
    };
  }

  factory BarcodeCacheEntry.fromSupabaseRow(Map<String, dynamic> row) {
    final barcode = (row['barcode'] ?? '').toString().trim();
    final servingG = (row['serving_quantity_g'] as num?)?.toDouble() ?? 100.0;
    final safeServingG = servingG > 0 ? servingG : 100.0;
    final servingLabel = (row['serving_label'] ?? '').toString().trim();
    final source = (row['source'] ?? 'openfoodfacts').toString();
    final product = FoodProduct(
      id: barcode.isEmpty ? (row['product_name'] ?? 'food').toString() : barcode,
      barcode: barcode,
      name: (row['product_name'] ?? 'Alimento').toString(),
      brand: (row['brand'] ?? '').toString(),
      imageUrl: (row['image_url'] ?? '').toString(),
      caloriesPer100g: (row['calories_per_100g'] as num?)?.toDouble() ?? 0,
      proteinPer100g: (row['protein_per_100g'] as num?)?.toDouble() ?? 0,
      carbsPer100g: (row['carbs_per_100g'] as num?)?.toDouble() ?? 0,
      fatPer100g: (row['fat_per_100g'] as num?)?.toDouble() ?? 0,
      servingQuantityG: safeServingG,
      servingLabel:
          servingLabel.isNotEmpty ? servingLabel : '${safeServingG.round()} g',
      sugarsPer100g: (row['sugars_per_100g'] as num?)?.toDouble(),
      fiberPer100g: (row['fiber_per_100g'] as num?)?.toDouble() ?? 0,
      saltPer100g: (row['salt_per_100g'] as num?)?.toDouble(),
      sodiumPer100g: (row['sodium_per_100g'] as num?)?.toDouble() ?? 0,
      saturatedFatPer100g:
          (row['saturated_fat_per_100g'] as num?)?.toDouble(),
      novaGroup: (row['nova_group'] as num?)?.toInt(),
      nutriscoreGrade: row['nutriscore_grade']?.toString(),
      nutriscoreScore: (row['nutriscore_score'] as num?)?.toInt(),
      additivesCount: (row['additives_count'] as num?)?.toInt() ?? 0,
      isUserCreated: source == 'user_corrected',
    );
    return BarcodeCacheEntry(
      product: product,
      source: source,
      updatedAt: DateTime.tryParse(row['updated_at']?.toString() ?? ''),
    );
  }
}

/// Abstract remote store for barcode lookups (implemented via Supabase `tf_barcode_cache`).
abstract interface class RemoteBarcodeCache {
  Future<BarcodeCacheEntry?> getByBarcode(String barcode);
  Future<bool> upsert(BarcodeCacheEntry entry);
}

/// Abstract local device cache for barcode lookups (backed by Isar / SharedPreferences).
abstract interface class LocalBarcodeCache {
  Future<BarcodeCacheEntry?> getByBarcode(String barcode);
  Future<void> save(BarcodeCacheEntry entry);
}

/// Reads and writes barcode entries from `public.tf_barcode_cache` safely.
class SupabaseBarcodeCache implements RemoteBarcodeCache {
  SupabaseBarcodeCache(
    this._client, {
    this.timeout = const Duration(seconds: 4),
  });

  static const tableName = 'tf_barcode_cache';

  final SupabaseClient? _client;
  final Duration timeout;

  @override
  Future<BarcodeCacheEntry?> getByBarcode(String barcode) async {
    final client = _client;
    final clean = barcode.trim();
    if (client == null || clean.isEmpty) {
      return null;
    }
    try {
      final row = await client
          .from(tableName)
          .select()
          .eq('barcode', clean)
          .maybeSingle()
          .timeout(timeout);
      if (row == null) {
        return null;
      }
      return BarcodeCacheEntry.fromSupabaseRow(Map<String, dynamic>.from(row));
    } catch (_) {
      // Missing table, timeout, RLS/offline errors fall back cleanly to local / Open Food Facts.
      return null;
    }
  }

  @override
  Future<bool> upsert(BarcodeCacheEntry entry) async {
    final client = _client;
    final clean = entry.product.barcode.trim();
    if (client == null || clean.isEmpty) {
      return false;
    }
    final userId = client.auth.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      return false;
    }
    try {
      await client
          .from(tableName)
          .upsert(
            entry.toSupabaseRow(updatedByUserId: userId),
            onConflict: 'barcode',
          )
          .timeout(timeout);
      return true;
    } catch (_) {
      return false;
    }
  }
}

/// Persists resolved barcode products locally in Isar (`AppCacheEntry`) with
/// a `SharedPreferences` backup for environments without native Isar binaries.
class IsarLocalBarcodeCache implements LocalBarcodeCache {
  IsarLocalBarcodeCache({this.maxEntries = 250});

  static const _cacheKey = 'trazofit.barcode_cache.v1';
  final int maxEntries;

  @override
  Future<BarcodeCacheEntry?> getByBarcode(String barcode) async {
    final clean = barcode.trim();
    if (clean.isEmpty) {
      return null;
    }
    final map = await _readMap();
    final raw = map[clean];
    if (raw is! Map) {
      return null;
    }
    try {
      final json = Map<String, dynamic>.from(raw);
      final productJson = json['product'];
      if (productJson is! Map) {
        return null;
      }
      final rawSchema = (json['schemaVersion'] as num?)?.toInt();
      final schemaVersion = rawSchema ?? 1;
      var product =
          FoodProduct.fromJson(Map<String, dynamic>.from(productJson));
      final source = (json['source'] ?? 'openfoodfacts').toString();
      final updatedAt =
          DateTime.tryParse((json['updatedAt'] ?? '').toString());
      final hasUnreliableLegacyZeroes =
          schemaVersion < BarcodeCacheEntry.currentSchemaVersion &&
          product.sugarsPer100g == 0 &&
          product.saltPer100g == 0 &&
          product.saturatedFatPer100g == 0;
      if (hasUnreliableLegacyZeroes) {
        product = product.copyWith(
          clearSugars: true,
          clearSalt: true,
          clearSaturatedFat: true,
        );
      }
      return BarcodeCacheEntry(
        product: product,
        source: source,
        updatedAt: updatedAt,
        schemaVersion: schemaVersion,
        needsBackgroundRefresh:
            hasUnreliableLegacyZeroes && source != 'user_corrected',
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(BarcodeCacheEntry entry) async {
    final clean = entry.product.barcode.trim();
    if (clean.isEmpty) {
      return;
    }
    final map = await _readMap();
    map.remove(clean);
    map[clean] = {
      'schemaVersion': entry.schemaVersion,
      'product': entry.product.toJson(),
      'source': entry.source,
      'updatedAt': (entry.updatedAt ?? DateTime.now().toUtc()).toIso8601String(),
    };
    while (map.length > maxEntries) {
      map.remove(map.keys.first);
    }
    await _writeMap(map);
  }

  Future<Map<String, dynamic>> _readMap() async {
    try {
      final isar = await IsarService.open();
      final entries = await isar.collection<AppCacheEntry>().where().findAll();
      for (final entry in entries) {
        if (entry.cacheKey == _cacheKey && entry.payloadJson.trim().isNotEmpty) {
          final decoded = jsonDecode(entry.payloadJson);
          if (decoded is Map) {
            return Map<String, dynamic>.from(decoded);
          }
        }
      }
    } catch (_) {
      // Fallback to SharedPreferences when Isar native libs are unavailable (e.g. unit tests).
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          return Map<String, dynamic>.from(decoded);
        }
      }
    } catch (_) {}
    return <String, dynamic>{};
  }

  Future<void> _writeMap(Map<String, dynamic> map) async {
    final payload = jsonEncode(map);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, payload);
    } catch (_) {}

    try {
      final isar = await IsarService.open();
      final collection = isar.collection<AppCacheEntry>();
      final entries = await collection.where().findAll();
      AppCacheEntry? existing;
      for (final item in entries) {
        if (item.cacheKey == _cacheKey) {
          existing = item;
          break;
        }
      }
      await isar.writeTxn(() async {
        if (existing == null) {
          await collection.put(
            AppCacheEntry(
              cacheKey: _cacheKey,
              payloadJson: payload,
              updatedAt: DateTime.now(),
            ),
          );
        } else {
          existing.payloadJson = payload;
          existing.updatedAt = DateTime.now();
          await collection.put(existing);
        }
      });
    } catch (_) {
      // Ignore if Isar cannot open on headless host; SharedPreferences copy already saved.
    }
  }
}

/// Checks whether a search string is a standard EAN/UPC barcode (8-14 digits).
bool isLikelyBarcode(String query) {
  return RegExp(r'^\d{8,14}$').hasMatch(query.trim());
}

/// Coordinates barcode lookup across Supabase `tf_barcode_cache`, local cache,
/// and Open Food Facts fallback, and persists user corrections back to cache.
class BarcodeCacheService {
  BarcodeCacheService({
    required OpenFoodFactsService openFoodFacts,
    required RemoteBarcodeCache remoteCache,
    LocalBarcodeCache? localCache,
  })  : _openFoodFacts = openFoodFacts,
        _remoteCache = remoteCache,
        _localCache = localCache;

  final OpenFoodFactsService _openFoodFacts;
  final RemoteBarcodeCache _remoteCache;
  final LocalBarcodeCache? _localCache;

  /// Looks up [barcode] in Supabase first (`tf_barcode_cache`), returning immediately
  /// if cached and mirroring into local cache. On miss or error, checks local cache
  /// and falls back to Open Food Facts (storing the fetched product in both caches).
  Future<BarcodeLookupResult?> lookupByBarcode(String barcode) async {
    final clean = barcode.trim();
    if (clean.isEmpty) {
      return null;
    }

    // 1. Check Supabase cache first for instant hit and community/user corrections.
    final remoteHit = await _safeGetRemote(clean);
    if (remoteHit != null) {
      await _safeSaveLocal(remoteHit);
      return BarcodeLookupResult(
        product: remoteHit.product,
        source: BarcodeProductSource.supabaseCache,
        isUserCorrected: remoteHit.isUserCorrected,
      );
    }

    // 2. Check local device cache before remote Open Food Facts API (faster & offline-ready).
    final localHit = await _safeGetLocal(clean);
    if (localHit != null) {
      if (localHit.needsBackgroundRefresh) {
        unawaited(_refreshLegacyEntryFromOpenFoodFacts(clean));
      }
      return BarcodeLookupResult(
        product: localHit.product,
        source: BarcodeProductSource.localCache,
        isUserCorrected: localHit.isUserCorrected,
      );
    }

    // 3. Fallback directly to Open Food Facts API and populate cache for next reads.
    final fromOff = await _openFoodFacts.findByBarcode(clean);
    if (fromOff == null) {
      return null;
    }
    final normalized = _normalizeBarcode(fromOff, clean);

    final entry = BarcodeCacheEntry(
      product: normalized,
      source: 'openfoodfacts',
      updatedAt: DateTime.now().toUtc(),
      schemaVersion: BarcodeCacheEntry.currentSchemaVersion,
    );
    await _safeSaveLocal(entry);
    await _safeUpsertRemote(entry);
    return BarcodeLookupResult(
      product: normalized,
      source: BarcodeProductSource.openFoodFacts,
    );
  }

  FoodProduct _normalizeBarcode(FoodProduct product, String cleanBarcode) {
    if (product.barcode.trim().isNotEmpty) {
      return product;
    }
    return product.copyWith(id: cleanBarcode, barcode: cleanBarcode);
  }

  Future<void> _refreshLegacyEntryFromOpenFoodFacts(String cleanBarcode) async {
    try {
      final fromOff = await _openFoodFacts.findByBarcode(cleanBarcode);
      if (fromOff == null) {
        return;
      }
      final entry = BarcodeCacheEntry(
        product: _normalizeBarcode(fromOff, cleanBarcode),
        source: 'openfoodfacts',
        updatedAt: DateTime.now().toUtc(),
        schemaVersion: BarcodeCacheEntry.currentSchemaVersion,
      );
      await _safeSaveLocal(entry);
      await _safeUpsertRemote(entry);
    } catch (_) {
      // Offline or transient Open Food Facts errors keep the local fallback intact.
    }
  }

  /// Persists a user-corrected or newly scanned [product] into local & Supabase cache.
  /// Returns `true` when the remote Supabase cache accepted the upsert.
  Future<bool> saveCorrectedProduct(
    FoodProduct product, {
    bool isUserCorrected = true,
  }) async {
    final clean = product.barcode.trim();
    if (clean.isEmpty) {
      return false;
    }
    final entry = BarcodeCacheEntry(
      product: product,
      source: isUserCorrected ? 'user_corrected' : 'openfoodfacts',
      updatedAt: DateTime.now().toUtc(),
    );
    await _safeSaveLocal(entry);
    return _safeUpsertRemote(entry);
  }

  Future<BarcodeCacheEntry?> _safeGetRemote(String barcode) async {
    try {
      return await _remoteCache.getByBarcode(barcode);
    } catch (_) {
      return null;
    }
  }

  Future<bool> _safeUpsertRemote(BarcodeCacheEntry entry) async {
    try {
      return await _remoteCache.upsert(entry);
    } catch (_) {
      return false;
    }
  }

  Future<BarcodeCacheEntry?> _safeGetLocal(String barcode) async {
    try {
      return await _localCache?.getByBarcode(barcode);
    } catch (_) {
      return null;
    }
  }

  Future<void> _safeSaveLocal(BarcodeCacheEntry entry) async {
    try {
      await _localCache?.save(entry);
    } catch (_) {}
  }
}

final remoteBarcodeCacheProvider = Provider<RemoteBarcodeCache>((ref) {
  return SupabaseBarcodeCache(ref.watch(supabaseClientProvider));
});

final localBarcodeCacheProvider = Provider<LocalBarcodeCache>((ref) {
  return IsarLocalBarcodeCache();
});

final barcodeCacheServiceProvider = Provider<BarcodeCacheService>((ref) {
  return BarcodeCacheService(
    openFoodFacts: ref.watch(foodApiServiceProvider),
    remoteCache: ref.watch(remoteBarcodeCacheProvider),
    localCache: ref.watch(localBarcodeCacheProvider),
  );
});
