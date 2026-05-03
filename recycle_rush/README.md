# Recycle Rush

A 2D waste-sorting reflex game for Android built with Flutter and Flame.

## Overview

Recycle Rush challenges players to sort falling waste into four bins:
- Recyclable
- Organic
- Hazardous
- Landfill

The project includes score/lives/combo gameplay, shop and inventory flows, first-launch Google sign-in, and premium-aware ad placeholders.

## Tech Stack

- Flutter 3.11+
- Flame 1.36+
- Firebase Auth (Google + Anonymous)
- Cloud Firestore
- Firebase Cloud Functions (callable endpoints)
- Shared Preferences

## Getting Started

### Prerequisites

- Flutter SDK 3.11+
- Android SDK (API 21+)
- Firebase project with Android app configured

### Setup

1. Follow `FIREBASE_SETUP.md`.
2. Add `android/app/google-services.json`.
3. Install packages:

```bash
flutter pub get
```

4. Run app:

```powershell
./build_dev.ps1
```

Or:

```bash
./build_dev.sh
```

## Project Structure

```text
lib/
├── game/              # Flame game and components
├── models/            # Data models
├── screens/           # Flutter screens
├── services/          # Auth, coins, subscription, ads
├── widgets/           # Reusable UI widgets
└── main.dart          # App bootstrap
```

## Build and Validation

Analyze and test:

```bash
flutter analyze
flutter test
```

Build release APK:

```bash
./build_release.sh
```

## Notes

- Firebase Android config file is required: `android/app/google-services.json`.
- First app launch requires Google sign-in.
- Some server operations have local fallback behavior for development, but production should rely on callable functions and secure backend validation.

## Documentation

**Start Here:**
- 📖 **`CLAUDE.md`** - Comprehensive project documentation (architecture, workflow, deployment)
- 🚀 **`TEAM_ONBOARDING.md`** - Quick 30-minute onboarding guide for new team members
- 🎮 **`PLAYSTORE_SUBMISSION.md`** - Step-by-step Google Play Store release checklist

**Technical Setup:**
- `FIREBASE_SETUP.md` - Full Firebase setup from scratch
- `SETUP.md` - Quick project setup
- `android/SETUP.md` - Android-focused setup

## Quick Start (For Developers)

```bash
# Clone and setup
git clone <repo-url>
cd recycle_rush
flutter pub get

# Get google-services.json from project lead
# Place it at: android/app/google-services.json

# Run on emulator/device
flutter run

# Or use helper script
./build_dev.sh       # Unix/Mac
./build_dev.ps1      # Windows PowerShell
```

**Want to know more?** → Start with `TEAM_ONBOARDING.md` for your first 30 minutes, then read `CLAUDE.md` for deep dives.

## Release Pipeline

**Before submitting to Play Store:**
1. Read `PLAYSTORE_SUBMISSION.md`
2. Configure Firestore security rules (see `FIREBASE_SETUP.md` section 13)
3. Test on real devices (minimum 2 phones)
4. Build signed APK: `./build_release.sh`
5. Follow Play Store checklist in `PLAYSTORE_SUBMISSION.md`
