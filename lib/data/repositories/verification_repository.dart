import '../../core/models/app_notification.dart';
import '../../core/models/demo_configuration.dart';
import '../../core/models/persisted_state.dart';
import '../../core/models/verification_models.dart';
import '../../domain/verification_machine.dart';
import '../mock_services/mock_identity_verification_service.dart';
import 'app_state_store.dart';
import 'notification_factory.dart';

abstract class VerificationRepository {
  Future<void> start({required bool resumeWallet});

  Future<void> selectDocument({
    required DocumentType type,
    required String country,
  });

  Future<DocumentAnalysisResult> submitDocument({required bool usedSample});

  Future<void> confirmReview();

  Future<void> retakeDocument();

  Future<void> beginLiveness();

  Future<void> grantConsent();

  Future<void> finishLiveness({
    required bool simulated,
    required bool succeeded,
  });

  Future<void> runProcessing();

  Future<bool> checkPendingReview();

  Future<void> resolvePendingNow();

  Future<void> cancel();

  Future<void> retry();

  Future<void> reset();
}

class VerificationRepositoryImpl implements VerificationRepository {
  VerificationRepositoryImpl(this._store, this._documents, this._clock);

  final AppStateStore _store;
  final IdentityVerificationService _documents;
  final DateTime Function() _clock;

  @override
  Future<void> start({required bool resumeWallet}) async {
    final current = _store.current;
    final next = VerificationMachine.reduce(
      current.verification,
      StartVerification(resumeWallet: resumeWallet),
    );
    final now = _clock();
    final notification = maybeNotification(
      state: current,
      now: now,
      type: AppNotificationType.verificationStarted,
      title: 'Identity verification started',
      body:
          'The demonstration identity check has started. No real identity document is required.',
      route: '/verify',
    );
    await _store.commit(
      current.copyWith(
        verification: next,
        notifications: prependNotification(current, notification),
      ),
    );
  }

  @override
  Future<void> selectDocument({
    required DocumentType type,
    required String country,
  }) async {
    await _apply(SelectDocument(type: type, country: country));
  }

  @override
  Future<DocumentAnalysisResult> submitDocument({
    required bool usedSample,
  }) async {
    final current = _store.current;
    final scenario = effectiveVerificationScenario(current.demo);
    final analysis = await _documents.analyzeDocument(
      scenario: scenario,
      latency: current.demo.latency.duration,
      usedSample: usedSample,
    );
    if (_store.current.verification.status !=
        VerificationStatus.documentCapture) {
      return analysis;
    }
    final type = _store.current.verification.documentType;
    await _apply(
      DocumentCaptured(
        usedSample: usedSample,
        includesBack: type?.capturesBack ?? false,
        rejected: !analysis.accepted,
      ),
    );
    return analysis;
  }

  @override
  Future<void> confirmReview() async {
    final scenario = effectiveVerificationScenario(_store.current.demo);
    await _apply(
      ConfirmReview(
        mismatch: scenario == VerificationScenario.informationMismatch,
      ),
    );
  }

  @override
  Future<void> retakeDocument() => _apply(const RetakeDocument());

  @override
  Future<void> beginLiveness() => _apply(const BeginLiveness());

  @override
  Future<void> grantConsent() => _apply(const ConsentGranted());

  @override
  Future<void> finishLiveness({
    required bool simulated,
    required bool succeeded,
  }) {
    return _apply(LivenessFinished(simulated: simulated, succeeded: succeeded));
  }

  @override
  Future<void> runProcessing() async {
    final current = _store.current;
    await Future<void>.delayed(current.demo.latency.step);
    if (_store.current.verification.status != VerificationStatus.processing) {
      return;
    }
    final scenario = effectiveVerificationScenario(_store.current.demo);
    final now = _clock();
    final next = VerificationMachine.reduce(
      _store.current.verification,
      ProcessingFinished(scenario: scenario, now: now),
    );
    await _commitVerification(next, now);
  }

  @override
  Future<bool> checkPendingReview() async {
    final now = _clock();
    final before = _store.current.verification.status;
    final next = VerificationMachine.reduce(
      _store.current.verification,
      CheckReview(now),
    );
    if (next.status != before) {
      await _commitVerification(next, now);
    }
    return next.status == VerificationStatus.verified;
  }

  @override
  Future<void> resolvePendingNow() async {
    final current = _store.current;
    if (current.verification.status != VerificationStatus.pendingReview) {
      return;
    }
    await _store.commit(
      current.copyWith(
        verification: current.verification.copyWith(
          pendingReviewUntil: DateTime.fromMillisecondsSinceEpoch(0),
        ),
      ),
    );
  }

  @override
  Future<void> cancel() => _apply(const CancelVerification());

  @override
  Future<void> retry() async {
    final current = _store.current;
    final next = VerificationMachine.reduce(
      current.verification,
      const RetryVerification(),
    );
    await _store.commit(current.copyWith(verification: next));
    if (next.status == VerificationStatus.processing) {
      await runProcessing();
    }
  }

  @override
  Future<void> reset() => _apply(const ResetVerification());

  Future<void> _apply(VerificationEvent event) async {
    final current = _store.current;
    final next = VerificationMachine.reduce(current.verification, event);
    await _commitVerification(next, _clock());
  }

  Future<void> _commitVerification(
    VerificationSession next,
    DateTime now,
  ) async {
    final current = _store.current;
    final notification = _notificationFor(current, next, now);
    await _store.commit(
      current.copyWith(
        verification: next,
        notifications: prependNotification(current, notification),
      ),
    );
  }

  AppNotification? _notificationFor(
    PersistedState current,
    VerificationSession next,
    DateTime now,
  ) {
    if (current.verification.status == next.status) return null;
    if (next.status == VerificationStatus.verified) {
      return maybeNotification(
        state: current,
        now: now,
        type: AppNotificationType.verificationCompleted,
        title: 'Identity verified (Demo)',
        body:
            'The demonstration identity check is complete. This is not a regulated verification.',
        route: '/verify',
      );
    }
    if (next.status == VerificationStatus.pendingReview) {
      return maybeNotification(
        state: current,
        now: now,
        type: AppNotificationType.verificationPending,
        title: 'Verification pending',
        body:
            'The sample identity is in a simulated review queue. Nobody is reviewing it.',
        route: '/verify',
      );
    }
    if (next.status == VerificationStatus.failed) {
      return maybeNotification(
        state: current,
        now: now,
        type: AppNotificationType.verificationAttention,
        title: 'Verification needs attention',
        body: _failureBody(next.failureReason),
        route: '/verify',
      );
    }
    return null;
  }

  String _failureBody(VerificationFailureReason reason) {
    return switch (reason) {
      VerificationFailureReason.documentQuality =>
        'The sample document did not pass the simulated quality check.',
      VerificationFailureReason.facialChallengeIncomplete =>
        'The facial movement demonstration was not completed.',
      VerificationFailureReason.informationMismatch =>
        'The simulated check found a mismatch in the sample information.',
      VerificationFailureReason.serviceUnavailable =>
        'The mock verification service is unavailable.',
      VerificationFailureReason.none =>
        'The demonstration verification was not completed.',
    };
  }
}
