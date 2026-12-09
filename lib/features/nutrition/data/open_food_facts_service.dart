import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/models/app_models.dart';

final foodApiServiceProvider = Provider<OpenFoodFactsService>((ref) {
  return OpenFoodFactsService();
});

class OpenFoodFactsService {
  OpenFoodFactsService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _host = 'world.openfoodfacts.org';
  static const _fields =
      'code,product_name,product_name_es,generic_name,brands,image_front_small_url,image_url,nutriments,serving_quantity,serving_size,nova_group,nutriscore_grade,nutriscore_score,additives_tags,categories_tags';

  Future<FoodProduct?> findByBarcode(String barcode) async {
    final clean = barcode.trim();
    if (clean.isEmpty) {
      return null;
    }
    final uri = Uri.https(
      _host,
      '/api/v2/product/$clean.json',
      {'fields': _fields},
    );
    final response = await _client.get(uri, headers: _headers);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw FoodApiException('No se pudo consultar Open Food Facts.');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      return null;
    }
    if (decoded['status'] == 0 || decoded['product'] is! Map) {
      return null;
    }
    return _parseProduct(
      Map<String, dynamic>.from(decoded['product'] as Map),
      fallbackBarcode: clean,
    );
  }

  Future<List<FoodProduct>> searchByName(String query) async {
    final clean = query.trim();
    if (clean.length < 2) {
      return const [];
    }
    final uri = Uri.https(
      _host,
      '/cgi/search.pl',
      {
        'search_terms': clean,
        'search_simple': '1',
        'action': 'process',
        'json': '1',
        'page_size': '24',
        'fields': _fields,
      },
    );
    final response = await _client.get(uri, headers: _headers);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw FoodApiException('No se pudo buscar alimentos.');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      return const [];
    }
    final products = decoded['products'];
    if (products is! List) {
      return const [];
    }
    return products
        .whereType<Map>()
        .map((item) => _parseProduct(Map<String, dynamic>.from(item)))
        .where((product) => product.name.trim().isNotEmpty)
        .toList();
  }

  Map<String, String> get _headers {
    return {
      'Accept': 'application/json',
      'User-Agent': 'Trazofit/1.0 Flutter nutrition scanner',
    };
  }

  FoodProduct _parseProduct(
    Map<String, dynamic> json, {
    String fallbackBarcode = '',
  }) {
    final nutriments = Map<String, dynamic>.from(json['nutriments'] as Map? ?? {});
    final barcode = json['code']?.toString() ?? fallbackBarcode;
    final name = _firstText(json, const [
      'product_name_es',
      'product_name',
      'generic_name',
    ]);
    final servingQuantity = _servingQuantity(json);
    return FoodProduct(
      id: barcode.trim().isEmpty ? _slug(name) : barcode,
      barcode: barcode,
      name: name.trim().isEmpty ? 'Alimento sin nombre' : name,
      brand: json['brands']?.toString() ?? '',
      imageUrl: _firstText(json, const ['image_front_small_url', 'image_url']),
      caloriesPer100g: _energyKcal(nutriments),
      proteinPer100g: _number(nutriments, const ['proteins_100g', 'proteins']),
      carbsPer100g: _number(
        nutriments,
        const ['carbohydrates_100g', 'carbohydrates'],
      ),
      fatPer100g: _number(nutriments, const ['fat_100g', 'fat']),
      servingQuantityG: servingQuantity,
      servingLabel: json['serving_size']?.toString().trim().isNotEmpty ?? false
          ? json['serving_size'].toString()
          : '${servingQuantity.toStringAsFixed(0)} g',
      sugarsPer100g: _nullableNumber(
        nutriments,
        const ['sugars_100g', 'sugars'],
      ),
      fiberPer100g: _number(nutriments, const ['fiber_100g', 'fiber']),
      saltPer100g: _nullableNumber(nutriments, const ['salt_100g', 'salt']),
      sodiumPer100g: _number(nutriments, const ['sodium_100g', 'sodium']),
      novaGroup: (json['nova_group'] as num?)?.toInt(),
      nutriscoreGrade: json['nutriscore_grade']?.toString().toLowerCase(),
      nutriscoreScore: (json['nutriscore_score'] as num?)?.toInt(),
      additivesCount: (json['additives_tags'] as List?)?.length ?? 0,
      additiveTags: _stringTags(json['additives_tags']),
      categoryTags: _stringTags(json['categories_tags']),
      saturatedFatPer100g: _nullableNumber(
        nutriments,
        const ['saturated-fat_100g', 'saturated-fat'],
      ),
    );
  }

  List<String> _stringTags(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .map((item) => item.toString().trim().toLowerCase())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  String _firstText(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) {
        return value;
      }
    }
    return '';
  }

  double _energyKcal(Map<String, dynamic> nutriments) {
    final kcal = _number(nutriments, const [
      'energy-kcal_100g',
      'energy-kcal',
      'energy_kcal_100g',
    ]);
    if (kcal > 0) {
      return kcal;
    }
    final kj = _number(nutriments, const ['energy_100g', 'energy']);
    return kj > 0 ? kj / 4.184 : 0;
  }

  double? _nullableNumber(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is num) {
        return value.toDouble();
      }
      if (value is String) {
        final parsed = double.tryParse(value.trim().replaceAll(',', '.'));
        if (parsed != null) {
          return parsed;
        }
      }
    }
    return null;
  }

  double _number(Map<String, dynamic> json, List<String> keys) {
    return _nullableNumber(json, keys) ?? 0;
  }

  double _servingQuantity(Map<String, dynamic> json) {
    final direct = json['serving_quantity'];
    if (direct is num && direct > 0) {
      return direct.toDouble();
    }
    if (direct is String) {
      final parsed = double.tryParse(direct.replaceAll(',', '.'));
      if (parsed != null && parsed > 0) {
        return parsed;
      }
    }
    final servingSize = json['serving_size']?.toString() ?? '';
    final match = RegExp(r'(\d+(?:[,.]\d+)?)').firstMatch(servingSize);
    if (match != null) {
      final parsed = double.tryParse(match.group(1)!.replaceAll(',', '.'));
      if (parsed != null && parsed > 0) {
        return parsed;
      }
    }
    return 100;
  }

  String _slug(String input) {
    final slug = input
        .toLowerCase()
        .replaceAll(RegExp('[^a-z0-9]+'), '-')
        .replaceAll(RegExp('^-|-\$'), '');
    return slug.isEmpty ? DateTime.now().microsecondsSinceEpoch.toString() : slug;
  }
}

class FoodApiException implements Exception {
  const FoodApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
