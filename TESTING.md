# Testing

## Automated tests that were run

On this machine, with Flutter 3.50.3 and Dart 3.14.3:

```bash
dart format .
flutter analyze
flutter test
```

`flutter analyze` reported no issues. `flutter test` passed the unit tests in `test/unit/domain_test.dart` and the widget tests in `test/widget/`. Those widget tests include:

- First launch through onboarding to the dashboard
- Balance visibility
- Card freeze and unfreeze
- Identity status and document choices
- Simulated identity verification
- Failed document verification and retry
- Wallet blocked before verification
- Wallet blocked while the card is frozen
- Issuer rejection and retry
- Theme switching
- Small-screen and large-text layout
- Reset of demonstration data
- Reload of a frozen card from saved JSON

Unit tests cover ledger totals, currency formatting, category percentages, transaction filters, wallet eligibility, duplicate provisioning, removal, freeze, verification transitions, pending review, blink and head-turn challenges, timeouts, cancellation, null classification probabilities, challenge seeding, yaw mirroring, persistence round-trip, corrupt storage, and demo reset.

The seeded account is checked against these exact figures for 15 June 2026:

- Available balance `$12,480.50`
- Income this month `$6,250.00`
- Spending this month `$2,840.75`

## Integration tests

`integration_test/journeys_test.dart` contains device journeys for onboarding, simulated verification, wallet blocked before verification, wallet blocked while frozen, and a failed wallet attempt.

A run of `flutter test integration_test` on this machine stopped with `No supported devices connected`. macOS and Chrome were detected, and this project does not target them. The command needs a booted iOS simulator or Android emulator. Run it with:

```bash
flutter test integration_test
```

## Builds

These commands were attempted and did not produce a binary:

```bash
flutter build apk --debug
flutter build ios --simulator --no-codesign
```

The Android command stopped with `No Android SDK found`. The iOS command downloaded the iOS engine artifacts and then stopped with `Application not configured for iOS`, because `xcodebuild` is not available: the active developer directory is the Command Line Tools, not Xcode. Flutter reads the bundle id through Xcode, so it cannot configure the iOS build on this machine. The Android and iOS projects are present. Do not treat them as device-verified until those commands pass where the toolchains are installed.

## Manual camera test

Use a physical iPhone and a physical Android phone. Simulators should use **Simulate facial check**.

1. In Demo settings, set **Camera scenario** to **Real camera** and **Identity scenario** to **Success**.
2. Start verification, use the sample document, accept the camera consent, and choose **Continue with camera**.
3. Grant camera permission. Confirm the oval turns teal when your face is centred, and that the spoken-style prompts match blink, left, right, and smile.
4. If a requested turn is detected in the opposite direction, enable **Reverse head-turn direction** and retry.
5. Deny camera permission in a second run, or set **Camera scenario** to **Permission denied**, and confirm the screen offers the simulated check instead of claiming success.
6. Leave the app during a challenge and return. The camera should restart and the current challenge should be retryable.
7. Confirm the photo library does not gain a new image and that no face data remains after you leave the screen.

Android uses the bundled `com.google.mlkit:face-detection:16.1.7` model. iOS uses `GoogleMVFaceDetectorResources.bundle` copied into the Runner target so the first launch does not download a model.

## What the tests do not prove

They do not prove that ML Kit face angles match every device, that the iOS project builds in Xcode, or that an Android emulator can open a camera. Those checks need the toolchains above.
