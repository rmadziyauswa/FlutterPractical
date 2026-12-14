import '../core/models/demo_configuration.dart';
import '../core/models/finance_models.dart';
import '../core/models/wallet_models.dart';

class WalletEligibility {
  const WalletEligibility._();

  static WalletEligibilityDecision evaluate({
    required CardStatus cardStatus,
    required bool identityVerified,
    required bool alreadyProvisioned,
    required WalletScenario scenario,
  }) {
    if (cardStatus == CardStatus.frozen) {
      return WalletEligibilityDecision.block(
        phase: WalletProvisioningPhase.failed,
        reason: WalletFailureReason.cardFrozen,
        message:
            'This demo card is frozen. Unfreeze it before adding it to the simulated wallet. No real wallet is involved.',
      );
    }
    if (!identityVerified) {
      return WalletEligibilityDecision.block(
        phase: WalletProvisioningPhase.verificationRequired,
        reason: WalletFailureReason.verificationRequired,
        message:
            'Complete the demo identity check before simulated wallet provisioning. This does not verify a real identity.',
      );
    }
    if (alreadyProvisioned || scenario == WalletScenario.alreadyProvisioned) {
      return WalletEligibilityDecision.block(
        phase: WalletProvisioningPhase.failed,
        reason: WalletFailureReason.alreadyProvisioned,
        message: alreadyProvisioned
            ? 'This demo card is already in the simulated wallet. Remove it before adding it again.'
            : 'The simulated issuer reports that this demo card is already in the wallet. No second record was created.',
      );
    }
    if (scenario == WalletScenario.unsupportedDevice) {
      return WalletEligibilityDecision.block(
        phase: WalletProvisioningPhase.failed,
        reason: WalletFailureReason.unsupportedDevice,
        message:
            'The simulated wallet is unavailable for this demonstration device. No operating-system wallet was opened.',
      );
    }
    if (scenario == WalletScenario.walletUnavailable) {
      return WalletEligibilityDecision.block(
        phase: WalletProvisioningPhase.failed,
        reason: WalletFailureReason.walletUnavailable,
        message:
            'The simulated wallet service is unavailable right now. Nothing was added to a real wallet.',
      );
    }
    return WalletEligibilityDecision.allow();
  }
}

WalletFailureReason? provisionFailureFor(WalletScenario scenario) {
  return switch (scenario) {
    WalletScenario.success => null,
    WalletScenario.issuerRejection => WalletFailureReason.issuerRejection,
    WalletScenario.walletUnavailable => WalletFailureReason.walletUnavailable,
    WalletScenario.timeout => WalletFailureReason.timeout,
    WalletScenario.unsupportedDevice => WalletFailureReason.unsupportedDevice,
    WalletScenario.cancellation => WalletFailureReason.cancelled,
    WalletScenario.alreadyProvisioned => WalletFailureReason.alreadyProvisioned,
  };
}

String walletFailureMessage(WalletFailureReason reason) {
  return switch (reason) {
    WalletFailureReason.none => 'The simulated wallet is ready.',
    WalletFailureReason.issuerRejection =>
      'The simulated issuer declined this demo card. No payment credential was created.',
    WalletFailureReason.walletUnavailable =>
      'The simulated wallet service did not respond. Nothing was added to a real wallet.',
    WalletFailureReason.timeout =>
      'The simulated wallet timed out. You can try the demonstration again.',
    WalletFailureReason.unsupportedDevice =>
      'This demonstration device is marked as unsupported for the simulated wallet.',
    WalletFailureReason.cardFrozen =>
      'Wallet provisioning is unavailable while the demo card is frozen.',
    WalletFailureReason.verificationRequired =>
      'Demo identity verification is required before simulated provisioning.',
    WalletFailureReason.alreadyProvisioned =>
      'This demo card is already linked in the simulated wallet.',
    WalletFailureReason.cancelled =>
      'Simulated provisioning was cancelled. No card was added.',
    WalletFailureReason.unexpected =>
      'The simulated wallet could not finish setup. Please try again.',
  };
}
