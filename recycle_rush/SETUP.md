# Recycle Rush - Setup Guide

This project now uses Firebase for auth and backend services.

## Prerequisites

- Flutter SDK 3.11.4 or later
- Dart SDK 3.11.4 or later
- Android SDK (API 21+)
- Java keytool (for SHA fingerprints)

## 1) Configure Firebase

Follow the complete guide in `FIREBASE_SETUP.md`.

Minimum required before running:
- Firebase project created
- Android app registered with package `com.vrcoin.recycle_rush`
- Google Sign-In enabled in Firebase Auth
- `android/app/google-services.json` downloaded from Firebase and added to the project

## 2) Install dependencies

```bash
flutter pub get
```

## 3) Run app

PowerShell (Windows):

```powershell
./build_dev.ps1
```

Bash:

```bash
./build_dev.sh
```

Both scripts validate that `android/app/google-services.json` exists.

## 4) Validate build health

```bash
flutter analyze
flutter test
```

## 5) Build release APK

```bash
./build_release.sh
```

Output:
- `build/app/outputs/flutter-apk/app-release.apk`

## Troubleshooting

### Missing `google-services.json`

- Add `android/app/google-services.json` from Firebase Console.

### Google Sign-In fails

- Ensure Google provider is enabled in Firebase Auth.
- Ensure SHA-1 and SHA-256 fingerprints are added in Firebase Android app settings.
- If OAuth consent is in testing mode, add your Google account as a test user.

### No device detected

```bash
flutter devices
```

Use Android Studio Device Manager for emulator, or enable USB debugging for physical devices.

## Notes

- Legacy backend environment variables are no longer required for app startup.
- Keep secrets out of repository files.
