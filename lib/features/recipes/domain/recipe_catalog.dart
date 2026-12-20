import 'recipe.dart';

/// How current the recipes of a [RecipeCatalog] are.
enum RecipeFreshness {
  /// Just downloaded from the API.
  fresh,

  /// Read from the device while a download from the API is in progress.
  refreshing,

  /// Read from the device because the API could not be reached.
  stale,
}

/// The recipe list together with where it came from and how old it is.
class RecipeCatalog {
  const RecipeCatalog({
    required this.recipes,
    required this.fetchedAt,
    required this.freshness,
  });

  final List<Recipe> recipes;

  /// When [recipes] were downloaded from the API.
  final DateTime fetchedAt;

  final RecipeFreshness freshness;
}
