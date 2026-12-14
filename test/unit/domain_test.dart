import 'package:flutter_test/flutter_test.dart';
import 'package:nova_pay/core/models/demo_configuration.dart';
import 'package:nova_pay/core/models/face_observation.dart';
import 'package:nova_pay/core/models/finance_models.dart';
import 'package:nova_pay/core/models/persisted_state.dart';
import 'package:nova_pay/core/models/verification_models.dart';
import 'package:nova_pay/core/models/wallet_models.dart';
import 'package:nova_pay/core/storage/memory_storage.dart';
import 'package:nova_pay/core/utilities/money.dart';
import 'package:nova_pay/data/fixtures/seed_data.dart';
import 'package:nova_pay/data/mock_services/mock_wallet_provisioning_service.dart';
import 'package:nova_pay/data/repositories/account_repository.dart';
import 'package:nova_pay/data/repositories/card_repository.dart';
import 'package:nova_pay/data/repositories/wallet_repository.dart';
import 'package:nova_pay/domain/challenge_sequence.dart';
import 'package:nova_pay/domain/face_coordinates.dart';
import 'package:nova_pay/domain/ledger.dart';
import 'package:nova_pay/domain/liveness_machine.dart';
import 'package:nova_pay/domain/simulated_observations.dart';
import 'package:nova_pay/domain/transaction_filter.dart';
import 'package:nova_pay/domain/verification_machine.dart';
import 'package:nova_pay/domain/wallet_eligibility.dart';

import '../support/memory_store.dart';

