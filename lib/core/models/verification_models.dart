enum VerificationStatus {
  notStarted,
  consentRequired,
  documentSelection,
  documentCapture,
  documentReview,
  livenessPreparation,
  livenessInProgress,
  processing,
  pendingReview,
  verified,
  failed,
  cancelled,
}

enum DocumentType { passport, nationalId, driversLicence }

extension DocumentTypeInfo on DocumentType {
  String get label => switch (this) {
    DocumentType.passport => 'Passport',
    DocumentType.nationalId => 'National identity card',
    DocumentType.driversLicence => "Driver's licence",
  };

  String get description => switch (this) {
    DocumentType.passport =>
      'One photo page. A single sample capture is enough.',
    DocumentType.nationalId =>
      'Front and back of a sample national identity card.',
    DocumentType.driversLicence =>
      'Front and back of a sample driver\'s licence.',
  };

  bool get capturesBack => this != DocumentType.passport;

  String get maskedIdentifier => switch (this) {
    DocumentType.passport => 'P•••••4821',
    DocumentType.nationalId => 'ID••••1934',
    DocumentType.driversLicence => 'DL••••7750',
  };

  /// Width / height of the on-screen capture frame.
  double get frameAspect => switch (this) {
    DocumentType.passport => 1.38,
    DocumentType.nationalId => 1.586,
    DocumentType.driversLicence => 1.586,
  };
}

enum VerificationFailureReason {
  none,
  documentQuality,
  facialChallengeIncomplete,
  informationMismatch,
  serviceUnavailable,
}

const issuingCountries = [
  'United States',
  'United Kingdom',
  'Canada',
  'Germany',
  'France',
  'Australia',
  'Japan',
];

class VerificationSession {
  const VerificationSession({
    required this.status,
    required this.documentType,
    required this.issuingCountry,
    required this.usedSampleDocument,
    required this.frontCaptured,
    required this.backCaptured,
    required this.livenessCompleted,
    required this.livenessSimulated,
    required this.verifiedAt,
    required this.pendingReviewUntil,
    required this.reference,
    required this.failureReason,
    required this.resumeWalletAfter,
  });

  final VerificationStatus status;
  final DocumentType? documentType;
  final String? issuingCountry;
  final bool usedSampleDocument;
  final bool frontCaptured;
  final bool backCaptured;
  final bool livenessCompleted;
  final bool livenessSimulated;
  final DateTime? verifiedAt;
  final DateTime? pendingReviewUntil;
  final String? reference;
  final VerificationFailureReason failureReason;
  final bool resumeWalletAfter;

  bool get isVerified => status == VerificationStatus.verified;

  bool get isInProgress => switch (status) {
    VerificationStatus.notStarted ||
    VerificationStatus.verified ||
    VerificationStatus.failed ||
    VerificationStatus.cancelled ||
    VerificationStatus.pendingReview => false,
    _ => true,
  };

  String get statusLabel => switch (status) {
    VerificationStatus.notStarted ||
    VerificationStatus.cancelled => 'Not started',
    VerificationStatus.pendingReview => 'Pending review',
    VerificationStatus.verified => 'Verified (Demo)',
    VerificationStatus.failed => switch (failureReason) {
      VerificationFailureReason.documentQuality ||
      VerificationFailureReason.informationMismatch => 'Action required',
      _ => 'Unsuccessful',
    },
    _ => 'In progress',
  };

  static const empty = VerificationSession(
    status: VerificationStatus.notStarted,
    documentType: null,
    issuingCountry: null,
    usedSampleDocument: false,
    frontCaptured: false,
    backCaptured: false,
    livenessCompleted: false,
    livenessSimulated: false,
    verifiedAt: null,
    pendingReviewUntil: null,
    reference: null,
    failureReason: VerificationFailureReason.none,
    resumeWalletAfter: false,
  );

  VerificationSession copyWith({
    VerificationStatus? status,
    DocumentType? documentType,
    String? issuingCountry,
    bool? usedSampleDocument,
    bool? frontCaptured,
    bool? backCaptured,
    bool? livenessCompleted,
    bool? livenessSimulated,
    DateTime? verifiedAt,
    DateTime? pendingReviewUntil,
    String? reference,
    VerificationFailureReason? failureReason,
    bool? resumeWalletAfter,
    bool clearDocument = false,
    bool clearVerifiedAt = false,
    bool clearPending = false,
    bool clearReference = false,
  }) {
    return VerificationSession(
      status: status ?? this.status,
      documentType: clearDocument ? null : (documentType ?? this.documentType),
      issuingCountry: clearDocument
          ? null
          : (issuingCountry ?? this.issuingCountry),
      usedSampleDocument: usedSampleDocument ?? this.usedSampleDocument,
      frontCaptured: frontCaptured ?? this.frontCaptured,
      backCaptured: backCaptured ?? this.backCaptured,
      livenessCompleted: livenessCompleted ?? this.livenessCompleted,
      livenessSimulated: livenessSimulated ?? this.livenessSimulated,
      verifiedAt: clearVerifiedAt ? null : (verifiedAt ?? this.verifiedAt),
      pendingReviewUntil: clearPending
          ? null
          : (pendingReviewUntil ?? this.pendingReviewUntil),
      reference: clearReference ? null : (reference ?? this.reference),
      failureReason: failureReason ?? this.failureReason,
      resumeWalletAfter: resumeWalletAfter ?? this.resumeWalletAfter,
    );
  }

  Map<String, Object?> toJson() => {
    'status': status.name,
    'documentType': documentType?.name,
    'issuingCountry': issuingCountry,
    'usedSampleDocument': usedSampleDocument,
    'frontCaptured': frontCaptured,
    'backCaptured': backCaptured,
    'livenessCompleted': livenessCompleted,
    'livenessSimulated': livenessSimulated,
    'verifiedAt': verifiedAt?.toIso8601String(),
    'pendingReviewUntil': pendingReviewUntil?.toIso8601String(),
    'reference': reference,
    'failureReason': failureReason.name,
    'resumeWalletAfter': resumeWalletAfter,
  };

  factory VerificationSession.fromJson(Map<String, Object?> json) {
    final documentName = json['documentType'] as String?;
    return VerificationSession(
      status: VerificationStatus.values.byName(json['status']! as String),
      documentType: documentName == null
          ? null
          : DocumentType.values.byName(documentName),
      issuingCountry: json['issuingCountry'] as String?,
      usedSampleDocument: json['usedSampleDocument']! as bool,
      frontCaptured: json['frontCaptured']! as bool,
      backCaptured: json['backCaptured']! as bool,
      livenessCompleted: json['livenessCompleted']! as bool,
      livenessSimulated: json['livenessSimulated']! as bool,
      verifiedAt: _optionalDate(json['verifiedAt']),
      pendingReviewUntil: _optionalDate(json['pendingReviewUntil']),
      reference: json['reference'] as String?,
      failureReason: VerificationFailureReason.values.byName(
        json['failureReason']! as String,
      ),
      resumeWalletAfter: json['resumeWalletAfter']! as bool,
    );
  }
}

DateTime? _optionalDate(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.parse(value);
}

/// Sample identity shown on the review step. It is not read from a camera image.
class SampleIdentity {
  const SampleIdentity._();

  static const String fullName = 'Alex Morgan';
  static const int birthYear = 1994;
  static const int birthMonth = 5;
  static const int birthDay = 14;

  static DateTime get dateOfBirth => DateTime(birthYear, birthMonth, birthDay);
}
