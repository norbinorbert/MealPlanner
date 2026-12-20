import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/recipes/presentation/recipe_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';

void main() {
  ProviderContainer containerWith(InMemoryFavoritesRepository repository) {
    return ProviderContainer.test(
      overrides: [favoritesRepositoryProvider.overrideWithValue(repository)],
    );
  }

  test('toggling adds a favorite, toggling again removes it', () async {
    final repository = InMemoryFavoritesRepository();
    final container = containerWith(repository);
    await container.read(favoriteProvider.future);
    final notifier = container.read(favoriteProvider.notifier);

    await notifier.toggle('52841');
    expect(container.read(favoriteProvider).value, {'52841'});
    expect(repository.stored, {'52841'});

    await notifier.toggle('52841');
    expect(container.read(favoriteProvider).value, isEmpty);
    expect(repository.stored, isEmpty);
  });

  test('the change is visible before saving has finished', () async {
    final container = containerWith(InMemoryFavoritesRepository());
    await container.read(favoriteProvider.future);

    final saving = container.read(favoriteProvider.notifier).toggle('1');

    expect(container.read(favoriteProvider).value, {'1'});
    await saving;
  });

  test('a change that cannot be saved is undone', () async {
    final repository = InMemoryFavoritesRepository({'1'})..failOnSave = true;
    final container = containerWith(repository);
    await container.read(favoriteProvider.future);

    await container.read(favoriteProvider.notifier).toggle('2');

    expect(container.read(favoriteProvider).value, {'1'});
    expect(repository.stored, {'1'});
  });

  test('tapping the same favorite three times quickly leaves it set', () async {
    final repository = InMemoryFavoritesRepository();
    final container = containerWith(repository);
    await container.read(favoriteProvider.future);
    final notifier = container.read(favoriteProvider.notifier);

    await Future.wait([
      notifier.toggle('1'),
      notifier.toggle('1'),
      notifier.toggle('1'),
    ]);

    expect(container.read(favoriteProvider).value, {'1'});
    expect(repository.stored, {'1'});
  });

  test('favorites are still there after the app restarts', () async {
    SharedPreferences.setMockInitialValues({});

    // First run: mark two recipes, using the real SharedPreferences storage.
    final firstRun = ProviderContainer.test();
    await firstRun.read(favoriteProvider.future);
    await firstRun.read(favoriteProvider.notifier).toggle('52841');
    await firstRun.read(favoriteProvider.notifier).toggle('52982');
    firstRun.dispose();

    // Restart: all in-memory state is gone, only the stored values remain.
    SharedPreferences.resetStatic();
    final secondRun = ProviderContainer.test();

    expect(await secondRun.read(favoriteProvider.future), {'52841', '52982'});
  });
}
