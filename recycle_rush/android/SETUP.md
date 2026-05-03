# Android Setup Guide - Recycle Rush

This app uses Firebase for Android configuration and Google authentication.

## Quick Start

1. Add `android/app/google-services.json` from Firebase Console.
2. Connect Android device or start an emulator.
3. Run from project root:

```bash
./build_dev.sh
```

Windows PowerShell:

```powershell
./build_dev.ps1
```

## Device Setup

### Physical Device

1. Enable Developer Options.
2. Enable USB Debugging.
3. Connect via USB and approve the prompt.
4. Verify:

```bash
flutter devices
```

### Emulator

1. Open Android Studio > Device Manager.
2. Create and start an emulator (API 30+ recommended).
3. Verify with `flutter devices`.

## Running from IDE

### VS Code

- Press F5 and choose a Recycle Rush launch configuration.
- No `--dart-define` values are needed for Firebase startup.

### Android Studio

- Run the Flutter configuration directly.
- Ensure `google-services.json` is present.

## Build Release APK

```bash
./build_release.sh
```

Manual equivalent:

```bash
flutter build apk --release
```

## Verify Auth Flow

1. Launch app.
2. First launch should show Google sign-in gate.
3. After successful sign-in, app opens main menu.

## Troubleshooting

### `google-services.json not found`

Place the file at `android/app/google-services.json`.

### Google login starts but fails

- Enable Google provider in Firebase Auth.
- Add SHA-1 and SHA-256 certificates in Firebase project settings.
- Confirm package name is exactly `com.vrcoin.recycle_rush`.

### Build failures

```bash
flutter clean
flutter pub get
flutter analyze
flutter test
```

Then rerun `./build_dev.sh`.
