import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova_pay/app/app.dart';
import 'package:nova_pay/app/app_controller.dart';
import 'package:nova_pay/app/providers.dart';
import 'package:nova_pay/core/models/demo_configuration.dart';
import 'package:nova_pay/core/models/finance_models.dart';
import 'package:nova_pay/core/models/persisted_state.dart';
import 'package:nova_pay/core/models/verification_models.dart';
import 'package:nova_pay/core/storage/memory_storage.dart';
import 'package:nova_pay/data/fixtures/seed_data.dart';

final testNow = DateTime(2026, 6, 15, 9);

PersistedState demoState({
  bool onboarded = true,
  CardStatus? cardStatus,
  VerificationStatus? verificationStatus,
  DemoConfiguration? demo,
  bool balanceHidden = false,
}) {
  final seed = buildSeed(now: testNow, onboardingComplete: onboarded);
  final configuration = (demo ?? seed.demo).copyWith(
    latency: MockLatency.short,
    cameraScenario: demo?.cameraScenario ?? CameraScenario.simulatedCamera,
  );
  return seed.copyWith(
    card: cardStatus == null
        ? seed.card
        : seed.card.copyWith(status: cardStatus),
    verification: verificationStatus == null
        ? seed.verification
        : seed.verification.copyWith(status: verificationStatus),
    demo: configuration,
    balanceHidden: balanceHidden,
  );
}

Future<void> pumpNova(
  WidgetTester tester, {
  PersistedState? state,
  Size size = const Size(390, 844),
  double textScale = 1,
  String location = '/dashboard',
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final initial = state ?? demoState();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        storageProvider.overrideWithValue(MemoryStorage()),
        initialStateProvider.overrideWithValue(initial),
        clockProvider.overrideWithValue(() => testNow),
        initialLocationProvider.overrideWithValue(location),
        splashDurationProvider.overrideWithValue(Duration.zero),
      ],
      child: const NovaApp(),
    ),
  );
  await tester.pump();
}

Future<void> pumpUntil(
  WidgetTester tester,
  Finder finder, {
  int steps = 80,
}) async {
  for (var step = 0; step < steps; step++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) return;
  }
  fail('Could not find $finder');
}
