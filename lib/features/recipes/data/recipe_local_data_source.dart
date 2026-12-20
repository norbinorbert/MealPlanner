import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'recipe_dto.dart';

/// The recipes stored on the device and when they were downloaded.
class CachedRecipes {
  const CachedRecipes({required this.recipes, required this.fetchedAt});

  final List<RecipeDto> recipes;
  final DateTime fetchedAt;
}

/// Keeps the last downloaded recipe list in the local SQLite database.
///
/// This is a cache: its content can always be downloaded again, so it is
/// replaced as a whole after every successful download.
class RecipeLocalDataSource {
  const RecipeLocalDataSource(this._database);

  static const _cacheName = 'recipes';

  final Future<Database> _database;

  /// The stored recipes, or `null` when nothing was stored yet.
  ///
  /// Rows that can no longer be decoded are skipped.
  Future<CachedRecipes?> read() async {
    final database = await _database;
    final info = await database.query(
      'cache_info',
      where: 'name = ?',
      whereArgs: [_cacheName],
    );
    if (info.isEmpty) {
      return null;
    }

    final rows = await database.query('cached_recipes', orderBy: 'position');
    final recipes = <RecipeDto>[];
    for (final row in rows) {
      final recipe = _decode(row['payload']);
      if (recipe != null && recipe.isValid) {
        recipes.add(recipe);
      }
    }
    return CachedRecipes(
      recipes: recipes,
      fetchedAt: DateTime.fromMillisecondsSinceEpoch(
        info.first['fetched_at']! as int,
      ),
    );
  }

  /// Replaces the stored recipes with [recipes], downloaded at [fetchedAt].
  ///
  /// Runs in one transaction, so a failure leaves the previous cache intact.
  Future<void> replaceAll(List<RecipeDto> recipes, DateTime fetchedAt) async {
    final database = await _database;
    await database.transaction((transaction) async {
      final batch = transaction.batch();
      batch.delete('cached_recipes');
      for (final (position, recipe) in recipes.indexed) {
        batch.insert('cached_recipes', {
          'id': recipe.id,
          'position': position,
          'payload': jsonEncode(recipe.toJson()),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      batch.insert('cache_info', {
        'name': _cacheName,
        'fetched_at': fetchedAt.millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await batch.commit(noResult: true);
    });
  }

  RecipeDto? _decode(Object? payload) {
    if (payload is! String) {
      return null;
    }
    try {
      final json = jsonDecode(payload);
      return json is Map<String, dynamic> ? RecipeDto.fromJson(json) : null;
    } on FormatException {
      return null;
    }
  }
}
