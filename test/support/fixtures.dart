import 'package:meal_planner/features/meal_plan/domain/meal_plan.dart';
import 'package:meal_planner/features/recipes/data/recipe_dto.dart';
import 'package:meal_planner/features/recipes/domain/recipe.dart';
import 'package:meal_planner/features/recipes/domain/recipe_catalog.dart';

/// A recipe as the API would send it.
RecipeDto recipeDto({
  String id = '1',
  String name = 'Tomato Soup',
  String? mealType = 'Lunch',
  int? prepTimeMinutes = 30,
}) {
  return RecipeDto(
    id: id,
    name: name,
    mealType: mealType,
    prepTimeMinutes: prepTimeMinutes,
    servings: 2,
    energyKcal: 300,
    proteinGrams: 10,
    carbohydrateGrams: 40,
    fatGrams: 11,
    ingredients: const [
      RecipeIngredientDto(name: 'Tomatoes', amount: 400, unit: 'g'),
    ],
  );
}

/// A recipe as the app uses it. It has no image URL, so widgets show the
/// bundled placeholder instead of loading from the network.
Recipe recipe({
  String id = '1',
  String name = 'Tomato Soup',
  String mealType = 'Lunch',
  int? prepTimeMinutes = 30,
  int? energyKcal = 300,
}) {
  return Recipe(
    id: id,
    name: name,
    mealType: mealType,
    prepTimeMinutes: prepTimeMinutes,
    servings: 2,
    nutrition: RecipeNutrition(
      energyKcal: energyKcal,
      proteinGrams: 10,
      carbohydrateGrams: 40,
      fatGrams: 11,
    ),
    ingredients: const [
      RecipeIngredient(name: 'Tomatoes', amount: 400, unit: 'g'),
    ],
    imageAssetPath: 'assets/images/placeholder.jpg',
  );
}

/// Three recipes that differ in meal type and preparation time.
final sampleRecipes = [
  recipe(
    id: '1',
    name: 'Banana Pancakes',
    mealType: 'Breakfast',
    prepTimeMinutes: 15,
  ),
  recipe(id: '2', name: 'Tomato Soup', mealType: 'Lunch', prepTimeMinutes: 45),
  recipe(
    id: '3',
    name: 'Beef Stroganoff',
    mealType: 'Dinner',
    prepTimeMinutes: 30,
  ),
];

RecipeCatalog catalog({
  List<Recipe>? recipes,
  RecipeFreshness freshness = RecipeFreshness.fresh,
  DateTime? fetchedAt,
}) {
  return RecipeCatalog(
    recipes: recipes ?? sampleRecipes,
    fetchedAt: fetchedAt ?? DateTime(2026, 12, 20, 9, 30),
    freshness: freshness,
  );
}

/// The backend's answer for a generated meal plan.
///
/// Every meal has 500 kcal and uses 80 g of rice.
Map<String, dynamic> mealPlanJson({
  int days = 1,
  List<String> mealTypes = const ['breakfast', 'lunch', 'dinner'],
}) {
  return {
    'diet': 'regular',
    'days': [
      for (var day = 1; day <= days; day++)
        {
          'day': day,
          'meals': [
            for (final type in mealTypes)
              {
                'type': type,
                'name': 'Rice bowl $day $type',
                'calories': 500,
                'ingredients': [
                  {'name': 'Rice', 'amount': 80, 'unit': 'g'},
                ],
              },
          ],
        },
    ],
  };
}

PlannedMeal plannedMeal({
  String name = 'Rice bowl',
  String mealType = 'lunch',
  int calories = 500,
  List<PlannedIngredient> ingredients = const [
    PlannedIngredient(name: 'Rice', amount: 80, unit: 'g'),
  ],
}) {
  return PlannedMeal(
    name: name,
    mealType: mealType,
    calories: calories,
    ingredients: ingredients,
  );
}

/// A plan with [days] days of lunch and dinner.
MealPlan mealPlan({int days = 1, MealDiet diet = MealDiet.regular}) {
  return MealPlan(
    diet: diet,
    days: [
      for (var day = 1; day <= days; day++)
        MealPlanDay(
          dayNumber: day,
          meals: [
            plannedMeal(name: 'Lentil soup $day', mealType: 'lunch'),
            plannedMeal(name: 'Vegetable curry $day', mealType: 'dinner'),
          ],
        ),
    ],
  );
}
