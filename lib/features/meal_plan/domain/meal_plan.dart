enum MealDiet {
  regular,
  vegetarian,
  vegan;

  String get label {
    switch (this) {
      case MealDiet.regular:
        return 'Regular';
      case MealDiet.vegetarian:
        return 'Vegetarian';
      case MealDiet.vegan:
        return 'Vegan';
    }
  }
}

class MealPlan {
  const MealPlan({required this.diet, required this.days});

  final MealDiet diet;
  final List<MealPlanDay> days;
}

class MealPlanDay {
  const MealPlanDay({required this.dayNumber, required this.meals});

  final int dayNumber;
  final List<PlannedMeal> meals;

  /// Sum of the calories of this day's meals.
  int get totalCalories => meals.fold(0, (sum, meal) => sum + meal.calories);
}

class PlannedMeal {
  const PlannedMeal({
    required this.name,
    required this.mealType,
    required this.calories,
    required this.ingredients,
  });

  final String name;
  final String mealType;

  /// Estimated energy of one serving in kcal.
  final int calories;

  /// Ingredients of one serving; the shopping list is built from these.
  final List<PlannedIngredient> ingredients;
}

class PlannedIngredient {
  const PlannedIngredient({
    required this.name,
    required this.unit,
    this.amount,
  });

  final String name;

  /// Quantity in [unit], or `null` for quantities such as "to taste".
  final double? amount;
  final String unit;
}

/// A meal plan the user chose to keep, as stored on the device.
class SavedMealPlan {
  const SavedMealPlan({
    required this.id,
    required this.savedAt,
    required this.plan,
  });

  final int id;
  final DateTime savedAt;
  final MealPlan plan;
}

/// The numbers of days a meal plan can cover.
const mealPlanDayOptions = [1, 3, 7];

/// The numbers of meals a day of a meal plan can have.
const mealsPerDayOptions = [2, 3];

/// Splits comma-separated [text] into ingredient names, dropping blanks.
List<String> parseIngredientList(String text) {
  return text
      .split(',')
      .map((ingredient) => ingredient.trim())
      .where((ingredient) => ingredient.isNotEmpty)
      .toList();
}
