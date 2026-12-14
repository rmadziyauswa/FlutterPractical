import '../../core/models/app_notification.dart';
import '../../core/models/wallet_models.dart';
import '../../domain/wallet_eligibility.dart';
import '../mock_services/mock_wallet_provisioning_service.dart';
import 'app_state_store.dart';
import 'notification_factory.dart';

abstract class WalletRepository {
  Future<WalletEligibilityDecision> checkEligibility();

  Future<WalletProvisionResult> provision(WalletProviderKind provider);

  Future<void> remove();
}

class WalletRepositoryImpl implements WalletRepository {
  WalletRepositoryImpl(this._store, this._service, this._clock);

  final AppStateStore _store;
  final WalletProvisioningService _service;
  final DateTime Function() _clock;

  @override
  Future<WalletEligibilityDecision> checkEligibility() {
    return _service.checkEligibility(_store.current);
  }

  @override
  Future<WalletProvisionResult> provision(WalletProviderKind provider) async {
    final now = _clock();
    final current = _store.current;
    final decision = WalletEligibility.evaluate(
      cardStatus: current.card.status,
      identityVerified: current.verification.isVerified,
      alreadyProvisioned: current.wallet != null,
      scenario: effectiveWalletScenario(current.demo),
    );
    if (!decision.allowed) {
      return WalletProvisionFailure(
        reason: decision.reason,
        message: decision.message,
      );
    }
    final result = await _service.provision(
      state: current,
      provider: provider,
      now: now,
    );
    final latest = _store.current;
    if (result is WalletProvisionSuccess) {
      if (latest.wallet != null) {
        return const WalletProvisionFailure(
          reason: WalletFailureReason.alreadyProvisioned,
          message: 'This demo card is already linked in the simulated wallet.',
        );
      }
      final notification = maybeNotification(
        state: latest,
        now: now,
        type: AppNotificationType.walletAdded,
        title: 'Demo card added',
        body:
            'The virtual card ending ${result.record.cardLast4} was added to the simulated ${result.record.provider.walletName}. It was not added to a real wallet.',
        route: '/cards',
      );
      await _store.commit(
        latest.copyWith(
          wallet: result.record,
          demo: latest.demo.copyWith(
            failureAttempt: latest.demo.failureAttempt + 1,
          ),
          notifications: prependNotification(latest, notification),
        ),
      );
      return result;
    }
    await _store.commit(
      latest.copyWith(
        demo: latest.demo.copyWith(
          failureAttempt: latest.demo.failureAttempt + 1,
        ),
      ),
    );
    return result;
  }

  @override
  Future<void> remove() async {
    final current = _store.current;
    if (current.wallet == null) return;
    final now = _clock();
    final provider = current.wallet!.provider;
    final notification = maybeNotification(
      state: current,
      now: now,
      type: AppNotificationType.walletRemoved,
      title: 'Demo card removed',
      body:
          'The virtual card was removed from the simulated ${provider.walletName}.',
      route: '/cards',
    );
    await _store.commit(
      current.copyWith(
        clearWallet: true,
        notifications: prependNotification(current, notification),
      ),
    );
  }
}
