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
}

class PlannedMeal {
  const PlannedMeal({required this.name, required this.mealType});

  final String name;
  final String mealType;
}
