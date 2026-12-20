import 'recipe.dart';

/// The search text and filters applied to the recipe list.
///
/// Searching and filtering happen on the device, on the recipes that are
/// already loaded, so they also work offline.
class RecipeFilter {
  const RecipeFilter({
    this.query = '',
    this.mealType,
    this.maxPrepMinutes,
    this.favoritesOnly = false,
  });

  /// Text that the recipe name must contain, ignoring case.
  final String query;

  /// Meal type the recipe must have, or `null` for any.
  final String? mealType;

  /// Longest allowed preparation time, or `null` for any.
  final int? maxPrepMinutes;

  /// Whether only favorite recipes are shown.
  final bool favoritesOnly;

  /// Whether any search text or filter is set.
  bool get isActive =>
      query.trim().isNotEmpty ||
      mealType != null ||
      maxPrepMinutes != null ||
      favoritesOnly;

  /// A copy with another [query] or [favoritesOnly] value.
  RecipeFilter copyWith({String? query, bool? favoritesOnly}) {
    return RecipeFilter(
      query: query ?? this.query,
      mealType: mealType,
      maxPrepMinutes: maxPrepMinutes,
      favoritesOnly: favoritesOnly ?? this.favoritesOnly,
    );
  }

  /// A copy restricted to [mealType]; `null` removes the restriction.
  RecipeFilter withMealType(String? mealType) {
    return RecipeFilter(
      query: query,
      mealType: mealType,
      maxPrepMinutes: maxPrepMinutes,
      favoritesOnly: favoritesOnly,
    );
  }

  /// A copy restricted to recipes that take at most [maxPrepMinutes];
  /// `null` removes the restriction.
  RecipeFilter withMaxPrepMinutes(int? maxPrepMinutes) {
    return RecipeFilter(
      query: query,
      mealType: mealType,
      maxPrepMinutes: maxPrepMinutes,
      favoritesOnly: favoritesOnly,
    );
  }

  /// The [recipes] that match this filter, in their original order.
  ///
  /// [favoriteIds] is only consulted when [favoritesOnly] is set. A recipe
  /// with an unknown preparation time never matches [maxPrepMinutes].
  List<Recipe> applyTo(
    List<Recipe> recipes, {
    required Set<String> favoriteIds,
  }) {
    final text = query.trim().toLowerCase();
    return recipes.where((recipe) {
      if (text.isNotEmpty && !recipe.name.toLowerCase().contains(text)) {
        return false;
      }
      if (mealType != null && recipe.mealType != mealType) {
        return false;
      }
      final prepTime = recipe.prepTimeMinutes;
      if (maxPrepMinutes != null &&
          (prepTime == null || prepTime > maxPrepMinutes!)) {
        return false;
      }
      return !favoritesOnly || favoriteIds.contains(recipe.id);
    }).toList();
  }
}
