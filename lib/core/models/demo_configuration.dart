enum WalletScenario {
  success,
  issuerRejection,
  walletUnavailable,
  timeout,
  unsupportedDevice,
  cancellation,
  alreadyProvisioned,
}

enum VerificationScenario {
  success,
  documentRejected,
  facialChallengeFailure,
  pendingReview,
  informationMismatch,
  serviceUnavailable,
}

enum CameraScenario {
  realCamera,
  simulatedCamera,
  noFace,
  multipleFaces,
  challengeTimeout,
  cameraUnavailable,
  permissionDenied,
}

enum WalletPreviewOverride { automatic, apple, google }

enum MockLatency { short, standard, extended }

extension MockLatencyDuration on MockLatency {
  Duration get duration => switch (this) {
    MockLatency.short => const Duration(milliseconds: 280),
    MockLatency.standard => const Duration(milliseconds: 650),
    MockLatency.extended => const Duration(milliseconds: 1300),
  };

  Duration get step => switch (this) {
    MockLatency.short => const Duration(milliseconds: 70),
    MockLatency.standard => const Duration(milliseconds: 420),
    MockLatency.extended => const Duration(milliseconds: 760),
  };

  String get label => switch (this) {
    MockLatency.short => 'Short',
    MockLatency.standard => 'Standard',
    MockLatency.extended => 'Extended',
  };
}

class DemoConfiguration {
  const DemoConfiguration({
    required this.walletScenario,
    required this.verificationScenario,
    required this.cameraScenario,
    required this.walletPreview,
    required this.latency,
    required this.hideTransactions,
    required this.seed,
    required this.randomizeFailures,
    required this.invertHeadTurn,
    required this.failureAttempt,
  });

  final WalletScenario walletScenario;
  final VerificationScenario verificationScenario;
  final CameraScenario cameraScenario;
  final WalletPreviewOverride walletPreview;
  final MockLatency latency;
  final bool hideTransactions;
  final int seed;
  final bool randomizeFailures;
  final bool invertHeadTurn;
  final int failureAttempt;

  static const standard = DemoConfiguration(
    walletScenario: WalletScenario.success,
    verificationScenario: VerificationScenario.success,
    cameraScenario: CameraScenario.realCamera,
    walletPreview: WalletPreviewOverride.automatic,
    latency: MockLatency.standard,
    hideTransactions: false,
    seed: 4829,
    randomizeFailures: false,
    invertHeadTurn: false,
    failureAttempt: 0,
  );

  DemoConfiguration copyWith({
    WalletScenario? walletScenario,
    VerificationScenario? verificationScenario,
    CameraScenario? cameraScenario,
    WalletPreviewOverride? walletPreview,
    MockLatency? latency,
    bool? hideTransactions,
    int? seed,
    bool? randomizeFailures,
    bool? invertHeadTurn,
    int? failureAttempt,
  }) {
    return DemoConfiguration(
      walletScenario: walletScenario ?? this.walletScenario,
      verificationScenario: verificationScenario ?? this.verificationScenario,
      cameraScenario: cameraScenario ?? this.cameraScenario,
      walletPreview: walletPreview ?? this.walletPreview,
      latency: latency ?? this.latency,
      hideTransactions: hideTransactions ?? this.hideTransactions,
      seed: seed ?? this.seed,
      randomizeFailures: randomizeFailures ?? this.randomizeFailures,
      invertHeadTurn: invertHeadTurn ?? this.invertHeadTurn,
      failureAttempt: failureAttempt ?? this.failureAttempt,
    );
  }

  Map<String, Object?> toJson() => {
    'walletScenario': walletScenario.name,
    'verificationScenario': verificationScenario.name,
    'cameraScenario': cameraScenario.name,
    'walletPreview': walletPreview.name,
    'latency': latency.name,
    'hideTransactions': hideTransactions,
    'seed': seed,
    'randomizeFailures': randomizeFailures,
    'invertHeadTurn': invertHeadTurn,
    'failureAttempt': failureAttempt,
  };

  factory DemoConfiguration.fromJson(Map<String, Object?> json) {
    return DemoConfiguration(
      walletScenario: WalletScenario.values.byName(
        json['walletScenario']! as String,
      ),
      verificationScenario: VerificationScenario.values.byName(
        json['verificationScenario']! as String,
      ),
      cameraScenario: CameraScenario.values.byName(
        json['cameraScenario']! as String,
      ),
      walletPreview: WalletPreviewOverride.values.byName(
        json['walletPreview']! as String,
      ),
      latency: MockLatency.values.byName(json['latency']! as String),
      hideTransactions: json['hideTransactions']! as bool,
      seed: (json['seed']! as num).toInt(),
      randomizeFailures: json['randomizeFailures']! as bool,
      invertHeadTurn: json['invertHeadTurn']! as bool,
      failureAttempt: (json['failureAttempt']! as num).toInt(),
    );
  }
}
