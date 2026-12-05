import '../domain/meal_plan.dart';
import 'mock_ai_meal_plan_service.dart';

class MealPlanRepository {
  const MealPlanRepository(this._service);

  final AiMealPlanService _service;

  Future<MealPlan> generate({
    required MealDiet diet,
    required int numberOfDays,
    required int mealsPerDay,
    required List<String> excludedIngredients,
  }) async {
    final json = await _service.generate(
      diet: diet,
      numberOfDays: numberOfDays,
      mealsPerDay: mealsPerDay,
      excludedIngredients: excludedIngredients,
    );
    return _parseAndValidate(
      json,
      diet: diet,
      numberOfDays: numberOfDays,
      mealsPerDay: mealsPerDay,
    );
  }

  MealPlan _parseAndValidate(
    Map<String, dynamic> json, {
    required MealDiet diet,
    required int numberOfDays,
    required int mealsPerDay,
  }) {
    final rawDays = json['days'];
    if (rawDays is! List || rawDays.length != numberOfDays) {
      throw const FormatException(
        'The generated meal plan has an invalid number of days.',
      );
    }

    final days = <MealPlanDay>[];
    for (var dayIndex = 0; dayIndex < rawDays.length; dayIndex++) {
      final rawDay = rawDays[dayIndex];
      if (rawDay is! Map) {
        throw const FormatException('A generated day is invalid.');
      }
      final rawMeals = rawDay['meals'];
      if (rawMeals is! List || rawMeals.length != mealsPerDay) {
        throw const FormatException(
          'The generated meal plan has an invalid number of meals.',
        );
      }

      final meals = <PlannedMeal>[];
      for (final rawMeal in rawMeals) {
        if (rawMeal is! Map) {
          throw const FormatException('A generated meal is invalid.');
        }
        final name = (rawMeal['name'] as String?)?.trim() ?? '';
        final mealType = (rawMeal['mealType'] as String?)?.trim() ?? '';
        if (name.isEmpty || mealType.isEmpty) {
          throw const FormatException(
            'A generated meal is missing required fields.',
          );
        }
        meals.add(PlannedMeal(name: name, mealType: mealType));
      }
      final dayNumber = rawDay['dayNumber'];
      if (dayNumber is! int || dayNumber != dayIndex + 1) {
        throw const FormatException('A generated day number is invalid.');
      }
      days.add(MealPlanDay(dayNumber: dayNumber, meals: meals));
    }

    return MealPlan(diet: diet, days: days);
  }
}
