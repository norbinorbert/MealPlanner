import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/recipes/data/recipe_local_data_source.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/fixtures.dart';
import '../../support/test_database.dart';

void main() {
  late Database database;
  late RecipeLocalDataSource cache;

  setUp(() async {
    database = await openTestDatabase();
    cache = RecipeLocalDataSource(Future.value(database));
  });

  tearDown(() => database.close());

  test('nothing is stored before the first download', () async {
    expect(await cache.read(), isNull);
  });

  test('stored recipes come back in order with their download time', () async {
    final fetchedAt = DateTime(2026, 12, 20, 9, 30);
    await cache.replaceAll([
      recipeDto(id: 'b', name: 'Second in the alphabet, first in the list'),
      recipeDto(id: 'a', name: 'Dal Fry'),
    ], fetchedAt);

    final stored = await cache.read();

    expect(stored!.fetchedAt, fetchedAt);
    expect(stored.recipes.map((recipe) => recipe.id), ['b', 'a']);
    expect(
      stored.recipes.last.toJson(),
      recipeDto(id: 'a', name: 'Dal Fry').toJson(),
    );
  });

  test('a new download replaces the stored recipes completely', () async {
    await cache.replaceAll([
      recipeDto(id: '1'),
      recipeDto(id: '2'),
    ], DateTime(2026, 12, 1));
    final later = DateTime(2026, 12, 2);
    await cache.replaceAll([recipeDto(id: '3')], later);

    final stored = await cache.read();

    expect(stored!.fetchedAt, later);
    expect(stored.recipes.map((recipe) => recipe.id), ['3']);
  });

  test('an empty download is remembered as an empty list', () async {
    await cache.replaceAll(const [], DateTime(2026, 12, 1));

    final stored = await cache.read();

    expect(stored, isNotNull);
    expect(stored!.recipes, isEmpty);
  });

  test('a damaged row is skipped instead of failing the whole read', () async {
    await cache.replaceAll([
      recipeDto(id: '1'),
      recipeDto(id: '2'),
    ], DateTime(2026));
    await database.update(
      'cached_recipes',
      {'payload': '{broken'},
      where: 'id = ?',
      whereArgs: ['1'],
    );

    final stored = await cache.read();

    expect(stored!.recipes.map((recipe) => recipe.id), ['2']);
  });
}
