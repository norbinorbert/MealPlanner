import 'recipe_catalog.dart';

/// Source of truth for recipes.
///
/// Decides whether recipes come from the API or from the device, so that the
/// state management and UI layers only ask for "the recipes".
abstract interface class RecipeRepository {
  /// Emits the recipes to display; later events replace earlier ones.
  ///
  /// Recipes stored on the device are emitted first, marked
  /// [RecipeFreshness.refreshing], so they appear immediately and without a
  /// connection. The recipes are then downloaded again. On success the new
  /// list is stored and emitted as [RecipeFreshness.fresh]. On failure the
  /// stored list is emitted again as [RecipeFreshness.stale].
  ///
  /// The stream fails with an `ApiException` only when the download fails and
  /// nothing is stored on the device yet.
  Stream<RecipeCatalog> watchRecipes();
}
