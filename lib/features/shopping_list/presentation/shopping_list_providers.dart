import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/app_database.dart';
import '../../meal_plan/domain/meal_plan.dart';
import '../data/shopping_list_repository_impl.dart';
import '../domain/shopping_item.dart';
import '../domain/shopping_list_repository.dart';

final shoppingListRepositoryProvider = Provider<ShoppingListRepository>((ref) {
  return SqliteShoppingListRepository(ref.watch(appDatabaseProvider.future));
});

/// The shopping list, loaded from the device when first used.
///
/// The database is the source of truth: every change is written first and
/// the list is then read back, so the screen always shows what is stored.
class ShoppingListNotifier extends AsyncNotifier<List<ShoppingItem>> {
  @override
  Future<List<ShoppingItem>> build() {
    return ref.watch(shoppingListRepositoryProvider).loadItems();
  }

  Future<void> addItem(ShoppingItemDraft item) {
    return _change((repository) => repository.addItems([item]));
  }

  /// Adds the ingredients of [plan] and returns how many entries were added.
  Future<int> addMealPlan(MealPlan plan) async {
    final items = shoppingItemsForMealPlan(plan);
    await _change((repository) => repository.addItems(items));
    return items.length;
  }

  Future<void> setPurchased(ShoppingItem item, {required bool isPurchased}) {
    return _change(
      (repository) =>
          repository.setPurchased(item.id, isPurchased: isPurchased),
    );
  }

  Future<void> remove(ShoppingItem item) {
    return _change((repository) => repository.removeItem(item.id));
  }

  Future<void> _change(
    Future<void> Function(ShoppingListRepository repository) change,
  ) async {
    final repository = ref.read(shoppingListRepositoryProvider);
    await change(repository);
    state = AsyncData(await repository.loadItems());
  }
}

final shoppingListProvider =
    AsyncNotifierProvider<ShoppingListNotifier, List<ShoppingItem>>(
      ShoppingListNotifier.new,
    );
