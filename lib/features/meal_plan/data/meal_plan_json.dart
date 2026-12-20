import '../../../core/network/json_values.dart';
import '../domain/meal_plan.dart';

// JSON format of the days of a meal plan.
//
// The backend answers in this format and saved plans are stored in it:
//
//     [
//       {
//         "day": 1,
//         "meals": [
//           {
//             "type": "breakfast",
//             "name": "Oatmeal with berries",
//             "calories": 350,
//             "ingredients": [{"name": "Oats", "amount": 60, "unit": "g"}]
//           }
//         ]
//       }
//     ]

/// Reads the days of a meal plan from decoded JSON.
///
/// This is the structural validation of the AI answer: every day needs a
/// number and a list of meals, and every meal a type, a name, a calorie
/// value and a list of ingredients. Values that are clearly convertible,
/// such as the calories `"400"`, are accepted. Throws a [FormatException]
/// for anything else.
List<MealPlanDay> mealPlanDaysFromJson(Object? json) {
  if (json is! List) {
    throw const FormatException('The generated meal plan has no days.');
  }
  return List.unmodifiable(json.map(_dayFromJson));
}

/// Converts [days] to the JSON format read by [mealPlanDaysFromJson].
List<Map<String, dynamic>> mealPlanDaysToJson(List<MealPlanDay> days) {
  return [
    for (final day in days)
      {
        'day': day.dayNumber,
        'meals': [
          for (final meal in day.meals)
            {
              'type': meal.mealType,
              'name': meal.name,
              'calories': meal.calories,
              'ingredients': [
                for (final ingredient in meal.ingredients)
                  {
                    'name': ingredient.name,
                    'amount': ingredient.amount,
                    'unit': ingredient.unit,
                  },
              ],
            },
        ],
      },
  ];
}

MealPlanDay _dayFromJson(Object? json) {
  if (json is! Map) {
    throw const FormatException('A generated day is invalid.');
  }
  final dayNumber = readWholeNumber(json['day'], min: 1);
  final meals = json['meals'];
  if (dayNumber == null) {
    throw const FormatException('A generated day number is invalid.');
  }
  if (meals is! List) {
    throw const FormatException('A generated day has no meals.');
  }
  return MealPlanDay(
    dayNumber: dayNumber,
    meals: List.unmodifiable(meals.map(_mealFromJson)),
  );
}

PlannedMeal _mealFromJson(Object? json) {
  if (json is! Map) {
    throw const FormatException('A generated meal is invalid.');
  }
  final name = readText(json['name']);
  final mealType = readText(json['type']);
  final calories = readWholeNumber(json['calories'], min: 1);
  final ingredients = json['ingredients'];
  if (name == null ||
      mealType == null ||
      calories == null ||
      ingredients is! List) {
    throw const FormatException('A generated meal is missing required fields.');
  }
  return PlannedMeal(
    name: name,
    mealType: mealType,
    calories: calories,
    ingredients: List.unmodifiable([
      for (final ingredient in ingredients)
        if (ingredient is Map && readText(ingredient['name']) != null)
          _ingredientFromJson(ingredient),
    ]),
  );
}

PlannedIngredient _ingredientFromJson(Map<dynamic, dynamic> json) {
  final amount = readNumber(json['amount']);
  return PlannedIngredient(
    name: readText(json['name'])!,
    amount: amount != null && amount > 0 ? amount : null,
    unit: readText(json['unit']) ?? '',
  );
}
