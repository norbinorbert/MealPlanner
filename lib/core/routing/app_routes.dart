/// Locations of the app's screens.
///
/// Widgets navigate with these instead of building path strings themselves;
/// the routes behind them are defined in `app_router.dart`.
abstract final class AppRoutes {
  static const String home = '/';
  static const String mealPlan = '/meal-plan';
  static const String savedMealPlans = '/meal-plan/saved';
  static const String shoppingList = '/shopping-list';
  static const String preferences = '/preferences';

  static String recipeDetails(String recipeId) => '/recipes/$recipeId';

  static String savedMealPlan(int planId) => '/meal-plan/saved/$planId';
}
