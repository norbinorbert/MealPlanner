import '../../../core/formatting/quantity.dart';

class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.mealType,
    required this.nutrition,
    required this.ingredients,
    required this.imageAssetPath,
    this.prepTimeMinutes,
    this.servings,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String mealType;

  /// Preparation time, or `null` when the API did not provide it.
  final int? prepTimeMinutes;

  /// Number of servings, or `null` when the API did not provide it.
  final int? servings;

  /// Nutrition values of one serving.
  final RecipeNutrition nutrition;
  final List<RecipeIngredient> ingredients;
  final String imageAssetPath;
  final String? imageUrl;
}

/// Nutrition values of one serving; a value is `null` when it is unknown.
class RecipeNutrition {
  const RecipeNutrition({
    this.energyKcal,
    this.proteinGrams,
    this.carbohydrateGrams,
    this.fatGrams,
  });

  final int? energyKcal;
  final int? proteinGrams;
  final int? carbohydrateGrams;
  final int? fatGrams;
}

class RecipeIngredient {
  const RecipeIngredient({
    required this.name,
    required this.unit,
    this.amount,
  });

  final String name;

  /// Quantity in [unit], or `null` for quantities such as "to taste".
  final double? amount;
  final String unit;

  String get amountLabel => formatQuantity(amount, unit);
}
