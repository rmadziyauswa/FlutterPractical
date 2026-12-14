enum WalletProviderKind { applePay, googlePay }

extension WalletProviderKindLabel on WalletProviderKind {
  String get shortName => switch (this) {
    WalletProviderKind.applePay => 'Apple Pay',
    WalletProviderKind.googlePay => 'Google Pay',
  };

  String get walletName => switch (this) {
    WalletProviderKind.applePay => 'Apple Wallet',
    WalletProviderKind.googlePay => 'Google Wallet',
  };

  String get addLabel => switch (this) {
    WalletProviderKind.applePay => 'Add your card to Apple Wallet (Demo)',
    WalletProviderKind.googlePay => 'Add your card to Google Wallet (Demo)',
  };
}

/// Persisted phases of simulated issuer provisioning.
enum WalletProvisioningPhase {
  notProvisioned,
  checkingEligibility,
  verificationRequired,
  reviewingCard,
  awaitingConsent,
  provisioning,
  provisioned,
  failed,
  cancelled,
}

enum WalletFailureReason {
  none,
  issuerRejection,
  walletUnavailable,
  timeout,
  unsupportedDevice,
  cardFrozen,
  verificationRequired,
  alreadyProvisioned,
  cancelled,
  unexpected,
}

class WalletProvisioningRecord {
  const WalletProvisioningRecord({
    required this.id,
    required this.provider,
    required this.provisionedAt,
    required this.cardLast4,
    required this.fictionalReference,
    required this.suspended,
  });

  final String id;
  final WalletProviderKind provider;
  final DateTime provisionedAt;
  final String cardLast4;

  /// Clearly fictional reference. This is not a payment token.
  final String fictionalReference;
  final bool suspended;

  WalletProvisioningRecord copyWith({
    String? id,
    WalletProviderKind? provider,
    DateTime? provisionedAt,
    String? cardLast4,
    String? fictionalReference,
    bool? suspended,
  }) {
    return WalletProvisioningRecord(
      id: id ?? this.id,
      provider: provider ?? this.provider,
      provisionedAt: provisionedAt ?? this.provisionedAt,
      cardLast4: cardLast4 ?? this.cardLast4,
      fictionalReference: fictionalReference ?? this.fictionalReference,
      suspended: suspended ?? this.suspended,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'provider': provider.name,
    'provisionedAt': provisionedAt.toIso8601String(),
    'cardLast4': cardLast4,
    'fictionalReference': fictionalReference,
    'suspended': suspended,
  };

  factory WalletProvisioningRecord.fromJson(Map<String, Object?> json) {
    return WalletProvisioningRecord(
      id: json['id']! as String,
      provider: WalletProviderKind.values.byName(json['provider']! as String),
      provisionedAt: DateTime.parse(json['provisionedAt']! as String),
      cardLast4: json['cardLast4']! as String,
      fictionalReference: json['fictionalReference']! as String,
      suspended: json['suspended']! as bool,
    );
  }
}

class WalletEligibilityDecision {
  const WalletEligibilityDecision._({
    required this.allowed,
    required this.phase,
    required this.reason,
    required this.message,
  });

  final bool allowed;
  final WalletProvisioningPhase phase;
  final WalletFailureReason reason;
  final String message;

  factory WalletEligibilityDecision.allow() {
    return const WalletEligibilityDecision._(
      allowed: true,
      phase: WalletProvisioningPhase.reviewingCard,
      reason: WalletFailureReason.none,
      message: 'This demo card can be added to the simulated wallet.',
    );
  }

  factory WalletEligibilityDecision.block({
    required WalletProvisioningPhase phase,
    required WalletFailureReason reason,
    required String message,
  }) {
    return WalletEligibilityDecision._(
      allowed: false,
      phase: phase,
      reason: reason,
      message: message,
    );
  }
}

sealed class WalletProvisionResult {
  const WalletProvisionResult();
}

class WalletProvisionSuccess extends WalletProvisionResult {
  const WalletProvisionSuccess(this.record);

  final WalletProvisioningRecord record;
}

class WalletProvisionFailure extends WalletProvisionResult {
  const WalletProvisionFailure({required this.reason, required this.message});

  final WalletFailureReason reason;
  final String message;
}
