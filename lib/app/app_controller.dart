import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/persisted_state.dart';
import '../core/storage/local_storage_service.dart';
import '../data/repositories/app_state_store.dart';

class AppController extends Notifier<PersistedState> implements AppStateStore {
  @override
  PersistedState build() => ref.watch(initialStateProvider);

  @override
  PersistedState get current => state;

  @override
  Future<void> commit(PersistedState next) async {
    state = next;
    if (!ref.mounted) return;
    await ref.read(storageProvider).save(next);
  }
}

final appControllerProvider = NotifierProvider<AppController, PersistedState>(
  AppController.new,
);

final storageProvider = Provider<LocalStorageService>((ref) {
  throw StateError('storageProvider must be overridden at startup.');
});

final initialStateProvider = Provider<PersistedState>((ref) {
  throw StateError('initialStateProvider must be overridden at startup.');
});

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
