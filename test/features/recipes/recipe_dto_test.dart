import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/recipes/data/recipe_dto.dart';

void main() {
  final json = <String, dynamic>{
    'id': '52841',
    'name': 'Creamy Tomato Soup',
    'mealType': 'Lunch',
    'prepTimeMinutes': 45,
    'servings': 6,
    'imageUrl': 'https://example.com/soup.jpg',
    'nutrition': {
      'energyKcal': 294,
      'proteinGrams': 8,
      'carbohydrateGrams': 43,
      'fatGrams': 10,
    },
    'ingredients': [
      {'name': 'Olive Oil', 'amount': 3, 'unit': 'tbsp'},
      {'name': 'Bay Leaves', 'amount': 4, 'unit': ''},
      {'name': 'Salt', 'amount': null, 'unit': 'to taste'},
    ],
  };

  test('maps an API recipe to the domain model', () {
    final recipe = RecipeDto.fromJson(json).toDomain();

    expect(recipe.id, '52841');
    expect(recipe.name, 'Creamy Tomato Soup');
    expect(recipe.mealType, 'Lunch');
    expect(recipe.prepTimeMinutes, 45);
    expect(recipe.servings, 6);
    expect(recipe.imageUrl, 'https://example.com/soup.jpg');
    expect(recipe.nutrition.energyKcal, 294);
    expect(recipe.nutrition.fatGrams, 10);
    expect(recipe.ingredients.map((ingredient) => ingredient.amountLabel), [
      '3 tbsp',
      '4',
      'to taste',
    ]);
  });

  test('a recipe without an ID or a name is not valid', () {
    expect(RecipeDto.fromJson(json).isValid, isTrue);
    expect(RecipeDto.fromJson({...json, 'id': null}).isValid, isFalse);
    expect(RecipeDto.fromJson({...json, 'name': '   '}).isValid, isFalse);
    expect(RecipeDto.fromJson(const {}).isValid, isFalse);
  });

  test('numbers sent as strings are converted', () {
    final dto = RecipeDto.fromJson({
      ...json,
      'prepTimeMinutes': '45',
      'nutrition': {'energyKcal': '294.4'},
      'ingredients': [
        {'name': 'Milk', 'amount': '0.5', 'unit': 'l'},
      ],
    });

    expect(dto.prepTimeMinutes, 45);
    expect(dto.energyKcal, 294);
    expect(dto.ingredients.single.amount, 0.5);
  });

  test('unusable optional values become unknown instead of zero', () {
    final recipe = RecipeDto.fromJson({
      'id': 7,
      'name': 'Mystery Dish',
      'mealType': null,
      'prepTimeMinutes': 'quick',
      'servings': 0,
      'imageUrl': '',
      'nutrition': 'n/a',
      'ingredients': [
        {'name': 'Water', 'amount': 'some', 'unit': 5},
        {'name': '', 'amount': 1, 'unit': 'g'},
        'not an ingredient',
      ],
    }).toDomain();

    expect(recipe.id, '7');
    expect(recipe.mealType, 'Other');
    expect(recipe.prepTimeMinutes, isNull);
    expect(recipe.servings, isNull);
    expect(recipe.imageUrl, isNull);
    expect(recipe.nutrition.energyKcal, isNull);
    expect(recipe.ingredients, hasLength(1));
    expect(recipe.ingredients.single.name, 'Water');
    expect(recipe.ingredients.single.amount, isNull);
    expect(recipe.ingredients.single.unit, '5');
  });

  test('toJson produces what fromJson reads, as the cache relies on', () {
    final dto = RecipeDto.fromJson(json);

    expect(dto.toJson(), json);
    expect(RecipeDto.fromJson(dto.toJson()).toJson(), json);
  });
}
