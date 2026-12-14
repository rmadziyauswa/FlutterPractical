import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/fixtures/seed_data.dart';
import '../models/persisted_state.dart';
import 'local_storage_service.dart';

class SharedPrefsStorage implements LocalStorageService {
  SharedPrefsStorage({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const storageKey = 'nova_pay_state_v1';

  final SharedPreferencesAsync _preferences;

  @override
  Future<PersistedState> load() async {
    try {
      final raw = await _preferences.getString(storageKey);
      if (raw == null || raw.isEmpty) return buildSeed();
      return PersistedState.decode(raw);
    } on Object catch (error) {
      if (kDebugMode) {
        debugPrint(
          'Kumusha Pay restored seeded demo data after a storage error.',
        );
        debugPrint('$error');
      }
      return buildSeed();
    }
  }

  @override
  Future<void> save(PersistedState state) async {
    await _preferences.setString(storageKey, state.encode());
  }

  @override
  Future<void> clear() async {
    await _preferences.remove(storageKey);
  }
}
