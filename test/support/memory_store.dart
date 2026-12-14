import 'package:nova_pay/core/models/persisted_state.dart';
import 'package:nova_pay/data/repositories/app_state_store.dart';

class MemoryStore implements AppStateStore {
  MemoryStore(this.current);

  @override
  PersistedState current;

  int commits = 0;

  @override
  Future<void> commit(PersistedState next) async {
    current = next;
    commits += 1;
  }
}
