import 'user_preferences.dart';

/// Durable storage for the user's preferences.
abstract interface class PreferencesRepository {
  /// The stored preferences; defaults for everything not stored yet.
  Future<UserPreferences> load();

  /// Replaces the stored preferences with [preferences].
  Future<void> save(UserPreferences preferences);
}
