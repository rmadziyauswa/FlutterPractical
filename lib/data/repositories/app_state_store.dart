import '../../core/models/persisted_state.dart';

/// Single source of truth for demonstration state shared across features.
abstract class AppStateStore {
  PersistedState get current;

  Future<void> commit(PersistedState next);
}
