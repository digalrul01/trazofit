import '../../../core/models/app_models.dart';

abstract final class LocalFoodCatalog {
  static List<FoodProduct> search(String query) {
    final clean = _normalize(query);
    if (clean.length < 2) {
      return _commonFoods.take(12).toList();
    }
    return _commonFoods.where((food) {
      final haystack = _normalize('${food.name} ${food.brand}');
      return haystack.contains(clean) || clean.contains(haystack);
    }).toList();
  }

  static FoodProduct standardProductFor({
    required String name,
    required StandardFoodCategory category,
  }) {
    final cleanName = name.trim().isEmpty ? category.defaultName : name.trim();
    return FoodProduct(
      id: 'standard-${category.id}-${DateTime.now().microsecondsSinceEpoch}',
      barcode: '',
      name: cleanName,
      brand: 'Estimación Trazofit',
      imageUrl: '',
      caloriesPer100g: category.caloriesPer100g,
      proteinPer100g: category.proteinPer100g,
      carbsPer100g: category.carbsPer100g,
      fatPer100g: category.fatPer100g,
      servingQuantityG: category.servingQuantityG,
      servingLabel: '${category.servingQuantityG.toStringAsFixed(0)} g/ml',
      sugarsPer100g: category.sugarsPer100g,
      fiberPer100g: category.fiberPer100g,
      saltPer100g: category.saltPer100g,
      sodiumPer100g: category.sodiumPer100g,
      isUserCreated: true,
    );
  }

  static const categories = [
    StandardFoodCategory(
      id: 'black_coffee',
      label: 'Café solo / infusión',
      defaultName: 'Café solo',
      servingQuantityG: 200,
      caloriesPer100g: 2,
      proteinPer100g: 0.1,
      carbsPer100g: 0,
      fatPer100g: 0,
    ),
    StandardFoodCategory(
      id: 'coffee_milk',
      label: 'Café con leche',
      defaultName: 'Café con leche',
      servingQuantityG: 250,
      caloriesPer100g: 32,
      proteinPer100g: 2.1,
      carbsPer100g: 3.2,
      fatPer100g: 1.3,
      sugarsPer100g: 3.2,
      saltPer100g: 0.09,
    ),
    StandardFoodCategory(
      id: 'fruit',
      label: 'Fruta',
      defaultName: 'Fruta',
      servingQuantityG: 150,
      caloriesPer100g: 58,
      proteinPer100g: 0.6,
      carbsPer100g: 13.5,
      fatPer100g: 0.2,
      sugarsPer100g: 10.5,
      fiberPer100g: 2.4,
    ),
    StandardFoodCategory(
      id: 'lean_protein',
      label: 'Proteína magra',
      defaultName: 'Proteína magra',
      servingQuantityG: 150,
      caloriesPer100g: 120,
      proteinPer100g: 23,
      carbsPer100g: 0,
      fatPer100g: 2.5,
      saltPer100g: 0.18,
    ),
    StandardFoodCategory(
      id: 'carb_cooked',
      label: 'Arroz/pasta/patata cocida',
      defaultName: 'Carbohidrato cocido',
      servingQuantityG: 180,
      caloriesPer100g: 130,
      proteinPer100g: 2.7,
      carbsPer100g: 28,
      fatPer100g: 0.3,
      fiberPer100g: 1,
    ),
    StandardFoodCategory(
      id: 'dairy',
      label: 'Lácteo natural',
      defaultName: 'Lácteo natural',
      servingQuantityG: 125,
      caloriesPer100g: 64,
      proteinPer100g: 4,
      carbsPer100g: 4.7,
      fatPer100g: 3.2,
      sugarsPer100g: 4.7,
      saltPer100g: 0.12,
    ),
    StandardFoodCategory(
      id: 'nuts',
      label: 'Frutos secos',
      defaultName: 'Frutos secos',
      servingQuantityG: 30,
      caloriesPer100g: 590,
      proteinPer100g: 20,
      carbsPer100g: 18,
      fatPer100g: 50,
      sugarsPer100g: 4.5,
      fiberPer100g: 8,
    ),
    StandardFoodCategory(
      id: 'mixed_meal',
      label: 'Comida mixta',
      defaultName: 'Comida mixta',
      servingQuantityG: 350,
      caloriesPer100g: 165,
      proteinPer100g: 9,
      carbsPer100g: 18,
      fatPer100g: 6,
      fiberPer100g: 2,
      saltPer100g: 0.55,
    ),
  ];

