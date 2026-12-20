import '../../../core/network/api_exception.dart';
import '../domain/recipe_catalog.dart';
import '../domain/recipe_repository.dart';
import 'recipe_api_service.dart';
import 'recipe_dto.dart';
import 'recipe_local_data_source.dart';

/// [RecipeRepository] that combines the backend with a local cache.
///
/// The strategy is stale-while-revalidate with an offline fallback: show what
/// is stored, download again, then show and store the new list. If the
/// download fails the stored list stays on screen, marked as stale.
class RecipeRepositoryImpl implements RecipeRepository {
  RecipeRepositoryImpl({required this._api, required this._cache});

  final RecipeApiService _api;
  final RecipeLocalDataSource _cache;

  /// Number of the most recently started refresh.
  ///
  /// Refreshes can overlap, for example when the user pulls to refresh twice.
  /// Only the latest one may write the cache, so an older, slower response
  /// never replaces newer data.
  int _latestRefresh = 0;

  @override
  Stream<RecipeCatalog> watchRecipes() async* {
    final refresh = ++_latestRefresh;

    final cached = await _cache.read();
    if (cached != null) {
      yield _catalog(cached, RecipeFreshness.refreshing);
    }

    final List<RecipeDto> downloaded;
    try {
      downloaded = await _api.fetchRecipes();
    } on ApiException {
      if (cached == null) {
        rethrow;
      }
      yield _catalog(cached, RecipeFreshness.stale);
      return;
    }
    if (refresh != _latestRefresh) {
      return;
    }

    final fresh = CachedRecipes(recipes: downloaded, fetchedAt: DateTime.now());
    await _cache.replaceAll(fresh.recipes, fresh.fetchedAt);
    yield _catalog(fresh, RecipeFreshness.fresh);
  }

  RecipeCatalog _catalog(CachedRecipes source, RecipeFreshness freshness) {
    return RecipeCatalog(
      recipes: List.unmodifiable(
        source.recipes.map((recipe) => recipe.toDomain()),
      ),
      fetchedAt: source.fetchedAt,
      freshness: freshness,
    );
  }
}
