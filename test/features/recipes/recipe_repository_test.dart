import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/network/api_exception.dart';
import 'package:meal_planner/features/recipes/data/recipe_dto.dart';
import 'package:meal_planner/features/recipes/data/recipe_local_data_source.dart';
import 'package:meal_planner/features/recipes/data/recipe_repository_impl.dart';
import 'package:meal_planner/features/recipes/domain/recipe_catalog.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late FakeRecipeApiService api;
  late FakeRecipeLocalDataSource cache;
  late RecipeRepositoryImpl repository;

  final storedAt = DateTime(2026, 12, 1, 8);
  CachedRecipes storedRecipes() {
    return CachedRecipes(
      recipes: [recipeDto(id: 'old', name: 'Stored Soup')],
      fetchedAt: storedAt,
    );
  }

  const offline = ApiException('Could not reach the server.');

  setUp(() {
    api = FakeRecipeApiService();
    cache = FakeRecipeLocalDataSource();
    repository = RecipeRepositoryImpl(api: api, cache: cache);
  });

  test('first launch downloads the recipes, stores and emits them', () async {
    api.answers = [
      [recipeDto(id: '1', name: 'Fresh Soup')],
    ];

    final catalogs = await repository.watchRecipes().toList();

    expect(catalogs, hasLength(1));
    expect(catalogs.single.freshness, RecipeFreshness.fresh);
    expect(catalogs.single.recipes.single.name, 'Fresh Soup');
    expect(cache.stored!.recipes.single.id, '1');
  });

  test(
    'stored recipes are shown first, then replaced by the download',
    () async {
      cache.stored = storedRecipes();
      api.answers = [
        [recipeDto(id: 'new', name: 'Fresh Soup')],
      ];

      final catalogs = await repository.watchRecipes().toList();

      expect(catalogs.map((catalog) => catalog.freshness), [
        RecipeFreshness.refreshing,
        RecipeFreshness.fresh,
      ]);
      expect(catalogs.first.recipes.single.name, 'Stored Soup');
      expect(catalogs.first.fetchedAt, storedAt);
      expect(catalogs.last.recipes.single.name, 'Fresh Soup');
      expect(catalogs.last.fetchedAt.isAfter(storedAt), isTrue);
      expect(cache.stored!.recipes.single.id, 'new');
    },
  );

  test(
    'offline, the stored recipes stay available and are marked stale',
    () async {
      cache.stored = storedRecipes();
      api.answers = [offline];

      final catalogs = await repository.watchRecipes().toList();

      expect(catalogs.map((catalog) => catalog.freshness), [
        RecipeFreshness.refreshing,
        RecipeFreshness.stale,
      ]);
      expect(catalogs.last.recipes.single.name, 'Stored Soup');
      expect(catalogs.last.fetchedAt, storedAt);
      expect(cache.stored!.recipes.single.id, 'old');
    },
  );

  test('offline with nothing stored fails with the API error', () async {
    api.answers = [offline];

    await expectLater(repository.watchRecipes(), emitsError(same(offline)));
    expect(cache.stored, isNull);
  });

  test('going online again replaces the stale recipes', () async {
    cache.stored = storedRecipes();
    api.answers = [
      offline,
      [recipeDto(id: 'new', name: 'Fresh Soup')],
    ];

    final whileOffline = await repository.watchRecipes().toList();
    final backOnline = await repository.watchRecipes().toList();

    expect(whileOffline.last.freshness, RecipeFreshness.stale);
    expect(backOnline.last.freshness, RecipeFreshness.fresh);
    expect(backOnline.last.recipes.single.name, 'Fresh Soup');
  });

  test('an older, slower download never overwrites a newer one', () async {
    final slow = Completer<List<RecipeDto>>();
    final fast = Completer<List<RecipeDto>>();
    api.answers = [slow, fast];

    final firstRefresh = repository.watchRecipes().toList();
    await pumpEventQueue();
    final secondRefresh = repository.watchRecipes().toList();
    await pumpEventQueue();

    fast.complete([recipeDto(id: 'newer', name: 'Newer Soup')]);
    final newer = await secondRefresh;
    slow.complete([recipeDto(id: 'older', name: 'Older Soup')]);
    final older = await firstRefresh;

    expect(newer.single.recipes.single.name, 'Newer Soup');
    expect(older, isEmpty);
    expect(cache.stored!.recipes.single.id, 'newer');
  });
}
