import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/shared_preferences_provider.dart';
import '../data/preferences_repository_impl.dart';
import '../domain/preferences_repository.dart';
import '../domain/user_preferences.dart';

final preferencesRepositoryProvider = Provider<PreferencesRepository>((ref) {
  return SharedPreferencesPreferencesRepository(
    ref.watch(sharedPreferencesProvider.future),
  );
});

/// The user's preferences, loaded from the device when the app starts
/// using them.
class UserPreferencesNotifier extends AsyncNotifier<UserPreferences> {
  @override
  Future<UserPreferences> build() {
    return ref.watch(preferencesRepositoryProvider).load();
  }

  /// Applies [preferences] immediately and stores them on the device.
  ///
  /// If storing fails the previous preferences are restored, so the app
  /// never shows settings that would be gone after a restart.
  Future<void> save(UserPreferences preferences) async {
    final previous = state;
    state = AsyncData(preferences);
    try {
      await ref.read(preferencesRepositoryProvider).save(preferences);
    } on Exception {
      if (identical(state.value, preferences)) {
        state = previous;
      }
    }
  }
}

final userPreferencesProvider =
    AsyncNotifierProvider<UserPreferencesNotifier, UserPreferences>(
      UserPreferencesNotifier.new,
    );
