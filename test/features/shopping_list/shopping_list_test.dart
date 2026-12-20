import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/meal_plan/domain/meal_plan.dart';
import 'package:meal_planner/features/shopping_list/data/shopping_list_repository_impl.dart';
import 'package:meal_planner/features/shopping_list/domain/shopping_item.dart';
import 'package:meal_planner/features/shopping_list/presentation/shopping_list_providers.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';
import '../../support/test_database.dart';

void main() {
  group('shopping list for a meal plan', () {
    MealPlan planWith(List<List<PlannedIngredient>> ingredientsPerMeal) {
      return MealPlan(
        diet: MealDiet.regular,
        days: [
          MealPlanDay(
            dayNumber: 1,
            meals: [
              for (final ingredients in ingredientsPerMeal)
                plannedMeal(ingredients: ingredients),
            ],
          ),
        ],
      );
    }

    String describe(ShoppingItemDraft item) {
      return '${item.name}: ${item.amount} ${item.unit}'.trim();
    }

    test('lists every ingredient of every meal of every day', () {
      final items = shoppingItemsForMealPlan(mealPlan(days: 3));

      // Six meals, each with 80 g of rice.
      expect(items.map(describe), ['Rice: 480.0 g']);
    });

    test('adds up an ingredient that is used in several meals', () {
      final items = shoppingItemsForMealPlan(
        planWith([
          const [
            PlannedIngredient(name: 'Olive oil', amount: 1, unit: 'tbsp'),
            PlannedIngredient(name: 'Eggs', amount: 2, unit: ''),
          ],
          const [
            PlannedIngredient(name: 'olive oil', amount: 2, unit: 'Tbsp'),
            PlannedIngredient(name: 'Eggs', amount: 1, unit: ''),
          ],
        ]),
      );

      expect(items.map(describe), ['Olive oil: 3.0 tbsp', 'Eggs: 3.0']);
    });

    test('keeps different units of one ingredient on separate lines', () {
      final items = shoppingItemsForMealPlan(
        planWith([
          const [PlannedIngredient(name: 'Milk', amount: 200, unit: 'ml')],
          const [PlannedIngredient(name: 'Milk', amount: 1, unit: 'cup')],
        ]),
      );

      expect(items.map(describe), ['Milk: 200.0 ml', 'Milk: 1.0 cup']);
    });

    test('lists an ingredient without a quantity once', () {
      final items = shoppingItemsForMealPlan(
        planWith([
          const [PlannedIngredient(name: 'Salt', unit: 'to taste')],
          const [PlannedIngredient(name: 'Salt', unit: 'to taste')],
        ]),
      );

      expect(items, hasLength(1));
      expect(items.single.amount, isNull);
      expect(items.single.unit, 'to taste');
    });
  });

  group('stored shopping list', () {
    late Database database;
    late SqliteShoppingListRepository repository;

    setUp(() async {
      database = await openTestDatabase();
      repository = SqliteShoppingListRepository(Future.value(database));
    });

    tearDown(() => database.close());

    test('starts empty', () async {
      expect(await repository.loadItems(), isEmpty);
    });

    test('added items are stored in order, not yet bought', () async {
      await repository.addItems(const [
        ShoppingItemDraft(name: 'Rice', amount: 480, unit: 'g'),
        ShoppingItemDraft(name: 'Bananas'),
      ]);

      final items = await repository.loadItems();

      expect(items.map((item) => item.name), ['Rice', 'Bananas']);
      expect(items.first.quantityLabel, '480 g');
      expect(items.last.quantityLabel, '');
      expect(items.every((item) => !item.isPurchased), isTrue);
    });

    test('an item can be marked as bought and unmarked again', () async {
      await repository.addItems(const [
        ShoppingItemDraft(name: 'Rice'),
        ShoppingItemDraft(name: 'Milk'),
      ]);
      final milk = (await repository.loadItems()).last;

      await repository.setPurchased(milk.id, isPurchased: true);
      expect((await repository.loadItems()).map((item) => item.isPurchased), [
        false,
        true,
      ]);

      await repository.setPurchased(milk.id, isPurchased: false);
      expect((await repository.loadItems()).map((item) => item.isPurchased), [
        false,
        false,
      ]);
    });

    test('removing an item leaves the others', () async {
      await repository.addItems(const [
        ShoppingItemDraft(name: 'Rice'),
        ShoppingItemDraft(name: 'Milk'),
      ]);
      final rice = (await repository.loadItems()).first;

      await repository.removeItem(rice.id);

      expect((await repository.loadItems()).map((item) => item.name), ['Milk']);
    });

    test('the list and its check marks survive a restart', () async {
      await repository.addItems(const [
        ShoppingItemDraft(name: 'Rice', amount: 0.5, unit: 'kg'),
      ]);
      final rice = (await repository.loadItems()).single;
      await repository.setPurchased(rice.id, isPurchased: true);

      // A new repository over the same database, as after an app restart.
      final afterRestart = SqliteShoppingListRepository(Future.value(database));
      final stored = (await afterRestart.loadItems()).single;

      expect(stored.name, 'Rice');
      expect(stored.quantityLabel, '0.5 kg');
      expect(stored.isPurchased, isTrue);
    });
  });

  group('shopping list state', () {
    test(
      'adding a meal plan stores its ingredients and reports how many',
      () async {
        final repository = InMemoryShoppingListRepository();
        final container = ProviderContainer.test(
          overrides: [
            shoppingListRepositoryProvider.overrideWithValue(repository),
          ],
        );
        await container.read(shoppingListProvider.future);

        final added = await container
            .read(shoppingListProvider.notifier)
            .addMealPlan(mealPlan(days: 2));

        expect(added, 1);
        final items = container.read(shoppingListProvider).value!;
        expect(items.single.name, 'Rice');
        expect(items.single.quantityLabel, '320 g');
        expect(repository.items, hasLength(1));
      },
    );

    test('checking and removing items updates the list', () async {
      final repository = InMemoryShoppingListRepository();
      final container = ProviderContainer.test(
        overrides: [
          shoppingListRepositoryProvider.overrideWithValue(repository),
        ],
      );
      await container.read(shoppingListProvider.future);
      final notifier = container.read(shoppingListProvider.notifier);

      await notifier.addItem(const ShoppingItemDraft(name: 'Milk'));
      await notifier.addItem(const ShoppingItemDraft(name: 'Bread'));
      final milk = container.read(shoppingListProvider).value!.first;
      await notifier.setPurchased(milk, isPurchased: true);

      expect(
        container
            .read(shoppingListProvider)
            .value!
            .map((item) => '${item.name}:${item.isPurchased}'),
        ['Milk:true', 'Bread:false'],
      );

      await notifier.remove(milk);

      expect(
        container.read(shoppingListProvider).value!.map((item) => item.name),
        ['Bread'],
      );
    });
  });
}
