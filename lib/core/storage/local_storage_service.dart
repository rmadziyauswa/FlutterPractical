import '../models/persisted_state.dart';

abstract class LocalStorageService {
  Future<PersistedState> load();

  Future<void> save(PersistedState state);

  Future<void> clear();
}
