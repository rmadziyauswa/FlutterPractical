import '../core/errors/app_exception.dart';
import '../core/models/demo_configuration.dart';
import '../core/models/verification_models.dart';

sealed class VerificationEvent {
  const VerificationEvent();
}

class StartVerification extends VerificationEvent {
  const StartVerification({required this.resumeWallet});

  final bool resumeWallet;
}

class SelectDocument extends VerificationEvent {
  const SelectDocument({required this.type, required this.country});

  final DocumentType type;
  final String country;
}

class DocumentCaptured extends VerificationEvent {
  const DocumentCaptured({
    required this.usedSample,
    required this.includesBack,
    required this.rejected,
  });

  final bool usedSample;
  final bool includesBack;
  final bool rejected;
}

class ConfirmReview extends VerificationEvent {
  const ConfirmReview({required this.mismatch});

  final bool mismatch;
}

class RetakeDocument extends VerificationEvent {
  const RetakeDocument();
}

class BeginLiveness extends VerificationEvent {
  const BeginLiveness();
}

class ConsentGranted extends VerificationEvent {
  const ConsentGranted();
}

class LivenessFinished extends VerificationEvent {
  const LivenessFinished({required this.simulated, required this.succeeded});

  final bool simulated;
  final bool succeeded;
}

class ProcessingFinished extends VerificationEvent {
  const ProcessingFinished({required this.scenario, required this.now});

  final VerificationScenario scenario;
  final DateTime now;
}

class CheckReview extends VerificationEvent {
  const CheckReview(this.now);

  final DateTime now;
}

class CancelVerification extends VerificationEvent {
  const CancelVerification();
}

class RetryVerification extends VerificationEvent {
  const RetryVerification();
}

class ResetVerification extends VerificationEvent {
  const ResetVerification();
}

class VerificationMachine {
  const VerificationMachine._();

  static VerificationSession reduce(
    VerificationSession current,
    VerificationEvent event,
  ) {
    if (event is CancelVerification) {
      if (current.status == VerificationStatus.verified) {
        throw const InvalidTransitionException(
          'Verified demonstration status cannot be cancelled.',
        );
      }
      return current.copyWith(status: VerificationStatus.cancelled);
    }
    if (event is ResetVerification) return VerificationSession.empty;
    if (event is StartVerification) return _start(current, event);
    if (event is SelectDocument) return _select(current, event);
    if (event is DocumentCaptured) return _captured(current, event);
    if (event is ConfirmReview) return _review(current, event);
    if (event is RetakeDocument) return _retake(current);
    if (event is BeginLiveness) return _beginLiveness(current);
    if (event is ConsentGranted) return _consent(current);
    if (event is LivenessFinished) return _liveness(current, event);
    if (event is ProcessingFinished) return _processing(current, event);
    if (event is CheckReview) return _check(current, event);
    if (event is RetryVerification) return _retry(current);
    throw const InvalidTransitionException(
      'That verification step is not available.',
    );
  }

  static VerificationSession _start(
    VerificationSession current,
    StartVerification event,
  ) {
    const allowed = {
      VerificationStatus.notStarted,
      VerificationStatus.failed,
      VerificationStatus.cancelled,
    };
    if (!allowed.contains(current.status)) {
      throw const InvalidTransitionException(
        'Verification is already in progress.',
      );
    }
    return VerificationSession.empty.copyWith(
      status: VerificationStatus.documentSelection,
      resumeWalletAfter: event.resumeWallet,
    );
  }

  static VerificationSession _select(
    VerificationSession current,
    SelectDocument event,
  ) {
    _expect(current, VerificationStatus.documentSelection);
    return current.copyWith(
      status: VerificationStatus.documentCapture,
      documentType: event.type,
      issuingCountry: event.country,
      frontCaptured: false,
      backCaptured: false,
      usedSampleDocument: false,
      failureReason: VerificationFailureReason.none,
    );
  }

  static VerificationSession _captured(
    VerificationSession current,
    DocumentCaptured event,
  ) {
    _expect(current, VerificationStatus.documentCapture);
    if (event.rejected) {
      return current.copyWith(
        status: VerificationStatus.failed,
        usedSampleDocument: event.usedSample,
        frontCaptured: true,
        backCaptured: event.includesBack,
        failureReason: VerificationFailureReason.documentQuality,
      );
    }
    return current.copyWith(
      status: VerificationStatus.documentReview,
      usedSampleDocument: event.usedSample,
      frontCaptured: true,
      backCaptured: event.includesBack,
      failureReason: VerificationFailureReason.none,
    );
  }

