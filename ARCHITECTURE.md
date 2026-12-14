# Architecture

Kumusha Pay is a single Flutter app. Features talk to repositories. Repositories talk to mock services and one persisted app state. Widgets do not calculate balances, decide wallet eligibility, or advance verification steps.

## Layout

```text
lib/
  app/            composition: config, router, providers, app controller
  core/           theme, models, storage, errors, shared widgets
  domain/         pure calculations and state machines
  data/           seed data, mock services, repository implementations
  features/       screens for each product area
```

`AppController` is the single source of truth. It implements `AppStateStore`. Every repository commits a new `PersistedState`, which is saved as one JSON document in shared preferences under schema version 2. If the JSON is corrupt or the schema version does not match, the app restores the seeded demonstration.

The clock, storage, and initial state are Riverpod providers overridden in `main.dart` and in tests. Replacing a mock service later means overriding `walletProvisioningServiceProvider` or `identityVerificationServiceProvider`.

## Money

Amounts are integer minor units (cents). Display formatting is separate. The available balance is the opening balance plus completed transactions, minus pending outgoing holds. Declined transactions do not change the balance. Monthly income and spending are calculated from the same ledger for the current calendar month. Charts use completed outgoing spending in a rolling 7, 30, or 90 day window.

## Wallet provisioning

`WalletEligibility` is a pure function. The UI calls `WalletRepository`, which calls `MockWalletProvisioningService`.

Phases:

`notProvisioned` → `checkingEligibility` → either `verificationRequired` / `failed`, or `reviewingCard` → `awaitingConsent` → `provisioning` → `provisioned` or `failed` / `cancelled`.

Eligibility blocks the flow when the card is frozen, identity is not verified, the card is already in the simulated wallet, or the selected demo scenario is unsupported or unavailable. Issuer rejection, timeout, and cancellation happen after the terms are accepted, so the processing screen can be shown. A second successful provision does not create another record. Removing the record allows it to be added again. Freezing a provisioned card keeps the record and marks it suspended.

Cancellation increments a token so a late mock response cannot commit a record. If a record was saved and the user had already cancelled, it is removed.

The wallet shown depends on `defaultTargetPlatform`, unless Demo settings overrides it to Apple Wallet or Google Wallet. The screens are original Kumusha Pay simulations. They do not present official wallet badges or call PassKit or the Google Pay issuer APIs.

## Identity verification

`VerificationMachine.reduce` is the only place a verification status may change. Invalid transitions throw. The repository applies the event, writes notifications, and persists the session.

```text
notStarted → documentSelection → documentCapture → documentReview
  → livenessPreparation → consentRequired → livenessInProgress
  → processing → verified | pendingReview | failed
```

`cancelled` returns the customer to the introduction. `failed` retries only the relevant stage: document capture, facial preparation, or processing. If the app is killed during liveness or processing, the stored status is rewound to facial preparation. Camera frames, landmarks, and photos are not stored. A captured document file is deleted when the capture step is disposed.

Pending review stores a short local deadline. **Check status** verifies the demo only after that deadline. Demo settings can move the deadline into the past. The copy states that no person is reviewing the sample.

The final decision always comes from `MockIdentityVerificationService` and the selected verification scenario. Facial movement does not itself decide identity.

## Facial challenges

`LivenessMachine.reduce` consumes `FaceObservation` values. It does not know whether they came from ML Kit or from `SimulatedObservationSource`.

Each session starts with face alignment, then three of blink, turn left, turn right, and smile, chosen from the demo seed. Thresholds require several stable frames. A blink needs eyes open, then closed, then open again. A turn uses yaw in the person’s own frame: positive means their right. For a front camera, ML Kit’s positive Euler Y points to the right side of the unmirrored image, which is the person’s left, so the detector negates it. Demo settings can reverse that mapping on a device that reports the opposite direction.

The camera path throttles frames, allows one detection at a time, stops the stream in the background, and ignores results after dispose. Brightness, when reported, is the average of the first image plane. The simulation path is labelled on screen.

`MlKitFaceDetectionService` turns native faces into `FaceObservation` and discards the frame. No embedding is created.

## What a future backend would replace

- `LocalStorageService` could stay for preferences while repositories call HTTPS.
- `WalletProvisioningService` is the issuer-provisioning boundary. A real implementation would still not put a PAN or CVV in this app.
- `IdentityVerificationService` is the decision boundary. The camera demonstration would remain separate from any future biometric vendor.
- `AppController` can keep broadcasting one snapshot so dashboard, cards, and profile stay consistent.

## What is intentionally absent

No network client, no secure element, no PassKit entitlement, no Google Pay merchant ID, and no persistence of camera frames or biometric templates.
