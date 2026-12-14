import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/services/liveness_service.dart';
import '../data/mock_services/mock_identity_verification_service.dart';
import '../data/mock_services/mock_wallet_provisioning_service.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/card_repository.dart';
import '../data/repositories/notification_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/transaction_repository.dart';
import '../data/repositories/verification_repository.dart';
import '../data/repositories/wallet_repository.dart';
import 'app_controller.dart';

final initialLocationProvider = Provider<String>((ref) => '/splash');

final splashDurationProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 1100),
);

final walletProvisioningServiceProvider = Provider<WalletProvisioningService>(
  (ref) => const MockWalletProvisioningService(),
);

final identityVerificationServiceProvider =
    Provider<IdentityVerificationService>(
      (ref) => const MockIdentityVerificationService(),
    );

final simulatedLivenessServiceProvider = Provider<LivenessService>(
  (ref) => const SimulatedLivenessService(),
);

final cameraLivenessServiceProvider = Provider<LivenessService>(
  (ref) => const CameraLivenessService(),
);

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  return AccountRepositoryImpl(ref.watch(appControllerProvider.notifier));
});

final cardRepositoryProvider = Provider<CardRepository>((ref) {
  return CardRepositoryImpl(
    ref.watch(appControllerProvider.notifier),
    ref.watch(clockProvider),
  );
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepositoryImpl(ref.watch(appControllerProvider.notifier));
});

final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  return WalletRepositoryImpl(
    ref.watch(appControllerProvider.notifier),
    ref.watch(walletProvisioningServiceProvider),
    ref.watch(clockProvider),
  );
});

final verificationRepositoryProvider = Provider<VerificationRepository>((ref) {
  return VerificationRepositoryImpl(
    ref.watch(appControllerProvider.notifier),
    ref.watch(identityVerificationServiceProvider),
    ref.watch(clockProvider),
  );
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepositoryImpl(ref.watch(appControllerProvider.notifier));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepositoryImpl(ref.watch(appControllerProvider.notifier));
});
