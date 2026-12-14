# NOVA Pay

NOVA Pay is an offline demonstration of a digital bank, a virtual debit card, and identity verification. The tagline is **Your money. Your freedom.**

Nothing in this app moves real money, talks to a bank, or performs regulated identity verification. Balances, cards, wallet provisioning, and verification decisions are local simulations. The camera, when you choose to use it, only demonstrates facial movement on the device.

## Features

- Dashboard with a seeded account, animated balance, spending chart, and recent activity
- Virtual debit card ending in 4829, with freeze, unfreeze, and a fictional daily limit
- Simulated Apple Wallet and Google Wallet provisioning, including failure and retry states
- Sample-document identity check and an on-device facial movement demonstration
- A clearly labelled camera simulation for simulators, emulators, and tests
- Activity search and filters, in-app notifications, light and dark themes
- A demo control centre for every major success and failure path
- Local persistence that survives restart, and a reset back to the seeded account

## Technology

- Flutter 3.50 and Dart 3.14
- Riverpod for state and dependency injection
- GoRouter for navigation
- Repository interfaces with mock services
- `camera` and `google_mlkit_face_detection` for the optional live facial demonstration
- Shared preferences for non-sensitive demo state
- Bundled Inter font (SIL Open Font License)

There is no backend, Firebase, Supabase, API key, or network call in ordinary use.

## Prerequisites

- Flutter stable matching this project (developed on Flutter 3.50.3 / Dart 3.14.3)
- Xcode 15.3 or newer, with CocoaPods or Swift Package Manager, to run on iOS
- Android SDK 24 or newer to run on Android
- A physical iPhone or Android phone if you want the live camera challenges

This repository was assembled on a Mac that did not have Xcode or an Android SDK installed. Unit and widget tests were run. Device builds were not.

## Install and run

```bash
flutter pub get
flutter run
```

iOS:

```bash
flutter run -d ios
```

The iOS project includes the bundled ML Kit face model at `ios/Runner/GoogleMVFaceDetectorResources.bundle` and the `-ObjC -all_load` linker flags required by the face-detection plugin. Open the project in Xcode once if the resource bundle is not copied automatically.

Android:

```bash
flutter run -d android
```

The Android build uses the bundled ML Kit artifact `com.google.mlkit:face-detection:16.1.7`, so the face model is inside the app and is not downloaded on first launch.

## Use it without a camera

1. Open **Profile → Demo settings**.
2. Set **Camera scenario** to **Simulated camera**.
3. Start identity verification and choose **Simulate facial check**.

The liveness screen shows a banner: camera detection is not running. The same challenge state machine runs on scripted face observations. Success from this path is never described as a real camera result.

You can also finish document capture with **Use sample document**. No camera permission is required for that path.

## Tests

```bash
dart format .
flutter analyze
flutter test
```

Device journeys live in `integration_test/journeys_test.dart`:

```bash
flutter test integration_test
```

That command needs a booted simulator or a connected phone. The same journeys are also covered by widget tests in `test/widget/`, which do not need a device.

## Builds

```bash
flutter build apk --debug
flutter build ios --simulator
```

See [TESTING.md](TESTING.md) for what was actually executed in this environment.

## Branding

Names, the tagline, and the currency live in `lib/app/app_config.dart`. Change them there to rebrand the demo.

## Known limitations

- Wallet provisioning never calls Apple Pay or Google Pay. The card is stored only inside this app.
- Identity results come from a mock service. Facial movement is a demonstration, not presentation-attack detection, face matching, or a biometric enrollment.
- Flutter 3.50 marks `package:flutter/material.dart` as deprecated in favor of `package:material_ui`. This app still imports the material library. The analyzer ignores that deprecation notice.
- Live camera challenges need a physical device. Simulators should use the simulated facial check.
- iOS and Android release builds were not produced here because Xcode and the Android SDK were not installed.
- No microphone permission is requested. Audio capture is disabled.

## More detail

- [ARCHITECTURE.md](ARCHITECTURE.md) explains structure and state machines.
- [DEMO_GUIDE.md](DEMO_GUIDE.md) explains how to show each success and failure.
- [TESTING.md](TESTING.md) explains automated and manual testing.
