import 'package:sqflite/sqflite.dart';

import '../domain/shopping_item.dart';
import '../domain/shopping_list_repository.dart';

/// [ShoppingListRepository] backed by the local SQLite database.
///
/// Each entry is a row, so checking off or removing one entry is a single
/// small update instead of rewriting the whole list.
class SqliteShoppingListRepository implements ShoppingListRepository {
  const SqliteShoppingListRepository(this._database);

  static const _table = 'shopping_items';

  final Future<Database> _database;

  @override
  Future<List<ShoppingItem>> loadItems() async {
    final database = await _database;
    final rows = await database.query(_table, orderBy: 'id');
    return [
      for (final row in rows)
        ShoppingItem(
          id: row['id']! as int,
          name: row['name']! as String,
          amount: (row['amount'] as num?)?.toDouble(),
          unit: row['unit']! as String,
          isPurchased: row['is_purchased'] == 1,
        ),
    ];
  }

  @override
  Future<void> addItems(List<ShoppingItemDraft> items) async {
    final database = await _database;
    await database.transaction((transaction) async {
      final batch = transaction.batch();
      for (final item in items) {
        batch.insert(_table, {
          'name': item.name,
          'amount': item.amount,
          'unit': item.unit,
        });
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<void> setPurchased(int id, {required bool isPurchased}) async {
    final database = await _database;
    await database.update(
      _table,
      {'is_purchased': isPurchased ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> removeItem(int id) async {
    final database = await _database;
    await database.delete(_table, where: 'id = ?', whereArgs: [id]);
  }
}
