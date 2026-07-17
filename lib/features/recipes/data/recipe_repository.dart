import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/app_models.dart';

enum RecipeCategory { breakfast, lunch, snack, dinner }

extension RecipeCategoryLabel on RecipeCategory {
  String get label {
    return switch (this) {
      RecipeCategory.breakfast => 'Desayunos',
      RecipeCategory.lunch => 'Almuerzos',
      RecipeCategory.snack => 'Meriendas',
      RecipeCategory.dinner => 'Cenas',
    };
  }

  MealType get mealType {
    return switch (this) {
      RecipeCategory.breakfast => MealType.breakfast,
      RecipeCategory.lunch => MealType.lunch,
      RecipeCategory.snack => MealType.snacks,
      RecipeCategory.dinner => MealType.dinner,
    };
  }
}

class RecipeIngredient {
  const RecipeIngredient({
    required this.name,
    required this.amount,
  });

  final String name;
  final String amount;
}

class RecipeMacroSummary {
  const RecipeMacroSummary({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
  });

  final int calories;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
}

class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.category,
    required this.imageUrl,
    required this.minutes,
    required this.difficulty,
    required this.portions,
    required this.servingGrams,
    required this.ingredients,
    required this.steps,
    required this.macros,
  });

  final String id;
  final String name;
  final RecipeCategory category;
  final String imageUrl;
  final int minutes;
  final String difficulty;
  final int portions;
  final double servingGrams;
  final List<RecipeIngredient> ingredients;
  final List<String> steps;
  final RecipeMacroSummary macros;

  FoodProduct toFoodProduct() {
    final factor = servingGrams <= 0 ? 1.0 : 100.0 / servingGrams;
    return FoodProduct(
      id: 'recipe_$id',
      barcode: '',
      name: name,
      brand: 'Receta Trazofit',
      imageUrl: imageUrl,
      caloriesPer100g: macros.calories * factor,
      proteinPer100g: macros.protein * factor,
      carbsPer100g: macros.carbs * factor,
      fatPer100g: macros.fat * factor,
      servingQuantityG: servingGrams,
      servingLabel: '1 ración',
      fiberPer100g: macros.fiber * factor,
    );
  }
}

final recipesProvider = Provider<List<Recipe>>((ref) => _recipes);

