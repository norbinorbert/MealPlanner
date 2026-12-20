import '../domain/meal_plan.dart';
import '../domain/meal_plan_repository.dart';
import 'ai_meal_plan_service.dart';
import 'meal_plan_json.dart';
import 'meal_plan_local_data_source.dart';

/// [MealPlanRepository] that generates plans through the AI service and
/// keeps saved plans in the local database.
class MealPlanRepositoryImpl implements MealPlanRepository {
  const MealPlanRepositoryImpl({
    required this._service,
    required this._storage,
  });

  final AiMealPlanService _service;
  final MealPlanLocalDataSource _storage;

  @override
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
    final days = mealPlanDaysFromJson(json['days']);
    _checkCounts(days, numberOfDays: numberOfDays, mealsPerDay: mealsPerDay);
    return MealPlan(diet: diet, days: days);
  }

  @override
  Future<SavedMealPlan> save(MealPlan plan) {
    return _storage.insert(plan, DateTime.now());
  }

  @override
  Future<List<SavedMealPlan>> savedPlans() => _storage.readAll();

  @override
  Future<void> delete(int id) => _storage.delete(id);

  /// Checks that [days] is what was asked for: a well-formed answer can
  /// still contain too few days or meals.
  void _checkCounts(
    List<MealPlanDay> days, {
    required int numberOfDays,
    required int mealsPerDay,
  }) {
    if (days.length != numberOfDays) {
      throw const FormatException(
        'The generated meal plan has an invalid number of days.',
      );
    }
    for (final (index, day) in days.indexed) {
      if (day.dayNumber != index + 1) {
        throw const FormatException('A generated day number is invalid.');
      }
      if (day.meals.length != mealsPerDay) {
        throw const FormatException(
          'The generated meal plan has an invalid number of meals.',
        );
      }
    }
  }
}
