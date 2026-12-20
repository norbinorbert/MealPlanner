/// Durable storage for the IDs of the user's favorite recipes.
///
/// Favorites are kept apart from the recipe data: they describe the user's
/// relationship to a recipe, not the recipe itself.
abstract interface class FavoritesRepository {
  /// The stored favorite recipe IDs; empty when none were saved yet.
  Future<Set<String>> loadFavoriteIds();

  /// Replaces the stored favorite recipe IDs with [ids].
  Future<void> saveFavoriteIds(Set<String> ids);
}
