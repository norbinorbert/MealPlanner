import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:meal_planner/features/meal_plan/data/ai_meal_plan_service.dart';
import 'package:meal_planner/features/meal_plan/domain/meal_plan.dart';
import 'package:meal_planner/features/meal_plan/domain/meal_plan_repository.dart';
import 'package:meal_planner/features/preferences/domain/preferences_repository.dart';
import 'package:meal_planner/features/preferences/domain/user_preferences.dart';
import 'package:meal_planner/features/recipes/data/recipe_api_service.dart';
import 'package:meal_planner/features/recipes/data/recipe_dto.dart';
import 'package:meal_planner/features/recipes/data/recipe_local_data_source.dart';
import 'package:meal_planner/features/recipes/domain/favorites_repository.dart';
import 'package:meal_planner/features/recipes/domain/recipe_catalog.dart';
import 'package:meal_planner/features/recipes/domain/recipe_repository.dart';
import 'package:meal_planner/features/shopping_list/domain/shopping_item.dart';
import 'package:meal_planner/features/shopping_list/domain/shopping_list_repository.dart';

/// A Dio transport that answers from [respond] instead of the network.
class FakeHttpClientAdapter implements HttpClientAdapter {
  FakeHttpClientAdapter(this.respond);

  final FutureOr<ResponseBody> Function(RequestOptions options) respond;

