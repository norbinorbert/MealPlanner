import 'dart:async';

import '../domain/meal_plan.dart';

abstract interface class AiMealPlanService {
  Future<Map<String, dynamic>> generate({
    required MealDiet diet,
    required int numberOfDays,
    required int mealsPerDay,
    required List<String> excludedIngredients,
  });
}

class MockAiMealPlanService implements AiMealPlanService {
  @override
  Future<Map<String, dynamic>> generate({
    required MealDiet diet,
    required int numberOfDays,
    required int mealsPerDay,
    required List<String> excludedIngredients,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));

    final mealNames = _mealNames(diet);
    final allowedNames = mealNames.where((name) {
      final lowerName = name.toLowerCase();
      return !excludedIngredients.any(
        (ingredient) =>
            ingredient.isNotEmpty &&
            lowerName.contains(ingredient.toLowerCase()),
      );
    }).toList();

    final names = allowedNames.isEmpty
        ? const ['Garden Plate', 'Rice Bowl', 'Roasted Vegetables']
        : allowedNames;

    final days = List<Map<String, dynamic>>.generate(numberOfDays, (dayIndex) {
      final meals = List<Map<String, dynamic>>.generate(mealsPerDay, (
        mealIndex,
      ) {
        final nameIndex = (dayIndex * mealsPerDay + mealIndex) % names.length;
        return {
          'name': names[nameIndex],
          'mealType': mealIndex == 0
              ? 'Breakfast'
              : mealIndex == 1
              ? 'Lunch'
              : 'Dinner',
        };
      });
      return {'dayNumber': dayIndex + 1, 'meals': meals};
    });

    return {'diet': diet.name, 'days': days};
  }

  List<String> _mealNames(MealDiet diet) {
    switch (diet) {
      case MealDiet.regular:
        return const [
          'Egg Breakfast',
          'Chicken Rice Bowl',
          'Pasta Primavera',
          'Grilled Salmon',
          'Turkey Sandwich',
          'Beef Stir Fry',
        ];
      case MealDiet.vegetarian:
        return const [
          'Vegetarian Omelette',
          'Vegetable Rice Bowl',
          'Pasta Primavera',
          'Bean Chili',
          'Caprese Sandwich',
          'Cheese Quesadilla',
        ];
      case MealDiet.vegan:
        return const [
          'Avocado Oat Bowl',
          'Tofu Rice Bowl',
          'Lentil Pasta',
          'Bean Chili',
          'Hummus Sandwich',
          'Vegetable Stir Fry',
        ];
    }
  }
}
