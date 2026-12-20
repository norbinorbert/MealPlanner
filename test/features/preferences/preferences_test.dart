import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/meal_plan/domain/meal_plan.dart';
import 'package:meal_planner/features/preferences/data/preferences_repository_impl.dart';
import 'package:meal_planner/features/preferences/domain/user_preferences.dart';
import 'package:meal_planner/features/preferences/presentation/preferences_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  SharedPreferencesPreferencesRepository repository() {
    return SharedPreferencesPreferencesRepository(
      SharedPreferences.getInstance(),
    );
  }

  test('defaults apply when nothing has been stored yet', () async {
    SharedPreferences.setMockInitialValues({});

    final preferences = await repository().load();

    expect(preferences.diet, MealDiet.regular);
    expect(preferences.numberOfDays, 3);
    expect(preferences.mealsPerDay, 3);
    expect(preferences.excludedIngredients, isEmpty);
  });

  test('stored preferences are loaded again after a restart', () async {
    SharedPreferences.setMockInitialValues({});
    await repository().save(
      const UserPreferences(
        diet: MealDiet.vegan,
        numberOfDays: 7,
        mealsPerDay: 2,
        excludedIngredients: ['nuts', 'mushrooms'],
      ),
    );

    // Restart: the cached instance is gone, only the stored values remain.
    SharedPreferences.resetStatic();
    final preferences = await repository().load();

    expect(preferences.diet, MealDiet.vegan);
    expect(preferences.numberOfDays, 7);
    expect(preferences.mealsPerDay, 2);
    expect(preferences.excludedIngredients, ['nuts', 'mushrooms']);
  });

  test('stored values the app does not offer fall back to defaults', () async {
    SharedPreferences.setMockInitialValues({
      'preferences.diet': 'keto',
      'preferences.number_of_days': 5,
      'preferences.meals_per_day': 6,
      'preferences.excluded_ingredients': <String>['dairy'],
    });

    final preferences = await repository().load();

    expect(preferences.diet, MealDiet.regular);
    expect(preferences.numberOfDays, 3);
    expect(preferences.mealsPerDay, 3);
    expect(preferences.excludedIngredients, ['dairy']);
  });

  test('the provider loads stored preferences and stores changes', () async {
    SharedPreferences.setMockInitialValues({'preferences.diet': 'vegetarian'});
    final container = ProviderContainer.test();

    final loaded = await container.read(userPreferencesProvider.future);
    expect(loaded.diet, MealDiet.vegetarian);

    await container
        .read(userPreferencesProvider.notifier)
        .save(loaded.copyWith(numberOfDays: 7));

    expect(container.read(userPreferencesProvider).value!.numberOfDays, 7);
    final stored = await repository().load();
    expect(stored.diet, MealDiet.vegetarian);
    expect(stored.numberOfDays, 7);
  });
}
