import 'package:shared_preferences/shared_preferences.dart';

import '../../meal_plan/domain/meal_plan.dart';
import '../domain/preferences_repository.dart';
import '../domain/user_preferences.dart';

/// [PreferencesRepository] backed by `SharedPreferences`.
///
/// Preferences are a handful of simple values, which is what a key-value
/// store is meant for.
class SharedPreferencesPreferencesRepository implements PreferencesRepository {
  const SharedPreferencesPreferencesRepository(this._preferences);

  static const _dietKey = 'preferences.diet';
  static const _numberOfDaysKey = 'preferences.number_of_days';
  static const _mealsPerDayKey = 'preferences.meals_per_day';
  static const _excludedIngredientsKey = 'preferences.excluded_ingredients';

  final Future<SharedPreferences> _preferences;

  /// Reads the stored preferences.
  ///
  /// A value that is missing, or that the app no longer offers (an unknown
  /// diet, for example), falls back to its default.
  @override
  Future<UserPreferences> load() async {
    final preferences = await _preferences;
    const defaults = UserPreferences();

    final dietName = preferences.getString(_dietKey);
    final numberOfDays = preferences.getInt(_numberOfDaysKey);
    final mealsPerDay = preferences.getInt(_mealsPerDayKey);

    return UserPreferences(
      diet:
          MealDiet.values.where((diet) => diet.name == dietName).firstOrNull ??
          defaults.diet,
      numberOfDays:
          numberOfDays != null && mealPlanDayOptions.contains(numberOfDays)
          ? numberOfDays
          : defaults.numberOfDays,
      mealsPerDay:
          mealsPerDay != null && mealsPerDayOptions.contains(mealsPerDay)
          ? mealsPerDay
          : defaults.mealsPerDay,
      excludedIngredients: List.unmodifiable(
        preferences.getStringList(_excludedIngredientsKey) ?? const <String>[],
      ),
    );
  }

  @override
  Future<void> save(UserPreferences preferences) async {
    final store = await _preferences;
    await store.setString(_dietKey, preferences.diet.name);
    await store.setInt(_numberOfDaysKey, preferences.numberOfDays);
    await store.setInt(_mealsPerDayKey, preferences.mealsPerDay);
    await store.setStringList(
      _excludedIngredientsKey,
      preferences.excludedIngredients,
    );
  }
}
