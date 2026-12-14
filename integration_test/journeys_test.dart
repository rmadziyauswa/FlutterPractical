import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nova_pay/core/models/demo_configuration.dart';
import 'package:nova_pay/core/models/finance_models.dart';
import 'package:nova_pay/core/models/verification_models.dart';

import '../test/support/harness.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('onboarding then dashboard', (tester) async {
    await pumpNova(
      tester,
      state: demoState(onboarded: false),
      location: '/onboarding',
    );
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Alex'), findsWidgets);
  });

  testWidgets('simulated verification then wallet provisioning', (
    tester,
  ) async {
    await pumpNova(
      tester,
      location: '/verify',
      state: demoState(
        demo: DemoConfiguration.standard.copyWith(
          latency: MockLatency.short,
          cameraScenario: CameraScenario.simulatedCamera,
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('verify-start')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Passport'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('use-sample-document')));
    await pumpUntil(tester, find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.byKey(const Key('simulate-liveness')));
    await pumpUntil(tester, find.text('Identity verified (Demo)'), steps: 140);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
  });

  testWidgets('wallet is blocked before verification and while frozen', (
    tester,
  ) async {
    await pumpNova(tester, location: '/wallet');
    await pumpUntil(tester, find.text('Identity check required'));
    await pumpNova(
      tester,
      location: '/wallet',
      state: demoState(
        cardStatus: CardStatus.frozen,
        verificationStatus: VerificationStatus.verified,
      ),
    );
    await pumpUntil(tester, find.text('Card frozen'));
  });

  testWidgets('failed wallet provisioning offers retry', (tester) async {
    await pumpNova(
      tester,
      location: '/wallet',
      state: demoState(
        verificationStatus: VerificationStatus.verified,
        demo: DemoConfiguration.standard.copyWith(
          walletScenario: WalletScenario.timeout,
          latency: MockLatency.short,
          cameraScenario: CameraScenario.simulatedCamera,
        ),
      ),
    );
    await pumpUntil(tester, find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wallet-terms-accept')));
    await tester.pump();
    await tester.tap(find.text('Agree and continue'));
    await pumpUntil(tester, find.text('Try again'));
  });
}
