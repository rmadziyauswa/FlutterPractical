import 'dart:math';

import '../../core/models/demo_configuration.dart';
import '../../core/models/persisted_state.dart';
import '../../core/models/wallet_models.dart';
import '../../domain/wallet_eligibility.dart';

abstract class WalletProvisioningService {
  Future<WalletEligibilityDecision> checkEligibility(PersistedState state);

  Future<WalletProvisionResult> provision({
    required PersistedState state,
    required WalletProviderKind provider,
    required DateTime now,
  });
}

class MockWalletProvisioningService implements WalletProvisioningService {
  const MockWalletProvisioningService();

  @override
  Future<WalletEligibilityDecision> checkEligibility(
    PersistedState state,
  ) async {
    await Future<void>.delayed(state.demo.latency.duration);
    return WalletEligibility.evaluate(
      cardStatus: state.card.status,
      identityVerified: state.verification.isVerified,
      alreadyProvisioned: state.wallet != null,
      scenario: effectiveWalletScenario(state.demo),
    );
  }

  @override
  Future<WalletProvisionResult> provision({
    required PersistedState state,
    required WalletProviderKind provider,
    required DateTime now,
  }) async {
    await Future<void>.delayed(state.demo.latency.duration);
    if (state.wallet != null) {
      return WalletProvisionFailure(
        reason: WalletFailureReason.alreadyProvisioned,
        message: walletFailureMessage(WalletFailureReason.alreadyProvisioned),
      );
    }
    final scenario = effectiveWalletScenario(state.demo);
    final reason = provisionFailureFor(scenario);
    if (reason != null) {
      return WalletProvisionFailure(
        reason: reason,
        message: walletFailureMessage(reason),
      );
    }
    return WalletProvisionSuccess(
      WalletProvisioningRecord(
        id: 'demo-wallet-${state.card.last4}',
        provider: provider,
        provisionedAt: now,
        cardLast4: state.card.last4,
        fictionalReference: 'DEMO-WALLET-REF-${state.card.last4}',
        suspended: false,
      ),
    );
  }
}

WalletScenario effectiveWalletScenario(DemoConfiguration demo) {
  if (!demo.randomizeFailures) return demo.walletScenario;
  final values = WalletScenario.values;
  final index = Random(demo.seed + demo.failureAttempt).nextInt(values.length);
  return values[index];
}
