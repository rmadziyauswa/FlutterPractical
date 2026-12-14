import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova_pay/app/app_controller.dart';
import 'package:nova_pay/app/providers.dart';
import 'package:nova_pay/core/models/demo_configuration.dart';
import 'package:nova_pay/core/models/finance_models.dart';
import 'package:nova_pay/core/storage/memory_storage.dart';
import 'package:nova_pay/data/fixtures/seed_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nova_pay/app/app.dart';

import '../support/harness.dart';

void main() {
  testWidgets('first launch onboarding reaches the dashboard', (tester) async {
    await pumpNova(
      tester,
      state: demoState(onboarded: false),
      location: '/onboarding',
    );
    expect(find.text('A smarter digital bank'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Good morning, Alex.'), findsOneWidget);
  });

  testWidgets('simulated identity verification completes', (tester) async {
    await pumpNova(tester, location: '/verify', size: const Size(420, 1600));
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
    await pumpUntil(tester, find.text('Identity verified (Demo)'), steps: 120);
    expect(find.textContaining('simulator'), findsOneWidget);
  });

  testWidgets('wallet before verification explains the requirement', (
    tester,
  ) async {
    await pumpNova(tester, location: '/wallet');
    await pumpUntil(tester, find.text('Identity check required'));
    expect(find.text('Verify your identity'), findsOneWidget);
  });

  testWidgets('failed verification can be retried', (tester) async {
    await pumpNova(
      tester,
      location: '/verify',
      state: demoState(
        demo: DemoConfiguration.standard.copyWith(
          verificationScenario: VerificationScenario.documentRejected,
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
    await pumpUntil(tester, find.text('Try again'));
    expect(find.textContaining('quality'), findsWidgets);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('use-sample-document')), findsOneWidget);
  });

  testWidgets('reset from profile restores the sample balance', (tester) async {
    await pumpNova(
      tester,
      location: '/profile/demo',
      state: demoState(cardStatus: CardStatus.frozen),
    );
    final reset = find.byKey(const Key('reset-demo'));
    await tester.scrollUntilVisible(reset, 400);
    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await pumpUntil(tester, find.text('Demonstration data restored.'));
  });

  testWidgets('restart keeps a saved card freeze', (tester) async {
    final saved = buildSeed(now: testNow, onboardingComplete: true);
    final frozen = saved.copyWith(
      card: saved.card.copyWith(status: CardStatus.frozen),
      demo: saved.demo.copyWith(
        latency: MockLatency.short,
        cameraScenario: CameraScenario.simulatedCamera,
      ),
    );
    final storage = MemoryStorage();
    await storage.save(frozen);
    final restored = await storage.load();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageProvider.overrideWithValue(storage),
          initialStateProvider.overrideWithValue(restored),
          clockProvider.overrideWithValue(() => testNow),
          initialLocationProvider.overrideWithValue('/cards'),
        ],
        child: const NovaApp(),
      ),
    );
    await tester.pump();
    expect(find.text('Frozen'), findsWidgets);
  });
}
