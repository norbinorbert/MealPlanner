import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meal_planner/features/home/recipe_card.dart';
import 'package:meal_planner/features/recipes/presentation/recipe_providers.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';
import '../../support/pump.dart';

void main() {
  late InMemoryFavoritesRepository favorites;

  setUp(() {
    favorites = InMemoryFavoritesRepository();
  });

  Future<void> pumpCards(WidgetTester tester, List<Widget> cards) async {
    await pumpScreen(
      tester,
      ListView(children: cards),
      overrides: [favoritesRepositoryProvider.overrideWithValue(favorites)],
    );
    await tester.pump();
  }

  testWidgets('shows the name, meal type, time and calories', (tester) async {
    await pumpCards(tester, [RecipeCard(recipe: recipe())]);

    expect(find.text('Tomato Soup'), findsOneWidget);
    expect(find.text('Lunch · 30 mins · 300 kcal'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
  });

  testWidgets('leaves out values the API did not provide', (tester) async {
    await pumpCards(tester, [
      RecipeCard(recipe: recipe(prepTimeMinutes: null, energyKcal: null)),
    ]);

    expect(find.text('Lunch'), findsOneWidget);
    expect(find.textContaining('null'), findsNothing);
  });

  testWidgets('tapping the heart marks the recipe and saves it', (
    tester,
  ) async {
    await pumpCards(tester, [RecipeCard(recipe: recipe(id: '52841'))]);

    await tester.tap(find.byTooltip('Add to favorites'));
    await tester.pump();

    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsNothing);
    expect(find.byTooltip('Remove from favorites'), findsOneWidget);
    expect(favorites.stored, {'52841'});

    await tester.tap(find.byTooltip('Remove from favorites'));
    await tester.pump();

    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(favorites.stored, isEmpty);
  });

  testWidgets('a stored favorite is shown as marked', (tester) async {
    favorites = InMemoryFavoritesRepository({'2'});

    await pumpCards(tester, [
      RecipeCard(
        recipe: recipe(id: '1', name: 'Dal Fry'),
      ),
      RecipeCard(
        recipe: recipe(id: '2', name: 'Carrot Cake'),
      ),
    ]);

    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(
      find.descendant(
        of: find.widgetWithText(RecipeCard, 'Carrot Cake'),
        matching: find.byIcon(Icons.favorite),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping the card opens the details of that recipe', (
    tester,
  ) async {
    await pumpCards(tester, [RecipeCard(recipe: recipe(id: '52841'))]);

    await tester.tap(find.text('Tomato Soup'));
    await tester.pumpAndSettle();

    expect(find.text('Opened /recipes/52841'), findsOneWidget);
  });
}
