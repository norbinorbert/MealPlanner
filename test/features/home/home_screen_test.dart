import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meal_planner/core/network/api_exception.dart';
import 'package:meal_planner/features/home/home_screen.dart';
import 'package:meal_planner/features/home/recipe_card.dart';
import 'package:meal_planner/features/recipes/domain/recipe_catalog.dart';
import 'package:meal_planner/features/recipes/presentation/recipe_providers.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';
import '../../support/pump.dart';

// Tall enough to show all three sample recipes below the header.
const _tallPhone = Size(390, 1600);

/// The spinner of the loading state. The progress card also draws rings with
/// [CircularProgressIndicator], but those have a fixed value.
final _loadingIndicator = find.byWidgetPredicate(
  (widget) => widget is CircularProgressIndicator && widget.value == null,
);

void main() {
  late InMemoryFavoritesRepository favorites;

  setUp(() {
    favorites = InMemoryFavoritesRepository();
  });

  Future<FakeRecipeRepository> pumpHome(
    WidgetTester tester,
    Stream<RecipeCatalog> Function() onWatch, {
    Size size = _tallPhone,
  }) async {
    final repository = FakeRecipeRepository(onWatch);
    await pumpScreen(
      tester,
      const HomeScreen(),
      size: size,
      overrides: [
        recipeRepositoryProvider.overrideWithValue(repository),
        favoritesRepositoryProvider.overrideWithValue(favorites),
      ],
    );
    await tester.pump();
    return repository;
  }

  Future<void> tapChip(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pump();
  }

  List<String> shownRecipes(WidgetTester tester) {
    return tester
        .widgetList<RecipeCard>(find.byType(RecipeCard))
        .map((card) => card.recipe.name)
        .toList();
  }

  group('loading states', () {
    testWidgets('shows a spinner until the recipes arrive', (tester) async {
      final recipes = StreamController<RecipeCatalog>();
      addTearDown(recipes.close);

      await pumpHome(tester, () => recipes.stream);

      expect(_loadingIndicator, findsOneWidget);
      expect(find.byType(RecipeCard), findsNothing);

      recipes.add(catalog());
      await tester.pump();

      expect(_loadingIndicator, findsNothing);
      expect(shownRecipes(tester), [
        'Banana Pancakes',
        'Tomato Soup',
        'Beef Stroganoff',
      ]);
    });

    testWidgets('says so when the API has no recipes', (tester) async {
      await pumpHome(tester, () => Stream.value(catalog(recipes: [])));

      expect(find.text('No recipes found.'), findsOneWidget);
      expect(find.byType(RecipeCard), findsNothing);
    });

    testWidgets('shows the error with a Retry that loads again', (
      tester,
    ) async {
      const failure = ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
      final repository = await pumpHome(tester, () => Stream.error(failure));

      expect(find.text(failure.message), findsOneWidget);
      expect(find.byType(RecipeCard), findsNothing);

      repository.onWatch = () => Stream.value(catalog());
      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump();

      expect(repository.watchCount, 2);
      expect(find.text(failure.message), findsNothing);
      expect(find.byType(RecipeCard), findsNWidgets(3));
    });
  });

  group('offline', () {
    testWidgets('keeps showing stored recipes and says they may be old', (
      tester,
    ) async {
      final repository = await pumpHome(
        tester,
        () => Stream.value(
          catalog(
            freshness: RecipeFreshness.stale,
            fetchedAt: DateTime(2026, 12, 20, 9, 30),
          ),
        ),
      );

      expect(find.byType(RecipeCard), findsNWidgets(3));
      expect(find.textContaining('You are offline'), findsOneWidget);
      expect(find.textContaining('Dec 20, 2026'), findsOneWidget);

      repository.onWatch = () => Stream.value(catalog());
      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump();

      expect(repository.watchCount, 2);
      expect(find.textContaining('You are offline'), findsNothing);
      expect(find.byType(RecipeCard), findsNWidgets(3));
    });

    testWidgets('shows stored recipes with a progress bar while refreshing', (
      tester,
    ) async {
      final recipes = StreamController<RecipeCatalog>();
      addTearDown(recipes.close);
      await pumpHome(tester, () => recipes.stream);

      recipes.add(catalog(freshness: RecipeFreshness.refreshing));
      await tester.pump();

      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.byType(RecipeCard), findsNWidgets(3));

      recipes.add(catalog());
      await tester.pump();

      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(RecipeCard), findsNWidgets(3));
    });
  });

  group('search and filters', () {
    testWidgets('search narrows the list as the user types', (tester) async {
      await pumpHome(tester, () => Stream.value(catalog()));

      await tester.enterText(find.byType(TextField), 'soup');
      await tester.pump();
      expect(shownRecipes(tester), ['Tomato Soup']);

      await tester.enterText(find.byType(TextField), 'sushi');
      await tester.pump();
      expect(find.byType(RecipeCard), findsNothing);
      expect(
        find.text('No recipes match. Try another search or filter.'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      expect(find.byType(RecipeCard), findsNWidgets(3));
    });

    testWidgets('a meal type chip filters and can be switched off', (
      tester,
    ) async {
      await pumpHome(tester, () => Stream.value(catalog()));

      await tapChip(tester, 'Dinner');
      expect(shownRecipes(tester), ['Beef Stroganoff']);

      await tapChip(tester, 'Breakfast');
      expect(shownRecipes(tester), ['Banana Pancakes']);

      await tapChip(tester, 'Breakfast');
      expect(find.byType(RecipeCard), findsNWidgets(3));
    });

    testWidgets('a prep time chip keeps the quick recipes', (tester) async {
      await pumpHome(tester, () => Stream.value(catalog()));

      await tapChip(tester, 'Up to 30 min');

      expect(shownRecipes(tester), ['Banana Pancakes', 'Beef Stroganoff']);
    });

    testWidgets('the Favorites chip shows favorites and follows changes', (
      tester,
    ) async {
      favorites = InMemoryFavoritesRepository({'2'});
      await pumpHome(tester, () => Stream.value(catalog()));

      await tapChip(tester, 'Favorites');
      expect(shownRecipes(tester), ['Tomato Soup']);

      await tester.tap(find.byTooltip('Remove from favorites'));
      await tester.pump();

      expect(find.byType(RecipeCard), findsNothing);
      expect(
        find.textContaining('You have no favorite recipes yet'),
        findsOneWidget,
      );
    });
  });

  testWidgets('fits a small phone without overflowing', (tester) async {
    favorites = InMemoryFavoritesRepository({'1'});

    await pumpHome(
      tester,
      () => Stream.value(catalog(freshness: RecipeFreshness.stale)),
      size: smallPhoneSize,
    );

    expect(tester.takeException(), isNull);
    expect(find.textContaining('You are offline'), findsOneWidget);
  });
}
