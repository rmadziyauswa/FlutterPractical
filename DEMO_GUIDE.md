# Demo guide

NOVA Pay opens on a splash screen, then onboarding on the first launch. After that it opens the dashboard for Alex Morgan. A **DEMO** pill stays in the header. Every balance and card is fictional.

Default customer:

- Alex Morgan, demo id `NOVA-DEMO-10482`
- Available balance `$12,480.50`
- Virtual debit card ending 4829, expires 09/28
- Identity not started, wallet not linked

Change outcomes in **Profile → Demo settings**. Ordinary use does not fail at random. Turn on **Randomize the next outcome** only when you want a seeded surprise.

## Happy path

1. Skip or finish onboarding.
2. On Home, show the balance, hide it, and pull to refresh.
3. Open the card, freeze it, and show that wallet setup explains the freeze. Unfreeze it.
4. Move the daily limit. A notification is created.
5. Start **Verify your identity**. Choose a document and country, then **Use sample document**.
6. Review the sample details. They are not read from the camera.
7. Accept the facial-check consent and choose **Simulate facial check** if you are on a simulator. On a phone you can use the camera instead.
8. When the result says **Identity verified (Demo)**, note whether the copy says the simulator or the camera was used.
9. Add the card to the simulated Apple Wallet or Google Wallet. Accept the demonstration terms.
10. Confirm the success copy: the card was added only inside NOVA Pay.
11. Remove it from Cards, then add it again. A second add while it is still linked does not create a duplicate.

## Wallet failures

Set **Wallet scenario** before starting **Add to wallet**.

| Scenario | What you should see |
| --- | --- |
| Success | Processing steps, then “Demo card added successfully”. |
| Issuer rejection | The flow reaches processing, then an issuer decline and **Try again**. |
| Wallet unavailable | Eligibility stops with a simulated service outage. |
| Timeout | Processing ends in a timeout with retry. |
| Unsupported device | Eligibility stops before terms. |
| Cancellation | The simulated issuer returns a cancellation. You can also tap Close during the flow. |
| Already provisioned | The flow says the demo card is already linked and does not add a second record. |

**Wallet preview** forces Apple Wallet or Google Wallet on any platform. **Automatic** follows the phone: iOS shows Apple Wallet, Android shows Google Wallet.

If identity is not verified, provisioning explains that and offers to start verification. Completing it returns toward the wallet. A frozen card cannot be provisioned until it is unfrozen. An existing simulated wallet link stays, marked suspended, while the card is frozen.

## Identity failures

Set **Identity scenario** before starting verification.

| Scenario | What you should see |
| --- | --- |
| Success | Verified (Demo), with a fictional reference. |
| Document rejected | After capture, a quality failure. **Try again** returns to capture, not to the start. |
| Information mismatch | The review screen warns you, then the result is an action-required mismatch. |
| Facial challenge failure | Movement can finish, and the mock decision still fails. Retry returns to the facial step. |
| Pending review | A simulated queue. **Check status** stays pending until the short deadline. **Resolve simulated review now** in Demo settings lets the next check succeed. The copy says nobody is reviewing it. |
| Service unavailable | Processing fails. Change the scenario and retry processing. |

## Camera failures

Set **Camera scenario** on the facial preparation screen.

| Scenario | What you should see |
| --- | --- |
| Real camera | **Continue with camera**, plus **Simulate facial check**. |
| Simulated camera | The primary action is the labelled simulation. |
| No face | The simulation reports that a face is not in frame, then times out. |
| Multiple faces | The simulation says only one face should be visible. |
| Challenge timeout | The movement does not complete and times out quickly. |
| Camera unavailable | The preparation screen says the camera is unavailable and offers simulation. |
| Permission denied | The preparation screen says permission is denied and offers simulation. |

The simulation banner must stay visible. Do not describe that result as a camera success.

**Response time** changes mock delays: Short, Standard, or Extended.

## Other controls

- **Preview empty activity** hides transactions and the chart. The balance stays. Turn it off to restore the history.
- **Seed notifications** adds one sample of each notice if it is missing.
- **Replay onboarding** shows the intro again.
- **Reset demonstration data** restores the seeded account after confirmation. Onboarding stays complete so you remain in the app.
- **Reset wallet provisioning** and **Reset identity verification** clear those records without wiping transactions.

Notifications open the related screen. Appearance supports system, light, and dark themes. The choice is saved.

## What not to claim

Do not say a card was added to Apple Wallet or Google Wallet. Do not say the face check verified Alex’s identity or detected a spoof. Do not enter a real card number or photograph a real identity document. The sample artwork is marked **DEMO / NOT VALID**.
