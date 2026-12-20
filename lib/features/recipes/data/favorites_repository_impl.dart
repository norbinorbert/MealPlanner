import 'package:shared_preferences/shared_preferences.dart';

import '../domain/favorites_repository.dart';

/// [FavoritesRepository] backed by `SharedPreferences`.
///
/// A short list of IDs with no queries is exactly what a key-value store is
/// for, so no database table is used.
class SharedPreferencesFavoritesRepository implements FavoritesRepository {
  const SharedPreferencesFavoritesRepository(this._preferences);

  static const _storageKey = 'favorite_recipe_ids';

  final Future<SharedPreferences> _preferences;

  @override
  Future<Set<String>> loadFavoriteIds() async {
    final preferences = await _preferences;
    return preferences.getStringList(_storageKey)?.toSet() ?? <String>{};
  }

  @override
  Future<void> saveFavoriteIds(Set<String> ids) async {
    final preferences = await _preferences;
    await preferences.setStringList(_storageKey, ids.toList());
  }
}
