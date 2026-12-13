# SCREW / سكرو — Flutter workspace (in progress)

This repository contains the initial engine and Flutter UI foundation. It is not yet a release candidate; online services, authentication, chat/voice, complete Stitch screen reconstruction, platform signing, and store release tasks still require implementation and/or the owner's accounts and secrets.

## Implemented in this workspace

- `lib/config/deck.dart`, `powers.dart`, `rules.dart`: deck and rule constants.
- `lib/engine/game_engine.dart`: deterministic round logic, powers, player-safe view projection, and timeout auto-play.
- `lib/engine/player_view.dart`: intentionally limited projection DTO; opponents expose seat/count only.
- `lib/engine/match_engine.dart`: supported match lengths, cumulative score aggregation, rotation, standings/tie rank.
- `test/`: engine and additions test suites.
- `lib/main.dart`, `lib/l10n/*.arb`, `l10n.yaml`: native Flutter login-screen UI seed, EN/AR locale resources and RTL locale support. Provider buttons are visual placeholders and are not connected to Firebase yet.
- `.github/workflows/flutter-ci.yml`: push/PR workflow against the committed Flutter project, running pub get/analyze/test and building a debug APK.

## Windows developer commands

Install stable Flutter, Android Studio/SDK, and Android device USB drivers. Then from this folder in PowerShell:

```powershell
flutter doctor
flutter doctor --android-licenses
flutter pub get
flutter analyze
flutter test
flutter run
```

Enable Developer options and USB debugging on the Android phone, connect by USB, approve the RSA prompt, then check `flutter devices` before `flutter run`.

## CI status

The workflow now targets the checked-in Flutter project directly, but cannot succeed until generated `android/` and `ios/` platform directories are committed. This local workspace has no Dart/Flutter SDK and the user selected manual push; no Actions run has started, so a green status cannot be claimed.

## External setup is not provisioned

Firebase, Google/Facebook/Apple sign-in, FCM, LiveKit, TestFlight, Play Console, certificates, and cloud signing require owner-controlled accounts, project IDs, secrets, and platform configuration. No account keys have been created or embedded. Never commit service account keys, LiveKit API secrets, Apple private keys, or signing credentials.
