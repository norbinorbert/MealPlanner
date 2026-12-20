import '../../meal_plan/domain/meal_plan.dart';

/// The user's defaults for new meal plans.
class UserPreferences {
  const UserPreferences({
    this.diet = MealDiet.regular,
    this.numberOfDays = 3,
    this.mealsPerDay = 3,
    this.excludedIngredients = const [],
  });

  final MealDiet diet;
  final int numberOfDays;
  final int mealsPerDay;

  /// Ingredients, or food groups such as "dairy", that plans must not use.
  final List<String> excludedIngredients;

  UserPreferences copyWith({
    MealDiet? diet,
    int? numberOfDays,
    int? mealsPerDay,
    List<String>? excludedIngredients,
  }) {
    return UserPreferences(
      diet: diet ?? this.diet,
      numberOfDays: numberOfDays ?? this.numberOfDays,
      mealsPerDay: mealsPerDay ?? this.mealsPerDay,
      excludedIngredients: excludedIngredients ?? this.excludedIngredients,
    );
  }
}