void main() {
  final now = DateTime(2026, 6, 15, 9);

  test('seeded totals stay internally consistent', () {
    final state = buildSeed(now: now);
    final summary = AccountSummary.compute(state, now);
    expect(summary.availableMinor, AccountSummary.targetAvailableMinor);
    expect(summary.incomeThisMonthMinor, AccountSummary.targetIncomeMinor);
    expect(summary.spendingThisMonthMinor, AccountSummary.targetSpendingMinor);
    expect(state.transactions.length, greaterThanOrEqualTo(30));
    expect(state.transactions.length, lessThanOrEqualTo(50));
    expect(formatMoney(summary.availableMinor), r'$12,480.50');
    expect(formatMoney(summary.incomeThisMonthMinor), r'$6,250.00');
    expect(formatMoney(summary.spendingThisMonthMinor), r'$2,840.75');
  });

  test('currency formatting uses minor units', () {
    expect(formatMoney(0), r'$0.00');
    expect(formatMoney(-125), r'-$1.25');
    expect(formatMoney(125, showSign: true), r'+$1.25');
    expect(formatMoney(1000000), r'$10,000.00');
  });

  test('category report percentages come from completed spending', () {
    final state = buildSeed(now: now);
    final report = Ledger.report(state.transactions, now, SpendingRange.days90);
    expect(report.totalMinor, greaterThan(0));
    final fraction = report.slices.fold<double>(
      0,
      (sum, slice) => sum + slice.fraction,
    );
    expect(fraction, closeTo(1, 0.001));
    expect(report.slices.every((slice) => slice.category.isSpending), isTrue);
  });

  test('transaction filters combine search, direction, and status', () {
    final state = buildSeed(now: now);
    final matches = TransactionFilter.apply(
      state.transactions,
      const TransactionQuery(
        text: 'northwind',
        direction: TransactionDirection.incoming,
        status: TransactionStatus.completed,
      ),
      now,
    );
    expect(matches, isNotEmpty);
    expect(
      matches.every((item) => item.merchant.contains('Northwind')),
      isTrue,
    );
    final declined = TransactionFilter.apply(
      state.transactions,
      const TransactionQuery(status: TransactionStatus.declined),
      now,
    );
    expect(declined, isNotEmpty);
    expect(
      declined.every((item) => item.status == TransactionStatus.declined),
      isTrue,
    );
  });

  test('wallet eligibility blocks frozen, unverified, and duplicate cards', () {
    expect(
      WalletEligibility.evaluate(
        cardStatus: CardStatus.frozen,
        identityVerified: true,
        alreadyProvisioned: false,
        scenario: WalletScenario.success,
      ).reason,
      WalletFailureReason.cardFrozen,
    );
    expect(
      WalletEligibility.evaluate(
        cardStatus: CardStatus.active,
        identityVerified: false,
        alreadyProvisioned: false,
        scenario: WalletScenario.success,
      ).reason,
      WalletFailureReason.verificationRequired,
    );
    expect(
      WalletEligibility.evaluate(
        cardStatus: CardStatus.active,
        identityVerified: true,
        alreadyProvisioned: true,
        scenario: WalletScenario.success,
      ).reason,
      WalletFailureReason.alreadyProvisioned,
    );
    expect(
      WalletEligibility.evaluate(
        cardStatus: CardStatus.active,
        identityVerified: true,
        alreadyProvisioned: false,
        scenario: WalletScenario.success,
      ).allowed,
      isTrue,
    );
  });

  test('freeze, unfreeze, limit, provision, and removal persist', () async {
    final store = MemoryStore(buildSeed(now: now, onboardingComplete: true));
    final cards = CardRepositoryImpl(store, () => now);
    await cards.setFrozen(true);
    expect(store.current.card.status, CardStatus.frozen);
    expect(
      store.current.notifications.any((item) => item.title == 'Card frozen'),
      isTrue,
    );
    await cards.setFrozen(false);
    expect(store.current.card.status, CardStatus.active);

    await cards.setDailyLimit(200000);
    expect(store.current.card.dailyLimitMinor, 200000);

    final verified = store.current.copyWith(
      verification: store.current.verification.copyWith(
        status: VerificationStatus.verified,
        verifiedAt: now,
      ),
    );
    await store.commit(verified);
    final wallets = WalletRepositoryImpl(
      store,
      const MockWalletProvisioningService(),
      () => now,
    );
    final first = await wallets.provision(WalletProviderKind.applePay);
    expect(first, isA<WalletProvisionSuccess>());
    final second = await wallets.provision(WalletProviderKind.applePay);
    expect(second, isA<WalletProvisionFailure>());
    expect(
      (second as WalletProvisionFailure).reason,
      WalletFailureReason.alreadyProvisioned,
    );
    await wallets.remove();
    expect(store.current.wallet, isNull);
    final third = await wallets.provision(WalletProviderKind.googlePay);
    expect(third, isA<WalletProvisionSuccess>());
  });

  test('frozen card cannot be provisioned', () async {
    final store = MemoryStore(buildSeed(now: now));
    await store.commit(
      store.current.copyWith(
        card: store.current.card.copyWith(status: CardStatus.frozen),
        verification: store.current.verification.copyWith(
          status: VerificationStatus.verified,
        ),
      ),
    );
    final wallets = WalletRepositoryImpl(
      store,
      const MockWalletProvisioningService(),
      () => now,
    );
    final result = await wallets.provision(WalletProviderKind.applePay);
    expect(result, isA<WalletProvisionFailure>());
    expect(
      (result as WalletProvisionFailure).reason,
      WalletFailureReason.cardFrozen,
    );
    expect(store.current.wallet, isNull);
  });

  test('verification transitions reject illegal jumps and support retry', () {
    var session = VerificationSession.empty;
    session = VerificationMachine.reduce(
      session,
      const StartVerification(resumeWallet: true),
    );
    expect(session.status, VerificationStatus.documentSelection);
    expect(session.resumeWalletAfter, isTrue);
    expect(
      () => VerificationMachine.reduce(
        session,
        const ConfirmReview(mismatch: false),
      ),
      throwsA(isA<Exception>()),
    );
    session = VerificationMachine.reduce(
      session,
      const SelectDocument(
        type: DocumentType.passport,
        country: 'United States',
      ),
    );
    session = VerificationMachine.reduce(
      session,
      const DocumentCaptured(
        usedSample: true,
        includesBack: false,
        rejected: true,
      ),
    );
    expect(session.failureReason, VerificationFailureReason.documentQuality);
    session = VerificationMachine.reduce(session, const RetryVerification());
    expect(session.status, VerificationStatus.documentCapture);
  });

  test('pending review resolves only after the deadline', () {
    var session = VerificationSession.empty.copyWith(
      status: VerificationStatus.processing,
      livenessCompleted: true,
    );
    session = VerificationMachine.reduce(
      session,
      ProcessingFinished(
        scenario: VerificationScenario.pendingReview,
        now: now,
      ),
    );
    expect(session.status, VerificationStatus.pendingReview);
    final early = VerificationMachine.reduce(session, CheckReview(now));
    expect(early.status, VerificationStatus.pendingReview);
    final later = VerificationMachine.reduce(
      session,
      CheckReview(now.add(const Duration(seconds: 16))),
    );
    expect(later.status, VerificationStatus.verified);
  });

  test('blink requires an open closed open sequence', () {
    final state = LivenessState.initial(
      sequence: const [
        LivenessChallengeKind.align,
        LivenessChallengeKind.blink,
      ],
    );
    final source = SimulatedObservationSource();
    var current = state;
    var clock = now;
    for (
      var frame = 0;
      frame < 30 && current.status != LivenessSessionStatus.succeeded;
      frame++
    ) {
      clock = clock.add(const Duration(milliseconds: 40));
      current = LivenessMachine.reduce(
        current,
        source.next(current.current),
        clock,
      );
    }
    expect(current.status, LivenessSessionStatus.succeeded);

    var blink = LivenessState.initial(
      sequence: const [LivenessChallengeKind.blink],
    );
    blink = LivenessMachine.reduce(blink, [
      FaceObservation.centered(leftEye: 0.1, rightEye: 0.1),
    ], now);
    expect(blink.status, LivenessSessionStatus.inProgress);
    expect(blink.blinkPhase, BlinkPhase.needOpen);
  });

  test('head turns use user-space yaw and time out when unmet', () {
    var state = LivenessState.initial(
      sequence: const [LivenessChallengeKind.turnLeft],
      thresholds: const LivenessThresholds(
        challengeTimeout: Duration(seconds: 2),
        alignTimeout: Duration(seconds: 2),
      ),
    );
    state = LivenessMachine.reduce(state, [
      FaceObservation.centered(yaw: -24),
    ], now);
    state = LivenessMachine.reduce(state, [
      FaceObservation.centered(yaw: -24),
    ], now.add(const Duration(milliseconds: 40)));
    state = LivenessMachine.reduce(state, [
      FaceObservation.centered(yaw: -24),
    ], now.add(const Duration(milliseconds: 80)));
    expect(state.status, LivenessSessionStatus.succeeded);

    var stalled = LivenessState.initial(
      sequence: const [LivenessChallengeKind.turnRight],
      thresholds: const LivenessThresholds(
        challengeTimeout: Duration(seconds: 1),
      ),
    );
    stalled = LivenessMachine.reduce(stalled, [
      FaceObservation.centered(yaw: 0),
    ], now);
    stalled = LivenessMachine.reduce(stalled, [
      FaceObservation.centered(yaw: 0),
    ], now.add(const Duration(seconds: 2)));
    expect(stalled.failure, LivenessFailure.timeout);
  });

  test(
    'cancellation ignores later frames and null probabilities do not pass',
    () {
      var state = LivenessState.initial(
        sequence: const [LivenessChallengeKind.smile],
      );
      state = LivenessMachine.cancel(state);
      state = LivenessMachine.reduce(state, [
        FaceObservation.centered(smile: 0.99),
      ], now);
      expect(state.status, LivenessSessionStatus.cancelled);

      var smile = LivenessState.initial(
        sequence: const [LivenessChallengeKind.smile],
      );
      smile = LivenessMachine.reduce(smile, [
        FaceObservation.centered(smile: null),
      ], now);
      expect(smile.status, LivenessSessionStatus.inProgress);
      expect(smile.detail, contains('not available'));
    },
  );

  test('challenge sequence is deterministic for a seed', () {
    expect(buildChallengeSequence(4829), buildChallengeSequence(4829));
    expect(buildChallengeSequence(4829).first, LivenessChallengeKind.align);
    expect(buildChallengeSequence(4829), hasLength(4));
  });

  test('front-camera yaw is mirrored into the person\'s own right', () {
    expect(
      FaceCoordinateMapper.userYaw(
        imageYaw: 20,
        frontCamera: true,
        invert: false,
      ),
      -20,
    );
    expect(
      FaceCoordinateMapper.userYaw(
        imageYaw: null,
        frontCamera: true,
        invert: false,
      ),
      isNull,
    );
  });

  test('local state survives a round trip and corrupt data resets', () async {
    final state = buildSeed(now: now, onboardingComplete: true);
    final decoded = PersistedState.decode(state.encode());
    expect(decoded.customer.fullName, 'Alex Morgan');
    expect(decoded.card.last4, '4829');
    expect(decoded.transactions.length, state.transactions.length);
    expect(decoded.onboardingComplete, isTrue);

    final storage = MemoryStorage(raw: '{not json');
    final restored = await storage.load();
    expect(restored.customer.firstName, 'Alex');
    expect(restored.verification.status, VerificationStatus.notStarted);
  });

  test('reset restores the seeded demonstration', () async {
    final store = MemoryStore(buildSeed(now: now, onboardingComplete: true));
    await store.commit(
      store.current.copyWith(
        card: store.current.card.copyWith(status: CardStatus.frozen),
        balanceHidden: true,
      ),
    );
    final accounts = AccountRepositoryImpl(store);
    await accounts.resetDemonstration(now: now);
    expect(store.current.card.status, CardStatus.active);
    expect(store.current.wallet, isNull);
    expect(store.current.verification.status, VerificationStatus.notStarted);
    expect(store.current.balanceHidden, isFalse);
    expect(store.current.onboardingComplete, isTrue);
    expect(
      AccountSummary.compute(store.current, now).availableMinor,
      AccountSummary.targetAvailableMinor,
    );
  });

  test('issuer rejection scenario does not create a wallet record', () async {
    final store = MemoryStore(buildSeed(now: now));
    await store.commit(
      store.current.copyWith(
        verification: store.current.verification.copyWith(
          status: VerificationStatus.verified,
        ),
        demo: store.current.demo.copyWith(
          walletScenario: WalletScenario.issuerRejection,
          latency: MockLatency.short,
        ),
      ),
    );
    final wallets = WalletRepositoryImpl(
      store,
      const MockWalletProvisioningService(),
      () => now,
    );
    final result = await wallets.provision(WalletProviderKind.applePay);
    expect(
      (result as WalletProvisionFailure).reason,
      WalletFailureReason.issuerRejection,
    );
    expect(store.current.wallet, isNull);
  });
}
