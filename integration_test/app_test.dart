import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meal_planner/core/components/bottom_navigation.dart';
import 'package:meal_planner/core/network/api_exception.dart';
import 'package:meal_planner/core/storage/app_database.dart';
import 'package:meal_planner/features/home/recipe_card.dart';
import 'package:meal_planner/features/meal_plan/domain/meal_plan.dart';
import 'package:meal_planner/features/meal_plan/presentation/meal_plan_providers.dart';
import 'package:meal_planner/features/recipes/presentation/recipe_providers.dart';
import 'package:meal_planner/main.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/fakes.dart';
import '../test/support/fixtures.dart';

/// End-to-end tests that run the whole app on a device or emulator.
///
/// Everything is real, including the SQLite database and SharedPreferences
/// on the device, except the two remote services: the recipe API and the AI
/// backend are replaced with fakes so the tests are repeatable and need no
/// running server.
///
/// Run with: `flutter test integration_test -d <device id>`
///
/// Note that the tests erase the data the app has stored on that device
/// (favorites, preferences, saved plans, shopping list, cached recipes).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const offline = ApiException(
    'Could not reach the server. Check your connection and try again.',
  );

  late FakeRecipeApiService api;
  late FakeAiMealPlanService ai;
  late List<GenerationRequest> aiRequests;

  /// Removes everything the app has stored on the device.
  Future<void> clearDeviceStorage() async {
    SharedPreferences.resetStatic();
    final preferences = await SharedPreferences.getInstance();
    await preferences.clear();
    await deleteDatabase(
      path.join(await getDatabasesPath(), appDatabaseFileName),
    );
  }

  // The app is left without test data when the tests are done.
  tearDownAll(clearDeviceStorage);

  setUp(() async {
    // Every test starts like a fresh install.
    await clearDeviceStorage();

    api = FakeRecipeApiService()
      ..answers = [
        [
          recipeDto(id: '1', name: 'Banana Pancakes', mealType: 'Breakfast'),
          recipeDto(id: '2', name: 'Tomato Soup', mealType: 'Lunch'),
        ],
      ];
    aiRequests = [];
    ai = FakeAiMealPlanService(({
      required diet,
      required numberOfDays,
      required mealsPerDay,
      required excludedIngredients,
    }) {
      aiRequests.add((
        diet: diet,
        numberOfDays: numberOfDays,
        mealsPerDay: mealsPerDay,
        excludedIngredients: excludedIngredients,
      ));
      return mealPlanJson(
        days: numberOfDays,
        mealTypes: mealsPerDay == 2
            ? ['lunch', 'dinner']
            : ['breakfast', 'lunch', 'dinner'],
      );
    });
  });

  /// Starts the app the way a new process would: nothing is in memory, the
  /// database and the preferences are opened from the device.
  Future<void> launchApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        retry: (retryCount, error) => null,
        overrides: [
          recipeApiServiceProvider.overrideWithValue(api),
          aiMealPlanServiceProvider.overrideWithValue(ai),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pump();
  }

  /// Ends the running app and forgets everything that was only in memory.
  Future<void> closeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 500));
    SharedPreferences.resetStatic();
  }

  /// Lets the app run until [finder] finds something.
  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    final deadline = DateTime.now().add(const Duration(seconds: 20));
    while (finder.evaluate().isEmpty) {
      if (DateTime.now().isAfter(deadline)) {
        fail('Timed out waiting for $finder');
      }
      await tester.pump(const Duration(milliseconds: 100));
    }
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

  Future<void> tapWhenVisible(WidgetTester tester, Finder finder) async {
    await waitFor(tester, finder);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pump();
  }

  List<String> shownRecipes(WidgetTester tester) {
    return tester
        .widgetList<RecipeCard>(find.byType(RecipeCard))
        .map((card) => card.recipe.name)
        .toList();
  }

  testWidgets('recipes loaded once stay available without a connection', (
    tester,
  ) async {
    // First start, online: the recipes are downloaded and stored.
    await launchApp(tester);
    await waitFor(tester, find.text('Banana Pancakes'));
    expect(find.textContaining('You are offline'), findsNothing);
    await closeApp(tester);

    // Second start, offline: the stored recipes are shown, marked as old.
    api.answers = [offline];
    await launchApp(tester);
    await waitFor(tester, find.textContaining('You are offline'));
    expect(shownRecipes(tester), contains('Banana Pancakes'));

    // Searching works on the stored recipes.
    await tester.enterText(find.byType(TextField), 'soup');
    await tester.pumpAndSettle();
    expect(shownRecipes(tester), ['Tomato Soup']);
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();

    // The connection returns: Retry replaces the stored list.
    api.answers = [
      [recipeDto(id: '9', name: 'Fresh Dal Fry', mealType: 'Dinner')],
    ];
    await tester.tap(find.text('Retry'));
    await waitFor(tester, find.text('Fresh Dal Fry'));
    expect(find.textContaining('You are offline'), findsNothing);
    expect(shownRecipes(tester), ['Fresh Dal Fry']);
    await closeApp(tester);

    // The new list is what the next offline start shows.
    api.answers = [offline];
    await launchApp(tester);
    await waitFor(tester, find.textContaining('You are offline'));
    expect(shownRecipes(tester), ['Fresh Dal Fry']);
  });

  testWidgets('a first start without a connection shows an error and Retry', (
    tester,
  ) async {
    api.answers = [offline];
    await launchApp(tester);
    await waitFor(tester, find.text(offline.message));
    expect(find.byType(RecipeCard), findsNothing);

    api.answers = [
      [recipeDto(id: '1', name: 'Banana Pancakes', mealType: 'Breakfast')],
    ];
    await tester.tap(find.text('Retry'));
    await waitFor(tester, find.text('Banana Pancakes'));
    expect(find.text(offline.message), findsNothing);
  });

  testWidgets(
    'favorites, preferences, saved plans and the shopping list survive a restart',
    (tester) async {
      await launchApp(tester);
      await waitFor(tester, find.text('Banana Pancakes'));

      // Mark a recipe as a favorite on its details screen.
      await tester.tap(find.text('Banana Pancakes'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add to favorites'));
      await waitFor(tester, find.byTooltip('Remove from favorites'));
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      // Change the preferences.
      await openTab(tester, 'Preferences');
      await tapWhenVisible(tester, find.text('Vegan'));
      await tapWhenVisible(tester, find.text('1'));
      await tapWhenVisible(tester, find.text('2'));
      await tester.enterText(find.byType(TextField), 'nuts');
      await tester.pumpAndSettle();

      // Generate a plan: it follows the preferences.
      await openTab(tester, 'Meal Plan');
      await tapWhenVisible(tester, find.text('Generate Meal Plan'));
      await waitFor(tester, find.text('Vegan meal plan'));
      final request = aiRequests.single;
      expect(request.diet, MealDiet.vegan);
      expect(request.numberOfDays, 1);
      expect(request.mealsPerDay, 2);
      expect(request.excludedIngredients, ['nuts']);
      expect(find.text('Rice bowl 1 lunch'), findsOneWidget);
      expect(find.text('Rice bowl 1 dinner'), findsOneWidget);

      // Keep the plan and shop for it.
      await tapWhenVisible(tester, find.text('Save plan'));
      await waitFor(tester, find.text('Saved'));
      await tapWhenVisible(tester, find.text('Add to shopping list'));
      await waitFor(tester, find.textContaining('added to the shopping list'));

      // Check the ingredient off and add an item by hand.
      await openTab(tester, 'Shopping List');
      await waitFor(tester, find.text('Rice'));
      expect(find.text('160 g'), findsOneWidget);
      await tester.tap(find.text('Rice'));
      await waitFor(
        tester,
        find.byWidgetPredicate(
          (widget) => widget is CheckboxListTile && widget.value == true,
        ),
      );
      await tester.tap(find.text('Add item'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Item'),
        'Milk',
      );
      await tester.tap(find.text('Add'));
      await waitFor(tester, find.text('Milk'));

      // Restart the app.
      await closeApp(tester);
      await launchApp(tester);
      await waitFor(tester, find.text('Banana Pancakes'));

      // The favorite is still marked.
      await tapWhenVisible(tester, find.text('Favorites'));
      await tester.pumpAndSettle();
      expect(shownRecipes(tester), ['Banana Pancakes']);

      // The preferences were loaded again.
      await openTab(tester, 'Preferences');
      await waitFor(tester, find.widgetWithText(TextField, 'nuts'));
      expect(
        tester
            .widget<SegmentedButton<MealDiet>>(
              find.byType(SegmentedButton<MealDiet>),
            )
            .selected,
        {MealDiet.vegan},
      );
      expect(
        tester
            .widgetList<SegmentedButton<int>>(find.byType(SegmentedButton<int>))
            .map((button) => button.selected.single),
        [1, 2],
      );

      // The saved plan can be opened again.
      await openTab(tester, 'Meal Plan');
      await tapWhenVisible(tester, find.text('Saved plans'));
      await tapWhenVisible(tester, find.text('Vegan · 1 day'));
      await waitFor(tester, find.text('Rice bowl 1 dinner'));
      expect(find.text('Vegan meal plan'), findsOneWidget);

      // The shopping list kept its items and the check mark.
      await openTab(tester, 'Shopping List');
      await waitFor(tester, find.text('Rice'));
      final rice = tester.widget<CheckboxListTile>(
        find.widgetWithText(CheckboxListTile, 'Rice'),
      );
      final milk = tester.widget<CheckboxListTile>(
        find.widgetWithText(CheckboxListTile, 'Milk'),
      );
      expect(rice.value, isTrue);
      expect(milk.value, isFalse);
    },
  );
}
