import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/meal_plan/data/meal_plan_repository.dart';
import 'package:meal_planner/features/meal_plan/data/mock_ai_meal_plan_service.dart';
import 'package:meal_planner/features/meal_plan/domain/meal_plan.dart';

void main() {
  test('repository validates the generated meal plan structure', () async {
    final repository = MealPlanRepository(_ValidMealPlanService());

    final mealPlan = await repository.generate(
      diet: MealDiet.vegan,
      numberOfDays: 2,
      mealsPerDay: 3,
      excludedIngredients: const ['dairy'],
    );

    expect(mealPlan.days, hasLength(2));
    expect(mealPlan.days.first.meals, hasLength(3));
    expect(mealPlan.days.first.dayNumber, 1);
    expect(mealPlan.days.last.dayNumber, 2);
  });

  test('repository reports invalid meal counts', () async {
    final repository = MealPlanRepository(_InvalidMealPlanService());

    expect(
      () => repository.generate(
        diet: MealDiet.regular,
        numberOfDays: 3,
        mealsPerDay: 2,
        excludedIngredients: const [],
      ),
      throwsA(isA<FormatException>()),
    );
  });
}

class _ValidMealPlanService implements AiMealPlanService {
  @override
  Future<Map<String, dynamic>> generate({
    required MealDiet diet,
    required int numberOfDays,
    required int mealsPerDay,
    required List<String> excludedIngredients,
  }) async {
    return {
      'diet': diet.name,
      'days': List.generate(numberOfDays, (dayIndex) {
        return {
          'dayNumber': dayIndex + 1,
          'meals': List.generate(mealsPerDay, (mealIndex) {
            return {
              'name': 'Meal ${mealIndex + 1}',
              'mealType': ['Breakfast', 'Lunch', 'Dinner'][mealIndex],
            };
          }),
        };
      }),
    };
  }
}

class _InvalidMealPlanService implements AiMealPlanService {
  @override
  Future<Map<String, dynamic>> generate({
    required MealDiet diet,
    required int numberOfDays,
    required int mealsPerDay,
    required List<String> excludedIngredients,
  }) async {
    return {
      'days': [
        {'dayNumber': 1, 'meals': const []},
      ],
    };
  }
}
