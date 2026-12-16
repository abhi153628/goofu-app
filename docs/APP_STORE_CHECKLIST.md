# App Review checklist (what is already done, and what you must still do)

## Already handled in the code

| Apple rule | How the app handles it |
|---|---|
| 5.1.1 Purpose strings | Clear microphone and speech-recognition texts in `ios/Runner/Info.plist`. |
| 5.1.1 Ask in context | Microphone/speech are asked only when you first tap the red button. Notifications are asked only after the "Loving … so far?" card (single **Continue** button, then the system prompt) or when you switch a nudge on. Nothing is asked at launch. |
| 5.1.1(v) Account deletion | No accounts exist. "Erase All Data" deletes everything on the device. |
| 5.1.2 Privacy policy | In-app link (Settings → About & Support) and a hosted page in `docs/privacy.html`. |
| Privacy manifest | `ios/Runner/PrivacyInfo.xcprivacy`: no tracking, no collected data, required-reason APIs declared. |
| Export compliance | `ITSAppUsesNonExemptEncryption = false`, so TestFlight never asks. |
| 2.1 App completeness | Every visible button works. Rows from the web demo that could not work without a server (Account ID, iCloud Backup, Link Apple ID, Sync to Reminders) were removed. Purchases/paywall are switched off (`paywallEnabled = false`), so there is no non-working "Buy" button. |
| 2.3 Accurate metadata | Seed to-dos are short how-to tips, not fake personal data. |
| 4.0 Design / iPad | iPhone only (`TARGETED_DEVICE_FAMILY = 1`), portrait only. iPads run it in iPhone mode, which is allowed. |
| Accessibility | VoiceOver labels on every control, Dynamic Type up to 130 % without overflow, Reduce Motion (fades instead of flips/springs), Increase Contrast (solid surfaces instead of glass). |
| Launch | Native launch screen, no network needed to open the app. |

## You must still do

1. **App name (guideline 4.1 Copycats / 5.2 IP).** The web reference copies the look and flows of an existing App Store app. Pick a name that is clearly yours and not close to any existing app, and use your own icon and screenshots. Apple can reject apps that look like a copy of another app.
2. **Icon:** 1024 × 1024 PNG, no transparency, no rounded corners, your own artwork.
3. **Screenshots:** real screenshots of this app (no other device frames or other brands).
4. **Support URL and privacy URL** must open. They work after GitHub Pages is on (Repo → Settings → Pages → Branch `main`, folder `/docs`).
5. **Welcome artwork:** `assets/art/welcome_scene.svg` is stand-in art from the web reference. Replace it with your own before release if you want a unique look.
6. **Paywall:** keep `paywallEnabled = false` until real in-app purchases (RevenueCat) are added and tested. Turning it on without products would be a rejection (2.1).