  /// The requests received so far.
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

/// A JSON HTTP response for [FakeHttpClientAdapter].
ResponseBody jsonResponse(Object? body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

/// A Dio client for `http://api.test` that answers from [respond].
(Dio, FakeHttpClientAdapter) fakeDio(
  FutureOr<ResponseBody> Function(RequestOptions options) respond,
) {
  final adapter = FakeHttpClientAdapter(respond);
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
    ..httpClientAdapter = adapter;
  return (dio, adapter);
}

/// A recipe API whose answers are decided by the test.
class FakeRecipeApiService implements RecipeApiService {
  /// Answers to hand out, one per call; the last one repeats.
  ///
  /// An entry is either a list of recipes, an exception to throw, or a
  /// [Completer] that the test completes later.
  List<Object> answers = [const <RecipeDto>[]];

  int callCount = 0;

  @override
  Future<List<RecipeDto>> fetchRecipes() async {
    final answer =
        answers[callCount < answers.length ? callCount : answers.length - 1];
    callCount++;
    return switch (answer) {
      final List<RecipeDto> recipes => recipes,
      final Completer<List<RecipeDto>> completer => completer.future,
      final Exception exception => throw exception,
      _ => throw StateError('Unsupported answer: $answer'),
    };
  }
}

/// A recipe cache that lives in memory.
class FakeRecipeLocalDataSource implements RecipeLocalDataSource {
  FakeRecipeLocalDataSource([this.stored]);

  CachedRecipes? stored;

  @override
  Future<CachedRecipes?> read() async => stored;

  @override
  Future<void> replaceAll(List<RecipeDto> recipes, DateTime fetchedAt) async {
    stored = CachedRecipes(recipes: recipes, fetchedAt: fetchedAt);
  }
}

/// A recipe repository whose stream is decided by the test.
class FakeRecipeRepository implements RecipeRepository {
  FakeRecipeRepository(this.onWatch);

  /// Creates the stream for each [watchRecipes] call.
  Stream<RecipeCatalog> Function() onWatch;

  int watchCount = 0;

  @override
  Stream<RecipeCatalog> watchRecipes() {
    watchCount++;
    return onWatch();
  }
}

/// Favorites that live in memory; set [failOnSave] to simulate a failure.
class InMemoryFavoritesRepository implements FavoritesRepository {
  InMemoryFavoritesRepository([Set<String> ids = const {}]) : stored = {...ids};

  Set<String> stored;
  bool failOnSave = false;

  @override
  Future<Set<String>> loadFavoriteIds() async => {...stored};

  @override
  Future<void> saveFavoriteIds(Set<String> ids) async {
    if (failOnSave) {
      throw Exception('Storage is full');
    }
    stored = {...ids};
  }
}

/// An AI service whose answer is decided by the test.
class FakeAiMealPlanService implements AiMealPlanService {
  FakeAiMealPlanService(this.onGenerate);

  /// Produces the answer for the request: the decoded JSON, or a thrown
  /// exception.
  FutureOr<Map<String, dynamic>> Function({
    required MealDiet diet,
    required int numberOfDays,
    required int mealsPerDay,
    required List<String> excludedIngredients,
  })
  onGenerate;

  @override
  Future<Map<String, dynamic>> generate({
    required MealDiet diet,
    required int numberOfDays,
    required int mealsPerDay,
    required List<String> excludedIngredients,
  }) async {
    return onGenerate(
      diet: diet,
      numberOfDays: numberOfDays,
      mealsPerDay: mealsPerDay,
      excludedIngredients: excludedIngredients,
    );
  }
}

/// The preferences passed to [FakeMealPlanRepository.generate].
typedef GenerationRequest = ({
  MealDiet diet,
  int numberOfDays,
  int mealsPerDay,
  List<String> excludedIngredients,
});

/// A meal plan repository that keeps saved plans in memory and whose
/// generation result is decided by the test.
class FakeMealPlanRepository implements MealPlanRepository {
  FakeMealPlanRepository({this.onGenerate});

  /// Produces the generated plan, or throws; `null` means a one-day plan.
  FutureOr<MealPlan> Function(GenerationRequest request)? onGenerate;

  final List<GenerationRequest> requests = [];
  final List<SavedMealPlan> saved = [];
  int _nextId = 1;

  @override
  Future<MealPlan> generate({
    required MealDiet diet,
    required int numberOfDays,
    required int mealsPerDay,
    required List<String> excludedIngredients,
  }) async {
    final request = (
      diet: diet,
      numberOfDays: numberOfDays,
      mealsPerDay: mealsPerDay,
      excludedIngredients: excludedIngredients,
    );
    requests.add(request);
    final generate = onGenerate;
    if (generate != null) {
      return generate(request);
    }
    return MealPlan(
      diet: diet,
      days: [
        MealPlanDay(
          dayNumber: 1,
          meals: [
            for (final type in ['lunch', 'dinner'])
              PlannedMeal(
                name: 'Generated $type',
                mealType: type,
                calories: 600,
                ingredients: const [
                  PlannedIngredient(name: 'Rice', amount: 80, unit: 'g'),
                ],
              ),
          ],
        ),
      ],
    );
  }

  @override
  Future<SavedMealPlan> save(MealPlan plan) async {
    final entry = SavedMealPlan(
      id: _nextId++,
      savedAt: DateTime(2026, 12, 20, 18),
      plan: plan,
    );
    saved.insert(0, entry);
    return entry;
  }

  @override
  Future<List<SavedMealPlan>> savedPlans() async => [...saved];

  @override
  Future<void> delete(int id) async {
    saved.removeWhere((entry) => entry.id == id);
  }
}

/// A shopping list that lives in memory.
class InMemoryShoppingListRepository implements ShoppingListRepository {
  final List<ShoppingItem> items = [];
  int _nextId = 1;

  @override
  Future<List<ShoppingItem>> loadItems() async => [...items];

  @override
  Future<void> addItems(List<ShoppingItemDraft> drafts) async {
    for (final draft in drafts) {
      items.add(
        ShoppingItem(
          id: _nextId++,
          name: draft.name,
          amount: draft.amount,
          unit: draft.unit,
          isPurchased: false,
        ),
      );
    }
  }

  @override
  Future<void> setPurchased(int id, {required bool isPurchased}) async {
    final index = items.indexWhere((item) => item.id == id);
    final item = items[index];
    items[index] = ShoppingItem(
      id: item.id,
      name: item.name,
      amount: item.amount,
      unit: item.unit,
      isPurchased: isPurchased,
    );
  }

  @override
  Future<void> removeItem(int id) async {
    items.removeWhere((item) => item.id == id);
  }
}

/// Preferences that live in memory.
class InMemoryPreferencesRepository implements PreferencesRepository {
  InMemoryPreferencesRepository([this.stored = const UserPreferences()]);

  UserPreferences stored;

  @override
  Future<UserPreferences> load() async => stored;

  @override
  Future<void> save(UserPreferences preferences) async {
    stored = preferences;
  }
}
