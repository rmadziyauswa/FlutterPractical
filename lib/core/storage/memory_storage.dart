import '../models/persisted_state.dart';
import '../../data/fixtures/seed_data.dart';
import 'local_storage_service.dart';

/// In-memory persistence used by tests and as a fallback double.
class MemoryStorage implements LocalStorageService {
  MemoryStorage({this.raw});

  String? raw;

  @override
  Future<PersistedState> load() async {
    if (raw == null || raw!.isEmpty) return buildSeed();
    try {
      return PersistedState.decode(raw!);
    } on Object {
      return buildSeed();
    }
  }

  @override
  Future<void> save(PersistedState state) async {
    raw = state.encode();
  }

  @override
  Future<void> clear() async {
    raw = null;
  }
}
