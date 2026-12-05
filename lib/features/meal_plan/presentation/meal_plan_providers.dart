import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/meal_plan_repository.dart';
import '../data/mock_ai_meal_plan_service.dart';
import '../domain/meal_plan.dart';

final mockAiMealPlanServiceProvider = Provider<AiMealPlanService>(
  (ref) => MockAiMealPlanService(),
);

final mealPlanRepositoryProvider = Provider<MealPlanRepository>((ref) {
  return MealPlanRepository(ref.watch(mockAiMealPlanServiceProvider));
});

class MealPlanNotifier extends AsyncNotifier<MealPlan?> {
  @override
  MealPlan? build() => null;

  Future<void> generate({
    required MealDiet diet,
    required int numberOfDays,
    required int mealsPerDay,
    required List<String> excludedIngredients,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(mealPlanRepositoryProvider)
          .generate(
            diet: diet,
            numberOfDays: numberOfDays,
            mealsPerDay: mealsPerDay,
            excludedIngredients: excludedIngredients,
          ),
    );
  }
}

final mealPlanProvider = AsyncNotifierProvider<MealPlanNotifier, MealPlan?>(
  MealPlanNotifier.new,
);