const _recipes = <Recipe>[
  Recipe(
    id: 'overnight_oats',
    name: 'Overnight oats proteicas',
    category: RecipeCategory.breakfast,
    imageUrl:
        'https://images.unsplash.com/photo-1517673400267-0251440c45dc?auto=format&fit=crop&w=1200&q=80',
    minutes: 8,
    difficulty: 'Fácil',
    portions: 1,
    servingGrams: 320,
    ingredients: [
      RecipeIngredient(name: 'Copos de avena', amount: '60 g'),
      RecipeIngredient(name: 'Yogur griego natural', amount: '170 g'),
      RecipeIngredient(name: 'Proteína whey vainilla', amount: '30 g'),
      RecipeIngredient(name: 'Arándanos', amount: '60 g'),
      RecipeIngredient(name: 'Semillas de chía', amount: '10 g'),
    ],
    steps: [
      'Mezcla la avena, el yogur y la proteína hasta que quede uniforme.',
      'Añade las semillas de chía y remueve bien.',
      'Deja reposar en la nevera durante la noche.',
      'Sirve con arándanos por encima antes de comer.',
    ],
    macros: RecipeMacroSummary(
      calories: 468,
      protein: 39,
      carbs: 46,
      fat: 13,
      fiber: 9,
    ),
  ),
  Recipe(
    id: 'toast_eggs',
    name: 'Tostadas con aguacate y huevos',
    category: RecipeCategory.breakfast,
    imageUrl:
        'https://images.unsplash.com/photo-1525351484163-7529414344d8?auto=format&fit=crop&w=1200&q=80',
    minutes: 12,
    difficulty: 'Fácil',
    portions: 1,
    servingGrams: 290,
    ingredients: [
      RecipeIngredient(name: 'Pan integral', amount: '2 rebanadas'),
      RecipeIngredient(name: 'Huevos', amount: '2 unidades'),
      RecipeIngredient(name: 'Aguacate', amount: '70 g'),
      RecipeIngredient(name: 'Tomate cherry', amount: '60 g'),
    ],
    steps: [
      'Tuesta el pan integral.',
      'Cocina los huevos al gusto.',
      'Machaca el aguacate y repártelo sobre las tostadas.',
      'Añade los huevos y termina con el tomate por encima.',
    ],
    macros: RecipeMacroSummary(
      calories: 412,
      protein: 22,
      carbs: 28,
      fat: 23,
      fiber: 8,
    ),
  ),
  Recipe(
    id: 'chicken_rice',
    name: 'Bowl de pollo con arroz',
    category: RecipeCategory.lunch,
    imageUrl:
        'https://images.unsplash.com/photo-1604908176997-125f25cc6f3d?auto=format&fit=crop&w=1200&q=80',
    minutes: 22,
    difficulty: 'Media',
    portions: 1,
    servingGrams: 430,
    ingredients: [
      RecipeIngredient(name: 'Pechuga de pollo', amount: '180 g'),
      RecipeIngredient(name: 'Arroz jazmín cocido', amount: '180 g'),
      RecipeIngredient(name: 'Brócoli', amount: '100 g'),
      RecipeIngredient(name: 'Aceite de oliva', amount: '10 g'),
      RecipeIngredient(name: 'Salsa de soja baja en sal', amount: '15 ml'),
    ],
    steps: [
      'Cocina el arroz y reserva.',
      'Saltea el pollo con el aceite hasta que quede dorado.',
      'Añade el brócoli y cocina un par de minutos.',
      'Sirve todo junto y termina con la salsa de soja.',
    ],
    macros: RecipeMacroSummary(
      calories: 612,
      protein: 49,
      carbs: 58,
      fat: 20,
      fiber: 6,
    ),
  ),
  Recipe(
    id: 'salmon_potato',
    name: 'Salmón con patata asada',
    category: RecipeCategory.lunch,
    imageUrl:
        'https://images.unsplash.com/photo-1467003909585-2f8a72700288?auto=format&fit=crop&w=1200&q=80',
    minutes: 28,
    difficulty: 'Media',
    portions: 1,
    servingGrams: 410,
    ingredients: [
      RecipeIngredient(name: 'Lomo de salmón', amount: '170 g'),
      RecipeIngredient(name: 'Patata', amount: '220 g'),
      RecipeIngredient(name: 'Espárragos', amount: '100 g'),
      RecipeIngredient(name: 'Aceite de oliva', amount: '8 g'),
    ],
    steps: [
      'Hornea la patata en dados con un poco de aceite.',
      'Marca el salmón a la plancha o al horno.',
      'Saltea ligeramente los espárragos.',
      'Sirve todo junto y ajusta sal y especias al final.',
    ],
    macros: RecipeMacroSummary(
      calories: 584,
      protein: 40,
      carbs: 36,
      fat: 28,
      fiber: 5,
    ),
  ),
  Recipe(
    id: 'yogurt_bowl',
    name: 'Bol de yogur, plátano y crema de cacahuete',
    category: RecipeCategory.snack,
    imageUrl:
        'https://images.unsplash.com/photo-1488477181946-6428a0291777?auto=format&fit=crop&w=1200&q=80',
    minutes: 5,
    difficulty: 'Fácil',
    portions: 1,
    servingGrams: 250,
    ingredients: [
      RecipeIngredient(name: 'Yogur griego 0%', amount: '170 g'),
      RecipeIngredient(name: 'Plátano', amount: '100 g'),
      RecipeIngredient(name: 'Crema de cacahuete', amount: '15 g'),
      RecipeIngredient(name: 'Canela', amount: 'Al gusto'),
    ],
    steps: [
      'Pon el yogur en un bol.',
      'Añade el plátano en rodajas.',
      'Termina con la crema de cacahuete y un poco de canela.',
    ],
    macros: RecipeMacroSummary(
      calories: 298,
      protein: 20,
      carbs: 27,
      fat: 11,
      fiber: 3,
    ),
  ),
  Recipe(
    id: 'protein_smoothie',
    name: 'Batido post-entreno',
    category: RecipeCategory.snack,
    imageUrl:
        'https://images.unsplash.com/photo-1572441713132-51c75654db73?auto=format&fit=crop&w=1200&q=80',
    minutes: 4,
    difficulty: 'Fácil',
    portions: 1,
    servingGrams: 390,
    ingredients: [
      RecipeIngredient(name: 'Leche semidesnatada', amount: '250 ml'),
      RecipeIngredient(name: 'Proteína whey', amount: '30 g'),
      RecipeIngredient(name: 'Plátano', amount: '120 g'),
      RecipeIngredient(name: 'Copos de avena', amount: '25 g'),
    ],
    steps: [
      'Añade todos los ingredientes a la batidora.',
      'Tritura hasta que quede una textura uniforme.',
      'Sirve frío y tómalo al momento.',
    ],
    macros: RecipeMacroSummary(
      calories: 372,
      protein: 31,
      carbs: 41,
      fat: 8,
      fiber: 4,
    ),
  ),
  Recipe(
    id: 'turkey_wrap',
    name: 'Wrap de pavo y hummus',
    category: RecipeCategory.dinner,
    imageUrl:
        'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=1200&q=80',
    minutes: 10,
    difficulty: 'Fácil',
    portions: 1,
    servingGrams: 280,
    ingredients: [
      RecipeIngredient(name: 'Tortilla integral', amount: '1 unidad'),
      RecipeIngredient(name: 'Fiambre de pavo', amount: '120 g'),
      RecipeIngredient(name: 'Hummus', amount: '35 g'),
      RecipeIngredient(name: 'Lechuga', amount: '40 g'),
      RecipeIngredient(name: 'Tomate', amount: '60 g'),
    ],
    steps: [
      'Unta el hummus sobre la tortilla.',
      'Añade el pavo y las verduras.',
      'Enrolla con firmeza y corta en dos mitades.',
    ],
    macros: RecipeMacroSummary(
      calories: 388,
      protein: 31,
      carbs: 27,
      fat: 14,
      fiber: 6,
    ),
  ),
  Recipe(
    id: 'beef_stir_fry',
    name: 'Ternera salteada con verduras',
    category: RecipeCategory.dinner,
    imageUrl:
        'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&w=1200&q=80',
    minutes: 18,
    difficulty: 'Media',
    portions: 1,
    servingGrams: 360,
    ingredients: [
      RecipeIngredient(name: 'Ternera magra', amount: '170 g'),
      RecipeIngredient(name: 'Pimientos', amount: '100 g'),
      RecipeIngredient(name: 'Calabacín', amount: '120 g'),
      RecipeIngredient(name: 'Arroz cocido', amount: '100 g'),
      RecipeIngredient(name: 'Aceite de sésamo', amount: '8 g'),
    ],
    steps: [
      'Saltea la ternera a fuego fuerte durante un par de minutos.',
      'Añade las verduras y cocina hasta que queden tiernas pero firmes.',
      'Sirve con el arroz ya cocido.',
    ],
    macros: RecipeMacroSummary(
      calories: 521,
      protein: 37,
      carbs: 34,
      fat: 25,
      fiber: 5,
    ),
  ),
];
