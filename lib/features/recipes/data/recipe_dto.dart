import '../../../core/network/json_values.dart';
import '../domain/recipe.dart';

/// A recipe as returned by the backend's `GET /recipes`.
///
/// The same JSON shape is stored in the local cache, so [toJson] produces
/// what [RecipeDto.fromJson] reads.
class RecipeDto {
  const RecipeDto({
    required this.id,
    required this.name,
    this.mealType,
    this.prepTimeMinutes,
    this.servings,
    this.imageUrl,
    this.energyKcal,
    this.proteinGrams,
    this.carbohydrateGrams,
    this.fatGrams,
    this.ingredients = const [],
  });

  /// Reads a recipe from decoded JSON without trusting its types.
  ///
  /// Missing or unusable optional values become `null`; ingredients without
  /// a name are dropped. Check [isValid] before using the result.
  factory RecipeDto.fromJson(Map<String, dynamic> json) {
    final nutrition = json['nutrition'];
    final ingredients = json['ingredients'];
    return RecipeDto(
      id: readText(json['id']) ?? '',
      name: readText(json['name']) ?? '',
      mealType: readText(json['mealType']),
      prepTimeMinutes: readWholeNumber(json['prepTimeMinutes'], min: 1),
      servings: readWholeNumber(json['servings'], min: 1),
      imageUrl: readText(json['imageUrl']),
      energyKcal: nutrition is Map
          ? readWholeNumber(nutrition['energyKcal'])
          : null,
      proteinGrams: nutrition is Map
          ? readWholeNumber(nutrition['proteinGrams'])
          : null,
      carbohydrateGrams: nutrition is Map
          ? readWholeNumber(nutrition['carbohydrateGrams'])
          : null,
      fatGrams: nutrition is Map
          ? readWholeNumber(nutrition['fatGrams'])
          : null,
      ingredients: [
        if (ingredients is List)
          for (final ingredient in ingredients)
            if (ingredient is Map<String, dynamic> &&
                readText(ingredient['name']) != null)
              RecipeIngredientDto.fromJson(ingredient),
      ],
    );
  }

  final String id;
  final String name;
  final String? mealType;
  final int? prepTimeMinutes;
  final int? servings;
  final String? imageUrl;
  final int? energyKcal;
  final int? proteinGrams;
  final int? carbohydrateGrams;
  final int? fatGrams;
  final List<RecipeIngredientDto> ingredients;

  /// Whether the recipe can be identified and named.
  ///
  /// A record without an ID cannot be opened or marked as a favorite, so it
  /// is rejected instead of being shown with made-up values.
  bool get isValid => id.isNotEmpty && name.isNotEmpty;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'mealType': mealType,
      'prepTimeMinutes': prepTimeMinutes,
      'servings': servings,
      'imageUrl': imageUrl,
      'nutrition': {
        'energyKcal': energyKcal,
        'proteinGrams': proteinGrams,
        'carbohydrateGrams': carbohydrateGrams,
        'fatGrams': fatGrams,
      },
      'ingredients': [
        for (final ingredient in ingredients) ingredient.toJson(),
      ],
    };
  }

  /// Converts this API record into the model used by the rest of the app.
  Recipe toDomain() {
    return Recipe(
      id: id,
      name: name,
      mealType: mealType ?? 'Other',
      prepTimeMinutes: prepTimeMinutes,
      servings: servings,
      nutrition: RecipeNutrition(
        energyKcal: energyKcal,
        proteinGrams: proteinGrams,
        carbohydrateGrams: carbohydrateGrams,
        fatGrams: fatGrams,
      ),
      ingredients: List.unmodifiable([
        for (final ingredient in ingredients)
          RecipeIngredient(
            name: ingredient.name,
            amount: ingredient.amount,
            unit: ingredient.unit,
          ),
      ]),
      imageAssetPath: 'assets/images/placeholder.jpg',
      imageUrl: imageUrl,
    );
  }
}

/// An ingredient line of a [RecipeDto].
class RecipeIngredientDto {
  const RecipeIngredientDto({
    required this.name,
    required this.unit,
    this.amount,
  });

  factory RecipeIngredientDto.fromJson(Map<String, dynamic> json) {
    final amount = readNumber(json['amount']);
    return RecipeIngredientDto(
      name: readText(json['name']) ?? '',
      amount: amount != null && amount > 0 ? amount : null,
      unit: readText(json['unit']) ?? '',
    );
  }

  final String name;
  final double? amount;
  final String unit;

  Map<String, dynamic> toJson() {
    return {'name': name, 'amount': amount, 'unit': unit};
  }
}
