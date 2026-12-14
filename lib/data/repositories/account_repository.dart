import '../../core/models/demo_configuration.dart';
import '../../core/models/persisted_state.dart';
import '../../domain/ledger.dart';
import '../fixtures/seed_data.dart';
import 'app_state_store.dart';

abstract class AccountRepository {
  AccountSummary summary(PersistedState state, DateTime now);

  Future<void> refresh();

  Future<void> setBalanceHidden(bool hidden);

  Future<void> completeOnboarding();

  Future<void> replayOnboarding();

  Future<PersistedState> resetDemonstration({required DateTime now});
}

class AccountRepositoryImpl implements AccountRepository {
  AccountRepositoryImpl(this._store);

  final AppStateStore _store;

  @override
  AccountSummary summary(PersistedState state, DateTime now) {
    return AccountSummary.compute(state, now);
  }

  @override
  Future<void> refresh() async {
    await Future<void>.delayed(_store.current.demo.latency.duration);
  }

  @override
  Future<void> setBalanceHidden(bool hidden) async {
    await _store.commit(_store.current.copyWith(balanceHidden: hidden));
  }

  @override
  Future<void> completeOnboarding() async {
    await _store.commit(_store.current.copyWith(onboardingComplete: true));
  }

  @override
  Future<void> replayOnboarding() async {
    await _store.commit(_store.current.copyWith(onboardingComplete: false));
  }

  @override
  Future<PersistedState> resetDemonstration({required DateTime now}) async {
    final seeded = buildSeed(now: now, onboardingComplete: true);
    await _store.commit(seeded);
    return seeded;
  }
}
