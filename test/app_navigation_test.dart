import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meal_planner/core/components/bottom_navigation.dart';
import 'package:meal_planner/core/routing/app_router.dart';
import 'package:meal_planner/features/home/recipe_card.dart';
import 'package:meal_planner/features/meal_plan/domain/meal_plan.dart';
import 'package:meal_planner/features/meal_plan/presentation/meal_plan_providers.dart';
import 'package:meal_planner/features/preferences/presentation/preferences_providers.dart';
import 'package:meal_planner/features/recipes/presentation/recipe_providers.dart';
import 'package:meal_planner/features/shopping_list/presentation/shopping_list_providers.dart';
import 'package:meal_planner/main.dart';

import 'support/fakes.dart';
import 'support/fixtures.dart';
import 'support/pump.dart';

/// Tests of the whole app with its real router, screens and providers; only
/// the repositories are replaced with in-memory fakes.
void main() {
  late FakeRecipeRepository recipes;
  late InMemoryFavoritesRepository favorites;
  late FakeMealPlanRepository mealPlans;
  late InMemoryShoppingListRepository shoppingList;
  late InMemoryPreferencesRepository preferences;

  setUp(() {
    recipes = FakeRecipeRepository(() => Stream.value(catalog()));
    favorites = InMemoryFavoritesRepository();
    mealPlans = FakeMealPlanRepository();
    shoppingList = InMemoryShoppingListRepository();
    preferences = InMemoryPreferencesRepository();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    setScreenSize(tester, const Size(390, 1600));
    await tester.pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          recipeRepositoryProvider.overrideWithValue(recipes),
          favoritesRepositoryProvider.overrideWithValue(favorites),
          mealPlanRepositoryProvider.overrideWithValue(mealPlans),
          shoppingListRepositoryProvider.overrideWithValue(shoppingList),
          preferencesRepositoryProvider.overrideWithValue(preferences),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavigation),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  int selectedTab(WidgetTester tester) {
    return tester
        .widget<BottomNavigation>(find.byType(BottomNavigation))
        .selectedIndex;
  }

  /// Moves the app to [location], as a link or a notification would.
  void go(WidgetTester tester, String location) {
    final context = tester.element(find.byType(MyApp));
    ProviderScope.containerOf(context).read(appRouterProvider).go(location);
  }

  testWidgets('the four tabs show their screens', (tester) async {
    await pumpApp(tester);

    expect(selectedTab(tester), 0);
    expect(find.byType(RecipeCard), findsNWidgets(3));

    await openTab(tester, 'Meal Plan');
    expect(selectedTab(tester), 1);
    expect(find.text('Meal Plan Generator'), findsOneWidget);

    await openTab(tester, 'Shopping List');
    expect(selectedTab(tester), 2);
    expect(find.textContaining('Your shopping list is empty'), findsOneWidget);

    await openTab(tester, 'Preferences');
    expect(selectedTab(tester), 3);
    expect(find.textContaining('New meal plans start from'), findsOneWidget);

    await openTab(tester, 'Today');
    expect(selectedTab(tester), 0);
    expect(find.byType(RecipeCard), findsNWidgets(3));
  });

  testWidgets('a tab keeps its state while another tab is shown', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.enterText(find.byType(TextField), 'soup');
    await tester.pump();
    expect(find.byType(RecipeCard), findsOneWidget);

    await openTab(tester, 'Preferences');
    await openTab(tester, 'Today');

    expect(find.widgetWithText(TextField, 'soup'), findsOneWidget);
    expect(find.byType(RecipeCard), findsOneWidget);
  });

  testWidgets('system back returns to Today before leaving the app', (
    tester,
  ) async {
    await pumpApp(tester);
    await openTab(tester, 'Shopping List');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(selectedTab(tester), 0);
    expect(find.byType(RecipeCard), findsNWidgets(3));
  });

  testWidgets('a recipe card opens that recipe, and Back returns to the list', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Beef Stroganoff'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomNavigation), findsNothing);
    expect(find.text('Beef Stroganoff'), findsOneWidget);
    expect(find.text('Dinner / 30 mins'), findsOneWidget);
    expect(find.text('300 kcal'), findsOneWidget);
    expect(find.text('Tomatoes'), findsOneWidget);
    expect(find.text('400 g'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomNavigation), findsOneWidget);
    expect(find.byType(RecipeCard), findsNWidgets(3));
  });

  testWidgets('a favorite set on the details screen shows on the list', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Tomato Soup'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add to favorites'));
    await tester.pump();
    expect(find.byTooltip('Remove from favorites'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(favorites.stored, {'2'});
    expect(
      find.descendant(
        of: find.widgetWithText(RecipeCard, 'Tomato Soup'),
        matching: find.byIcon(Icons.favorite),
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.favorite_border), findsNWidgets(2));
  });

  testWidgets('a recipe can be opened directly by its ID', (tester) async {
    await pumpApp(tester);

    go(tester, '/recipes/1');
    await tester.pumpAndSettle();

    expect(find.text('Banana Pancakes'), findsOneWidget);
    expect(find.text('Breakfast / 15 mins'), findsOneWidget);
  });

  testWidgets('an unknown recipe ID is explained, with a way back', (
    tester,
  ) async {
    await pumpApp(tester);

    go(tester, '/recipes/does-not-exist');
    await tester.pumpAndSettle();

    expect(find.text('This recipe is not available.'), findsOneWidget);

    await tester.tap(find.text('Go to Today'));
    await tester.pumpAndSettle();

    expect(find.byType(RecipeCard), findsNWidgets(3));
  });

  testWidgets('an unknown location shows the not-found screen', (tester) async {
    await pumpApp(tester);

    go(tester, '/no/such/page');
    await tester.pumpAndSettle();

    expect(find.text('This page does not exist.'), findsOneWidget);

    await tester.tap(find.text('Go to Today'));
    await tester.pumpAndSettle();

    expect(selectedTab(tester), 0);
  });

  testWidgets('a generated plan can be saved, reopened and deleted', (
    tester,
  ) async {
    mealPlans.onGenerate = (request) => mealPlan(days: 2, diet: MealDiet.vegan);
    await pumpApp(tester);
    await openTab(tester, 'Meal Plan');

    await tester.tap(find.text('Generate Meal Plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save plan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Saved plans'));
    await tester.pumpAndSettle();

    expect(find.text('Saved meal plans'), findsOneWidget);
    expect(find.text('Vegan · 2 days'), findsOneWidget);
    // The saved plans are part of the Meal Plan tab.
    expect(selectedTab(tester), 1);

    await tester.tap(find.text('Vegan · 2 days'));
    await tester.pumpAndSettle();

    expect(find.text('Vegan meal plan'), findsOneWidget);
    expect(find.text('Day 2'), findsOneWidget);
    expect(find.text('Vegetable curry 2'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete meal plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(mealPlans.saved, isEmpty);
    expect(find.text('Saved meal plans'), findsOneWidget);
    expect(find.textContaining('No saved meal plans yet'), findsOneWidget);
  });

  testWidgets('a meal plan fills the shopping list tab', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Meal Plan');
    await tester.tap(find.text('Generate Meal Plan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add to shopping list'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View'));
    await tester.pumpAndSettle();

    expect(selectedTab(tester), 2);
    expect(find.text('Rice'), findsOneWidget);
    expect(find.text('160 g'), findsOneWidget);
  });

  testWidgets('changed preferences become the defaults of the generator', (
    tester,
  ) async {
    await pumpApp(tester);
    await openTab(tester, 'Preferences');
    await tester.tap(find.text('Vegan'));
    await tester.pump();
    await tester.tap(find.text('7'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'nuts');
    await tester.pump();

    await openTab(tester, 'Meal Plan');
    await tester.tap(find.text('Generate Meal Plan'));
    await tester.pumpAndSettle();

    final request = mealPlans.requests.single;
    expect(request.diet, MealDiet.vegan);
    expect(request.numberOfDays, 7);
    expect(request.mealsPerDay, 3);
    expect(request.excludedIngredients, ['nuts']);
  });
}
