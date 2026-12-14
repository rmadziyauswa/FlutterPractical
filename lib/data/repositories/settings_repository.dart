import '../../core/models/demo_configuration.dart';
import '../../core/models/persisted_state.dart';
import 'app_state_store.dart';

abstract class SettingsRepository {
  Future<void> setTheme(NovaThemePreference preference);

  Future<void> updateDemo(DemoConfiguration demo);
}

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._store);

  final AppStateStore _store;

  @override
  Future<void> setTheme(NovaThemePreference preference) async {
    await _store.commit(_store.current.copyWith(themePreference: preference));
  }

  @override
  Future<void> updateDemo(DemoConfiguration demo) async {
    await _store.commit(_store.current.copyWith(demo: demo));
  }
}
