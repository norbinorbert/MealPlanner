import 'shopping_item.dart';

/// Durable storage for the shopping list.
abstract interface class ShoppingListRepository {
  /// The stored entries in the order they were added.
  Future<List<ShoppingItem>> loadItems();

  /// Appends [items] to the list.
  Future<void> addItems(List<ShoppingItemDraft> items);

  /// Marks the entry with the given [id] as bought or not bought.
  Future<void> setPurchased(int id, {required bool isPurchased});

  /// Removes the entry with the given [id].
  Future<void> removeItem(int id);
}
