# APP_NAME — a playful voice to-do app (Flutter)

iOS and Android app rebuilt from the web prototype: notched panel with a glass dock,
voice to-dos, four task states, swipe / drag / undo, 12 themes, daily nudges.
Everything is stored on the device (no account, no server).

## Run checks
```bash
flutter pub get
flutter analyze
flutter test
```

## Where things live
| What | Where |
|---|---|
| App name, paywall switch, policy links | `lib/config/app_config.dart` (rename with `dart run tool/set_app_name.dart "Name"`) |
| Bundle ID / package | `io.github.abhi153628.todo` — iOS `project.pbxproj`, Android `android/app/build.gradle.kts`, workflow `BUNDLE_ID` |
| Themes (12, from the web `THEMES`) | `lib/ui/theme/tokens.dart` |
| Notch shape + card "hug" | `lib/core/notch.dart`, `lib/ui/home/hug.dart` |
| Springs, rubber band, projection | `lib/core/motion.dart` |
| Data + undo | `lib/state/app_controller.dart` (Riverpod), `lib/data/store.dart` (Hive CE) |
| Voice, nudges, sound | `lib/services/` |
| Paywall (off) + purchase seam | `lib/ui/sheets/paywall.dart`, `lib/services/purchase_service.dart` |

## Release
- iOS → TestFlight from Windows with GitHub Actions: see **[docs/RELEASE.md](docs/RELEASE.md)** (first turn on the workflows in `ci/workflows/`).
- App Review checklist: **[docs/APP_STORE_CHECKLIST.md](docs/APP_STORE_CHECKLIST.md)**.
- Android bundle: `flutter build appbundle --release` (needs `android/key.properties`, see the `.sample`), or run the "Android → App Bundle" workflow.
