import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

final nutritionOcrServiceProvider = Provider<NutritionOcrService>((ref) {
  return NutritionOcrService();
});

class NutritionOcrService {
  Future<NutritionOcrDraft> extractDraft({
    required String frontImagePath,
    required String nutritionImagePath,
  }) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final front = await recognizer.processImage(
        InputImage.fromFilePath(frontImagePath),
      );
      final nutrition = await recognizer.processImage(
        InputImage.fromFilePath(nutritionImagePath),
      );
      return _parse(front.text, nutrition.text);
    } finally {
      await recognizer.close();
    }
  }

  NutritionOcrDraft _parse(String frontText, String nutritionText) {
    final frontLines = _cleanLines(frontText);
    final nutritionLines = _cleanLines(nutritionText);
    final allNutrition = nutritionLines.join(' ');

    return NutritionOcrDraft(
      name: frontLines.isNotEmpty ? frontLines.first : '',
      brand: frontLines.length > 1 ? frontLines[1] : '',
      servingQuantityG: _servingGrams(allNutrition),
      calories: _calories(nutritionLines),
      fatG: _valueAfter(nutritionLines, const [
        'grasas',
        'grasa',
        'fat',
      ]),
      carbsG: _valueAfter(nutritionLines, const [
        'hidratos',
        'carbohidratos',
        'carbohydrates',
      ]),
      sugarsG: _valueAfter(nutritionLines, const [
        'azúcares',
        'azucares',
        'sugars',
      ]),
      fiberG: _valueAfter(nutritionLines, const [
        'fibra',
        'fiber',
      ]),
      proteinG: _valueAfter(nutritionLines, const [
        'proteínas',
        'proteinas',
        'protein',
      ]),
      saltG: _valueAfter(nutritionLines, const [
        'sal',
        'salt',
      ]),
      sodiumG: _valueAfter(nutritionLines, const [
        'sodio',
        'sodium',
      ]),
    );
  }

  List<String> _cleanLines(String text) {
    return text
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.length > 1)
        .toList();
  }

  double _servingGrams(String text) {
    final lower = text.toLowerCase();
    final servingMatch = RegExp(
      r'(porci[oó]n|raci[oó]n|serving)[^\d]*(\d+(?:[,.]\d+)?)\s*g',
    ).firstMatch(lower);
    if (servingMatch != null) {
      return _parseNumber(servingMatch.group(2)) ?? 100;
    }
    final gramsMatch = RegExp(r'(\d+(?:[,.]\d+)?)\s*g').firstMatch(lower);
    return _parseNumber(gramsMatch?.group(1)) ?? 100;
  }

  double _calories(List<String> lines) {
    for (final line in lines) {
      final lower = line.toLowerCase();
      if (!lower.contains('kcal') &&
          !lower.contains('calor') &&
          !lower.contains('energ')) {
        continue;
      }
      final kcalMatch = RegExp(r'(\d+(?:[,.]\d+)?)\s*kcal').firstMatch(lower);
      if (kcalMatch != null) {
        return _parseNumber(kcalMatch.group(1)) ?? 0;
      }
      final numbers = _numbers(lower);
      if (numbers.isNotEmpty) {
        return numbers.last;
      }
    }
    return 0;
  }

  double _valueAfter(List<String> lines, List<String> labels) {
    for (var index = 0; index < lines.length; index++) {
      final lower = lines[index].toLowerCase();
      if (!labels.any(lower.contains)) {
        continue;
      }
      final combined = '$lower ${index + 1 < lines.length ? lines[index + 1] : ''}';
      final numbers = _numbers(combined);
      if (numbers.isNotEmpty) {
        return numbers.first;
      }
    }
    return 0;
  }

  List<double> _numbers(String text) {
    return RegExp(r'(\d+(?:[,.]\d+)?)')
        .allMatches(text)
        .map((match) => _parseNumber(match.group(1)))
        .whereType<double>()
        .toList();
  }

  double? _parseNumber(String? value) {
    if (value == null) {
      return null;
    }
    return double.tryParse(value.replaceAll(',', '.'));
  }
}

class NutritionOcrDraft {
  const NutritionOcrDraft({
    required this.name,
    required this.brand,
    required this.servingQuantityG,
    required this.calories,
    required this.fatG,
    required this.carbsG,
    required this.sugarsG,
    required this.fiberG,
    required this.proteinG,
    required this.saltG,
    required this.sodiumG,
  });

  final String name;
  final String brand;
  final double servingQuantityG;
  final double calories;
  final double fatG;
  final double carbsG;
  final double sugarsG;
  final double fiberG;
  final double proteinG;
  final double saltG;
  final double sodiumG;
}
