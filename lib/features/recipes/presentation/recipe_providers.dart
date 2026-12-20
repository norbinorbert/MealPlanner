import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/storage/shared_preferences_provider.dart';
import '../data/favorites_repository_impl.dart';
import '../data/recipe_api_service.dart';
import '../data/recipe_local_data_source.dart';
import '../data/recipe_repository_impl.dart';
import '../domain/favorites_repository.dart';
import '../domain/recipe.dart';
import '../domain/recipe_catalog.dart';
import '../domain/recipe_filter.dart';
import '../domain/recipe_repository.dart';

final recipeApiServiceProvider = Provider<RecipeApiService>((ref) {
  return RecipeApiService(ref.watch(dioClientProvider).dio);
});

final recipeLocalDataSourceProvider = Provider<RecipeLocalDataSource>((ref) {
  return RecipeLocalDataSource(ref.watch(appDatabaseProvider.future));
});

final recipeRepositoryProvider = Provider<RecipeRepository>((ref) {
  return RecipeRepositoryImpl(
    api: ref.watch(recipeApiServiceProvider),
    cache: ref.watch(recipeLocalDataSourceProvider),
  );
});

/// Exposes the recipes as loading, data or error state.
///
/// The data state carries a [RecipeCatalog], which also says whether the
/// recipes are fresh, still refreshing, or stale because the app is offline.
class RecipeCatalogNotifier extends StreamNotifier<RecipeCatalog> {
  @override
  Stream<RecipeCatalog> build() {
    return ref.watch(recipeRepositoryProvider).watchRecipes();
  }

  /// Loads the recipes again, for "Retry" and pull-to-refresh.
  ///
  /// Recipes that are already on screen stay visible meanwhile. Completes as
  /// soon as recipes are available or loading has failed; a download that is
  /// still running keeps updating the state afterwards.
  Future<void> refresh() async {
    if (!state.hasValue) {
      // Nothing to keep on screen, so show the loading state again.
      state = const AsyncLoading();
    }
    ref.invalidateSelf();
    try {
      await future;
    } on Exception {
      // The failure is already exposed through [state].
    }
  }
}

final recipeCatalogProvider =
    StreamNotifierProvider<RecipeCatalogNotifier, RecipeCatalog>(
      RecipeCatalogNotifier.new,
    );

/// The recipe with the given ID, or `null` data when no such recipe exists.
///
/// Derived from [recipeCatalogProvider], so the details screen can be opened
/// directly by ID and shares the list's loading and offline behavior.
final recipeByIdProvider = Provider.family<AsyncValue<Recipe?>, String>((
  ref,
  recipeId,
) {
  return ref.watch(recipeCatalogProvider).whenData((catalog) {
    return catalog.recipes.where((recipe) => recipe.id == recipeId).firstOrNull;
  });
});

/// Holds the search text and filters of the recipe list.
class RecipeFilterNotifier extends Notifier<RecipeFilter> {
  @override
  RecipeFilter build() => const RecipeFilter();

  void setQuery(String query) {
    state = state.copyWith(query: query);
  }

  /// Selects [mealType], or clears the meal type filter if it is selected.
  void toggleMealType(String mealType) {
    state = state.withMealType(state.mealType == mealType ? null : mealType);
  }

  /// Selects [minutes] as the longest preparation time, or clears that
  /// filter if it is selected.
  void toggleMaxPrepMinutes(int minutes) {
    state = state.withMaxPrepMinutes(
      state.maxPrepMinutes == minutes ? null : minutes,
    );
  }

  void toggleFavoritesOnly() {
    state = state.copyWith(favoritesOnly: !state.favoritesOnly);
  }
}

final recipeFilterProvider =
    NotifierProvider<RecipeFilterNotifier, RecipeFilter>(
      RecipeFilterNotifier.new,
    );

final _loadedRecipesProvider = Provider<List<Recipe>>((ref) {
  final recipes = ref.watch(
    recipeCatalogProvider.select((catalog) => catalog.value?.recipes),
  );
  return recipes ?? const [];
});

/// The loaded recipes that match the current search text and filters.
final filteredRecipesProvider = Provider<List<Recipe>>((ref) {
  final filter = ref.watch(recipeFilterProvider);
  // Favorites are watched only while their filter is on, so marking a
  // favorite does not recompute the list in the common case.
  final favoriteIds = filter.favoritesOnly
      ? ref.watch(favoriteProvider).value ?? const <String>{}
      : const <String>{};
  return filter.applyTo(
    ref.watch(_loadedRecipesProvider),
    favoriteIds: favoriteIds,
  );
});

/// The meal types of the loaded recipes, in the order they first appear.
///
/// The filter options come from the data, so a new meal type in the API
/// shows up without an app change.
final recipeMealTypesProvider = Provider<List<String>>((ref) {
  final recipes = ref.watch(_loadedRecipesProvider);
  return recipes.map((recipe) => recipe.mealType).toSet().toList();
});

final favoritesRepositoryProvider = Provider<FavoritesRepository>((ref) {
  return SharedPreferencesFavoritesRepository(
    ref.watch(sharedPreferencesProvider.future),
  );
});

/// The IDs of the user's favorite recipes, shared by every screen.
class FavoriteNotifier extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() {
    return ref.watch(favoritesRepositoryProvider).loadFavoriteIds();
  }

  /// Adds [recipeId] to the favorites, or removes it if it is one.
  ///
  /// The change is shown immediately (optimistic update) and then saved. If
  /// saving fails the change is undone, so the UI never claims a favorite
  /// that would be gone after a restart.
  Future<void> toggle(String recipeId) async {
    final previous = state;
    final next = {...?previous.value};
    if (!next.remove(recipeId)) {
      next.add(recipeId);
    }

    state = AsyncData(next);
    try {
      await ref.read(favoritesRepositoryProvider).saveFavoriteIds(next);
    } on Exception {
      if (identical(state.value, next)) {
        state = previous;
      }
    }
  }

  bool isFavorite(String recipeId) => state.value?.contains(recipeId) ?? false;
}

final favoriteProvider = AsyncNotifierProvider<FavoriteNotifier, Set<String>>(
  FavoriteNotifier.new,
);