  static VerificationSession _review(
    VerificationSession current,
    ConfirmReview event,
  ) {
    _expect(current, VerificationStatus.documentReview);
    if (event.mismatch) {
      return current.copyWith(
        status: VerificationStatus.failed,
        failureReason: VerificationFailureReason.informationMismatch,
      );
    }
    return current.copyWith(
      status: VerificationStatus.livenessPreparation,
      failureReason: VerificationFailureReason.none,
    );
  }

  static VerificationSession _retake(VerificationSession current) {
    _expect(current, VerificationStatus.documentReview);
    return current.copyWith(
      status: VerificationStatus.documentCapture,
      frontCaptured: false,
      backCaptured: false,
    );
  }

  static VerificationSession _beginLiveness(VerificationSession current) {
    _expect(current, VerificationStatus.livenessPreparation);
    return current.copyWith(status: VerificationStatus.consentRequired);
  }

  static VerificationSession _consent(VerificationSession current) {
    _expect(current, VerificationStatus.consentRequired);
    return current.copyWith(status: VerificationStatus.livenessInProgress);
  }

  static VerificationSession _liveness(
    VerificationSession current,
    LivenessFinished event,
  ) {
    _expect(current, VerificationStatus.livenessInProgress);
    if (!event.succeeded) {
      return current.copyWith(
        status: VerificationStatus.failed,
        livenessCompleted: false,
        livenessSimulated: event.simulated,
        failureReason: VerificationFailureReason.facialChallengeIncomplete,
      );
    }
    return current.copyWith(
      status: VerificationStatus.processing,
      livenessCompleted: true,
      livenessSimulated: event.simulated,
      failureReason: VerificationFailureReason.none,
    );
  }

  static VerificationSession _processing(
    VerificationSession current,
    ProcessingFinished event,
  ) {
    _expect(current, VerificationStatus.processing);
    final reference = 'KUMUSHA-KYC-DEMO-48291';
    return switch (event.scenario) {
      VerificationScenario.pendingReview => current.copyWith(
        status: VerificationStatus.pendingReview,
        pendingReviewUntil: event.now.add(const Duration(seconds: 15)),
        reference: reference,
        failureReason: VerificationFailureReason.none,
      ),
      VerificationScenario.facialChallengeFailure => current.copyWith(
        status: VerificationStatus.failed,
        failureReason: VerificationFailureReason.facialChallengeIncomplete,
        clearReference: true,
      ),
      VerificationScenario.serviceUnavailable => current.copyWith(
        status: VerificationStatus.failed,
        failureReason: VerificationFailureReason.serviceUnavailable,
      ),
      VerificationScenario.documentRejected => current.copyWith(
        status: VerificationStatus.failed,
        failureReason: VerificationFailureReason.documentQuality,
      ),
      VerificationScenario.informationMismatch => current.copyWith(
        status: VerificationStatus.failed,
        failureReason: VerificationFailureReason.informationMismatch,
      ),
      VerificationScenario.success => current.copyWith(
        status: VerificationStatus.verified,
        verifiedAt: event.now,
        reference: reference,
        failureReason: VerificationFailureReason.none,
        clearPending: true,
      ),
    };
  }

  static VerificationSession _check(
    VerificationSession current,
    CheckReview event,
  ) {
    _expect(current, VerificationStatus.pendingReview);
    final deadline = current.pendingReviewUntil;
    if (deadline != null && !event.now.isBefore(deadline)) {
      return current.copyWith(
        status: VerificationStatus.verified,
        verifiedAt: event.now,
        clearPending: true,
        reference: current.reference ?? 'KUMUSHA-KYC-DEMO-48291',
      );
    }
    return current;
  }

  static VerificationSession _retry(VerificationSession current) {
    if (current.status != VerificationStatus.failed) {
      throw const InvalidTransitionException(
        'There is no unsuccessful verification to retry.',
      );
    }
    return switch (current.failureReason) {
      VerificationFailureReason.documentQuality ||
      VerificationFailureReason.informationMismatch => current.copyWith(
        status: VerificationStatus.documentCapture,
        failureReason: VerificationFailureReason.none,
        frontCaptured: false,
        backCaptured: false,
      ),
      VerificationFailureReason.facialChallengeIncomplete => current.copyWith(
        status: VerificationStatus.livenessPreparation,
        failureReason: VerificationFailureReason.none,
        livenessCompleted: false,
      ),
      VerificationFailureReason.serviceUnavailable => current.copyWith(
        status: VerificationStatus.processing,
        failureReason: VerificationFailureReason.none,
      ),
      VerificationFailureReason.none => current.copyWith(
        status: VerificationStatus.documentSelection,
        failureReason: VerificationFailureReason.none,
      ),
    };
  }

  static void _expect(VerificationSession current, VerificationStatus status) {
    if (current.status != status) {
      throw InvalidTransitionException(
        'This verification step is not available from ${current.status.name}.',
      );
    }
  }
}
