import 'package:flutter/widgets.dart';

import '../core/models/demo_configuration.dart';
import '../core/models/wallet_models.dart';

WalletProviderKind resolveWalletProvider(
  WalletPreviewOverride override,
  TargetPlatform platform,
) {
  return switch (override) {
    WalletPreviewOverride.apple => WalletProviderKind.applePay,
    WalletPreviewOverride.google => WalletProviderKind.googlePay,
    WalletPreviewOverride.automatic => switch (platform) {
      TargetPlatform.iOS => WalletProviderKind.applePay,
      TargetPlatform.android => WalletProviderKind.googlePay,
      _ => WalletProviderKind.applePay,
    },
  };
}

String demoDeviceLabel(TargetPlatform platform) {
  final system = switch (platform) {
    TargetPlatform.iOS => 'iOS',
    TargetPlatform.android => 'Android',
    _ => 'Preview',
  };
  return 'Kumusha Pay demo device · $system';
}