  static final _commonFoods = <FoodProduct>[
    _food(
      id: 'local_black_coffee',
      name: 'Café solo',
      brand: 'Estimación Trazofit',
      calories: 2,
      protein: 0.1,
      carbs: 0,
      fat: 0,
      serving: 200,
    ),
    _food(
      id: 'local_coffee_milk',
      name: 'Café con leche',
      brand: 'Estimación Trazofit',
      calories: 32,
      protein: 2.1,
      carbs: 3.2,
      fat: 1.3,
      sugars: 3.2,
      salt: 0.09,
      serving: 250,
    ),
    _food(
      id: 'local_milk',
      name: 'Leche semidesnatada',
      brand: 'Estimación Trazofit',
      calories: 46,
      protein: 3.2,
      carbs: 4.8,
      fat: 1.6,
      sugars: 4.8,
      salt: 0.1,
      serving: 250,
    ),
    _food(
      id: 'local_banana',
      name: 'Plátano',
      brand: 'Estimación Trazofit',
      calories: 89,
      protein: 1.1,
      carbs: 22.8,
      fat: 0.3,
      sugars: 12.2,
      fiber: 2.6,
      serving: 120,
    ),
    _food(
      id: 'local_oats',
      name: 'Copos de avena',
      brand: 'Estimación Trazofit',
      calories: 370,
      protein: 13.5,
      carbs: 58.7,
      fat: 7,
      sugars: 1,
      fiber: 10,
      serving: 50,
    ),
    _food(
      id: 'local_chicken',
      name: 'Pechuga de pollo',
      brand: 'Estimación Trazofit',
      calories: 110,
      protein: 23,
      carbs: 0,
      fat: 1.5,
      salt: 0.18,
      serving: 150,
    ),
    _food(
      id: 'local_rice',
      name: 'Arroz blanco cocido',
      brand: 'Estimación Trazofit',
      calories: 130,
      protein: 2.7,
      carbs: 28,
      fat: 0.3,
      fiber: 0.4,
      serving: 180,
    ),
    _food(
      id: 'local_egg',
      name: 'Huevo',
      brand: 'Estimación Trazofit',
      calories: 143,
      protein: 12.6,
      carbs: 0.7,
      fat: 9.5,
      salt: 0.36,
      serving: 60,
    ),
    _food(
      id: 'local_greek_yogurt',
      name: 'Yogur griego natural',
      brand: 'Estimación Trazofit',
      calories: 97,
      protein: 9,
      carbs: 3.6,
      fat: 5,
      sugars: 3.6,
      salt: 0.1,
      serving: 125,
    ),
    _food(
      id: 'local_whey',
      name: 'Proteína whey',
      brand: 'Estimación Trazofit',
      calories: 390,
      protein: 78,
      carbs: 8,
      fat: 6,
      sugars: 4,
      salt: 0.6,
      serving: 30,
    ),
  ];

  static FoodProduct _food({
    required String id,
    required String name,
    required String brand,
    required double calories,
    required double protein,
    required double carbs,
    required double fat,
    required double serving,
    double sugars = 0,
    double fiber = 0,
    double salt = 0,
    double sodium = 0,
  }) {
    return FoodProduct(
      id: id,
      barcode: '',
      name: name,
      brand: brand,
      imageUrl: '',
      caloriesPer100g: calories,
      proteinPer100g: protein,
      carbsPer100g: carbs,
      fatPer100g: fat,
      servingQuantityG: serving,
      servingLabel: '${serving.toStringAsFixed(0)} g/ml',
      sugarsPer100g: sugars,
      fiberPer100g: fiber,
      saltPer100g: salt,
      sodiumPer100g: sodium,
      isUserCreated: false,
    );
  }

  static String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ñ', 'n')
        .trim();
  }
}

class StandardFoodCategory {
  const StandardFoodCategory({
    required this.id,
    required this.label,
    required this.defaultName,
    required this.servingQuantityG,
    required this.caloriesPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatPer100g,
    this.sugarsPer100g = 0,
    this.fiberPer100g = 0,
    this.saltPer100g = 0,
    this.sodiumPer100g = 0,
  });

  final String id;
  final String label;
  final String defaultName;
  final double servingQuantityG;
  final double caloriesPer100g;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatPer100g;
  final double sugarsPer100g;
  final double fiberPer100g;
  final double saltPer100g;
  final double sodiumPer100g;
}
