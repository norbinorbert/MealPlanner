import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/recipes/domain/recipe.dart';
import 'package:meal_planner/features/recipes/domain/recipe_filter.dart';

import '../../support/fixtures.dart';

void main() {
  final recipes = [
    recipe(
      id: '1',
      name: 'Banana Pancakes',
      mealType: 'Breakfast',
      prepTimeMinutes: 15,
    ),
    recipe(
      id: '2',
      name: 'Creamy Tomato Soup',
      mealType: 'Lunch',
      prepTimeMinutes: 45,
    ),
    recipe(
      id: '3',
      name: 'Beef Stroganoff',
      mealType: 'Dinner',
      prepTimeMinutes: 30,
    ),
    recipe(
      id: '4',
      name: 'Tomato Egg Stir Fry',
      mealType: 'Lunch',
      prepTimeMinutes: 20,
    ),
    recipe(
      id: '5',
      name: 'Mystery Stew',
      mealType: 'Dinner',
      prepTimeMinutes: null,
    ),
  ];

  List<String> idsMatching(
    RecipeFilter filter, {
    Set<String> favorites = const {},
  }) {
    return filter
        .applyTo(recipes, favoriteIds: favorites)
        .map((Recipe recipe) => recipe.id)
        .toList();
  }

  test('an empty filter keeps every recipe in order', () {
    const filter = RecipeFilter();

    expect(filter.isActive, isFalse);
    expect(idsMatching(filter), ['1', '2', '3', '4', '5']);
  });

  test('search matches part of the name, ignoring case and spaces', () {
    expect(idsMatching(const RecipeFilter(query: 'tomato')), ['2', '4']);
    expect(idsMatching(const RecipeFilter(query: '  STROG ')), ['3']);
    expect(idsMatching(const RecipeFilter(query: 'sushi')), isEmpty);
  });

  test('the meal type filter keeps only that type', () {
    expect(idsMatching(const RecipeFilter(mealType: 'Lunch')), ['2', '4']);
  });

  test('the prep time filter keeps recipes that are quick enough', () {
    expect(idsMatching(const RecipeFilter(maxPrepMinutes: 30)), [
      '1',
      '3',
      '4',
    ]);
    expect(idsMatching(const RecipeFilter(maxPrepMinutes: 15)), ['1']);
  });

  test('a recipe with unknown prep time is not claimed to be quick', () {
    expect(
      idsMatching(const RecipeFilter(maxPrepMinutes: 600)),
      isNot(contains('5')),
    );
  });

  test('the favorites filter keeps only favorite recipes', () {
    const filter = RecipeFilter(favoritesOnly: true);

    expect(idsMatching(filter, favorites: {'3', '5'}), ['3', '5']);
    expect(idsMatching(filter), isEmpty);
  });

  test('search and filters combine', () {
    const filter = RecipeFilter(
      query: 'tomato',
      mealType: 'Lunch',
      maxPrepMinutes: 30,
      favoritesOnly: true,
    );

    expect(filter.isActive, isTrue);
    expect(idsMatching(filter, favorites: {'2', '4'}), ['4']);
  });

  test('criteria can be changed and cleared one at a time', () {
    final filter = const RecipeFilter(query: 'soup')
        .withMealType('Lunch')
        .withMaxPrepMinutes(45)
        .copyWith(favoritesOnly: true);

    expect(filter.query, 'soup');
    expect(filter.mealType, 'Lunch');
    expect(filter.maxPrepMinutes, 45);
    expect(filter.favoritesOnly, isTrue);

    final cleared = filter.withMealType(null).withMaxPrepMinutes(null);

    expect(cleared.mealType, isNull);
    expect(cleared.maxPrepMinutes, isNull);
    expect(cleared.query, 'soup');
    expect(cleared.favoritesOnly, isTrue);
  });
}
