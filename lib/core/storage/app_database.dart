import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

/// File name of the app's SQLite database.
const appDatabaseFileName = 'meal_planner.db';

/// Creates the tables of the app database.
///
/// - `cached_recipes` and `cache_info` hold the last downloaded recipe list,
///   so recipes can be shown without a connection.
/// - `meal_plans` holds the meal plans the user saved.
/// - `shopping_items` holds the shopping list.
Future<void> createAppSchema(Database database, int version) async {
  final batch = database.batch();
  batch.execute('''
    CREATE TABLE cached_recipes (
      id TEXT PRIMARY KEY,
      position INTEGER NOT NULL,
      payload TEXT NOT NULL
    )
  ''');
  batch.execute('''
    CREATE TABLE cache_info (
      name TEXT PRIMARY KEY,
      fetched_at INTEGER NOT NULL
    )
  ''');
  batch.execute('''
    CREATE TABLE meal_plans (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      saved_at INTEGER NOT NULL,
      diet TEXT NOT NULL,
      days TEXT NOT NULL
    )
  ''');
  batch.execute('''
    CREATE TABLE shopping_items (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      amount REAL,
      unit TEXT NOT NULL,
      is_purchased INTEGER NOT NULL DEFAULT 0
    )
  ''');
  await batch.commit(noResult: true);
}

/// Opens the app database, creating it on first use.
Future<Database> openAppDatabase() async {
  final directory = await getDatabasesPath();
  return openDatabase(
    path.join(directory, appDatabaseFileName),
    version: 1,
    onCreate: createAppSchema,
  );
}

/// The single database connection shared by all local data sources.
final appDatabaseProvider = FutureProvider<Database>((ref) async {
  final database = await openAppDatabase();
  ref.onDispose(database.close);
  return database;
});
