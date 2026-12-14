import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova_pay/core/models/demo_configuration.dart';
import 'package:nova_pay/core/models/finance_models.dart';
import 'package:nova_pay/core/models/verification_models.dart';

import '../support/harness.dart';

void main() {
  testWidgets('dashboard shows a consistent balance and greeting', (
    tester,
  ) async {
    await pumpNova(tester);
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Good morning, Alex.'), findsOneWidget);
    expect(find.text(r'$12,480.50'), findsOneWidget);
    expect(find.text(r'$6,250.00'), findsOneWidget);
    expect(find.text(r'$2,840.75'), findsWidgets);
    expect(find.text('DEMO'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('balance visibility toggles', (tester) async {
    await pumpNova(tester);
    await tester.tap(find.byKey(const Key('balance-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('••••••'), findsOneWidget);
    await tester.tap(find.byKey(const Key('balance-toggle')));
    await tester.pumpAndSettle();
    expect(find.text(r'$12,480.50'), findsOneWidget);
  });

  testWidgets('card freeze control updates the card', (tester) async {
    await pumpNova(tester, location: '/cards');
    expect(find.text('Kumusha Virtual Debit'), findsOneWidget);
    final freeze = find.byKey(const Key('freeze-card'));
    await tester.scrollUntilVisible(freeze, 400);
    await tester.ensureVisible(freeze);
    await tester.tap(freeze);
    await tester.pumpAndSettle();
    expect(find.text('Frozen'), findsWidgets);
    await tester.tap(find.byKey(const Key('freeze-card')));
    await tester.pumpAndSettle();
    expect(find.text('Active'), findsOneWidget);
  });

  testWidgets('identity status and document choices render', (tester) async {
    await pumpNova(tester, size: const Size(420, 2200));
    final verifyButton = find.byKey(const Key('verify-identity'));
    expect(find.text('Verify your identity'), findsWidgets);
    await tester.tap(verifyButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('verify-start')));
    await tester.pumpAndSettle();
    expect(find.text('Passport'), findsOneWidget);
    expect(find.text('National identity card'), findsOneWidget);
    expect(find.text("Driver's licence"), findsOneWidget);
    expect(find.text('Document'), findsOneWidget);
  });

  testWidgets('theme switches to dark', (tester) async {
    await pumpNova(tester, location: '/profile/appearance');
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    final context = tester.element(find.text('Appearance'));
    expect(Theme.of(context).brightness, Brightness.dark);
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Appearance'))).brightness,
      Brightness.light,
    );
  });

  testWidgets('small screen and large text do not overflow the dashboard', (
    tester,
  ) async {
    await pumpNova(tester, size: const Size(320, 640), textScale: 1.4);
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Identity'), 200);
    expect(find.text('Recent activity'), findsNothing);
    expect(find.text('Activity'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wallet failure can be retried from the outcome', (tester) async {
    await pumpNova(
      tester,
      location: '/wallet',
      state: demoState(
        verificationStatus: VerificationStatus.verified,
        demo: DemoConfiguration.standard.copyWith(
          walletScenario: WalletScenario.issuerRejection,
          latency: MockLatency.short,
          cameraScenario: CameraScenario.simulatedCamera,
        ),
      ),
    );
    await pumpUntil(tester, find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    final terms = find.byKey(const Key('wallet-terms-accept'));
    await tester.scrollUntilVisible(terms, 300);
    await tester.ensureVisible(terms);
    await tester.tap(terms);
    await tester.pump();
    final agree = find.text('Agree and continue');
    await tester.scrollUntilVisible(agree, 300);
    await tester.ensureVisible(agree);
    await tester.tap(agree);
    await pumpUntil(tester, find.text('Try again'));
    expect(find.textContaining('declined'), findsWidgets);
    await tester.tap(find.text('Try again'));
    await pumpUntil(tester, find.text('Continue'));
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('verified customer can add and the frozen card is blocked', (
    tester,
  ) async {
    await pumpNova(
      tester,
      location: '/wallet',
      state: demoState(
        cardStatus: CardStatus.frozen,
        verificationStatus: VerificationStatus.verified,
      ),
    );
    await pumpUntil(tester, find.text('Card frozen'));
    expect(find.textContaining('frozen'), findsWidgets);
  });
}
