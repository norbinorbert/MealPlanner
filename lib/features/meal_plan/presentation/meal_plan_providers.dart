import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/storage/app_database.dart';
import '../data/ai_meal_plan_service.dart';
import '../data/meal_plan_local_data_source.dart';
import '../data/meal_plan_repository_impl.dart';
import '../domain/meal_plan.dart';
import '../domain/meal_plan_repository.dart';

final aiMealPlanServiceProvider = Provider<AiMealPlanService>((ref) {
  return RemoteAiMealPlanService(ref.watch(dioClientProvider).dio);
});

final mealPlanLocalDataSourceProvider = Provider<MealPlanLocalDataSource>((
  ref,
) {
  return MealPlanLocalDataSource(ref.watch(appDatabaseProvider.future));
});

final mealPlanRepositoryProvider = Provider<MealPlanRepository>((ref) {
  return MealPlanRepositoryImpl(
    service: ref.watch(aiMealPlanServiceProvider),
    storage: ref.watch(mealPlanLocalDataSourceProvider),
  );
});

/// The most recently generated meal plan; `null` data before the first one.
class MealPlanNotifier extends AsyncNotifier<MealPlan?> {
  @override
  MealPlan? build() => null;

  /// Generates a meal plan for the given preferences.
  ///
  /// Ignored while a generation is running, so a double tap never sends a
  /// second, possibly costly, AI request.
  Future<void> generate({
    required MealDiet diet,
    required int numberOfDays,
    required int mealsPerDay,
    required List<String> excludedIngredients,
  }) async {
    if (state.isLoading) {
      return;
    }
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

/// The meal plans stored on the device, newest first.
class SavedMealPlansNotifier extends AsyncNotifier<List<SavedMealPlan>> {
  @override
  Future<List<SavedMealPlan>> build() {
    return ref.watch(mealPlanRepositoryProvider).savedPlans();
  }

  /// The plan whose save is in progress, if any.
  MealPlan? _saving;

  /// Stores [plan] on the device and adds it to the list.
  ///
  /// Does nothing when this plan is already saved or being saved, so a
  /// double tap cannot store it twice.
  Future<void> save(MealPlan plan) async {
    final current = await future;
    final isKnown =
        identical(_saving, plan) ||
        current.any((saved) => identical(saved.plan, plan));
    if (isKnown) {
      return;
    }
    _saving = plan;
    try {
      final saved = await ref.read(mealPlanRepositoryProvider).save(plan);
      state = AsyncData([saved, ...current]);
    } finally {
      _saving = null;
    }
  }

  /// Removes the stored plan with the given [id].
  Future<void> delete(int id) async {
    final current = await future;
    await ref.read(mealPlanRepositoryProvider).delete(id);
    state = AsyncData([
      for (final saved in current)
        if (saved.id != id) saved,
    ]);
  }
}

final savedMealPlansProvider =
    AsyncNotifierProvider<SavedMealPlansNotifier, List<SavedMealPlan>>(
      SavedMealPlansNotifier.new,
    );

/// The saved meal plan with the given ID, or `null` data when there is none.
final savedMealPlanByIdProvider =
    Provider.family<AsyncValue<SavedMealPlan?>, int>((ref, planId) {
      return ref.watch(savedMealPlansProvider).whenData((plans) {
        return plans.where((saved) => saved.id == planId).firstOrNull;
      });
    });
