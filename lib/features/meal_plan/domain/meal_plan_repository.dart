import 'meal_plan.dart';

/// Source of truth for meal plans: generates new ones and keeps saved ones.
abstract interface class MealPlanRepository {
  /// Asks the AI backend for a meal plan and validates the answer.
  ///
  /// Throws an `ApiException` when the backend cannot be reached or rejects
  /// the request, and a [FormatException] when the answer does not have the
  /// requested structure, for example the wrong number of days or meals.
  Future<MealPlan> generate({
    required MealDiet diet,
    required int numberOfDays,
    required int mealsPerDay,
    required List<String> excludedIngredients,
  });

  /// Stores [plan] on the device and returns it with its ID and save date.
  Future<SavedMealPlan> save(MealPlan plan);

  /// The stored meal plans, newest first.
  Future<List<SavedMealPlan>> savedPlans();

  /// Removes the stored meal plan with the given [id].
  Future<void> delete(int id);
}
