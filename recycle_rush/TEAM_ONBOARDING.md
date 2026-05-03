# Recycle Rush - Team Onboarding Guide

Welcome to the Recycle Rush project! This guide will get you up to speed in 30 minutes.

## 1. Project Overview (5 min)

**Recycle Rush** is a mobile waste-sorting game built with Flutter + Flame.

**Key Facts:**
- **Platform**: Android (iOS possible in future)
- **Status**: Pre-launch, ready for Play Store submission
- **Backend**: Firebase (Auth + Cloud Firestore)
- **Target Devices**: Android 5.0+ (API 21+)
- **Code Language**: Dart

**Vision**: Educational game that teaches waste sorting while entertaining users with increasing difficulty and rewards (VRcoins).

## 2. Environment Setup (10 min)

### Requirements
- **Flutter 3.0+**: [Download](https://flutter.dev/docs/get-started/install)
- **Android SDK**: API 21+ (configure in Flutter)
- **Git**: Clone repository
- **IDE**: VS Code or Android Studio (recommended)

### Setup Steps

```bash
# 1. Clone the project
git clone <repo-url>
cd recycle_rush

# 2. Get Flutter dependencies
flutter pub get

# 3. Check if everything is working
flutter doctor

# 4. List connected devices
flutter devices

# 5. Run on emulator or device
flutter run
```

### First Run Notes
- You'll see Google Sign-In on app launch
- Use a test Google account (not your personal account)
- App saves data to Firebase (see credentials below)

## 3. Project Structure Tour (5 min)

```
lib/
├── main.dart                  ← START HERE
├── screens/                   ← App screens (Splash, Menu, Game)
├── game/                      ← Game engine & components
│   ├── recycle_rush_game.dart (Flame engine)
│   ├── components/            (Game objects: bins, waste items)
│   └── logic/                 (Game rules, scoring)
├── services/                  ← Backend & utilities
│   ├── auth_service.dart      (Firebase Auth)
│   ├── firestore_service.dart (Database)
│   └── audio_manager.dart     (Music & sound)
└── models/                    ← Data structures

assets/                        ← Images, audio, fonts
```

**Open `lib/main.dart` and trace:**
1. App initialization
2. AuthService setup
3. Navigation: Splash → Menu → Game

**Key insight:** Game loop runs in `lib/game/recycle_rush_game.dart` (Flame engine).

## 4. Firebase Setup (For Team Members)

### Your Credentials
Ask the project lead for:
- [ ] `google-services.json` (Firebase config)
- [ ] Access to Firebase Console
- [ ] Firebase project name

### Install google-services.json
1. Receive file from project lead
2. Place at: `android/app/google-services.json`
3. Never commit to git (in `.gitignore`)

### Test Firebase Connection
```bash
flutter run
# If Google Sign-In works, Firebase is connected!
```

## 5. Running the Game

### On Emulator
```bash
# List available emulators
flutter emulators

# Run app
flutter run
```

### On Real Device
1. Enable Developer Mode (Settings > About > tap Build 7 times)
2. Enable USB Debugging
3. Connect via USB cable
4. Run:
```bash
flutter run
```

### During Development
```bash
# Hot reload (Ctrl+R on Windows/Linux, Cmd+R on Mac)
# Keeps app running, reloads code changes instantly

# Full restart (Ctrl+Shift+R)
# Rebuilds everything, slower but catches more issues

# Kill app and restart
flutter run --release
```

## 6. Common Tasks

### I want to...

#### ...Change a color
Edit `lib/game/components/bin_component.dart`:
```dart
// Find: Color(0xFF1E88E5), // Blue
// Change to: Color(0xFFYourColor),
```

#### ...Add a new waste item
1. Edit `lib/models/waste_category.dart` — add enum
2. Edit `lib/game/logic/game_rules.dart` — add color mapping
3. Edit `lib/game/logic/wave_manager.dart` — add to waste pool

#### ...Change scoring
Edit `lib/game/logic/game_rules.dart`:
- `basePoints` — points per correct item
- `wrongSortPenalty` — points lost per mistake
- `difficultyMultiplier` — scaling by wave

#### ...Fix a bug
```bash
git checkout -b fix/bug-description
# Make changes
git add .
git commit -m "[fix] Brief description"
# Create pull request
```

#### ...Run tests
```bash
flutter test
# (Tests are in test/ directory)
```

## 7. Code Style

### Before committing
- [ ] Run `flutter analyze` (zero warnings target)
- [ ] Format code: `dart format lib/`
- [ ] Test on device (at least emulator)

### Commit messages
```
[TYPE] Brief description (50 chars max)

Optional detailed explanation.

Type: feat, fix, refactor, docs, test, chore
```

**Examples:**
```
[feat] Add wave difficulty scaling

Implemented exponential item spawn rate increase:
- Waves 1-3: 1/sec, 4-7: 1.5/sec, 8+: 2/sec
Improves difficulty progression curve.
```

```
[fix] Prevent bin overflow on small screens

Added size constraint check in BinComponent.
Tested on 5" and 6.5" devices.
```

## 8. Debugging

### View Console Logs
```bash
flutter run
# Logs appear in console, or use:
flutter logs
```

### Common Issues

**"google-services.json not found"**
- Make sure it's at `android/app/google-services.json`
- Run `flutter clean`, then `flutter pub get`

**"Google Sign-In fails"**
- Test on real device (emulator may not have Play Services)
- Check `google-services.json` is correct

**"Game runs slow"**
- Profile with: `flutter run --profile`
- Check Firebase Console for network delays

**"Audio doesn't play"**
- Check assets are listed in `pubspec.yaml`
- Test with: `flutter run -vv` (verbose)

### Enable Debug Mode
```bash
# Run with detailed logging
flutter run -vv

# Filter Firebase logs
flutter logs | grep firebase
```

## 9. Key Resources

| Resource | Link | Use For |
|----------|------|---------|
| Flutter Docs | https://flutter.dev | General Flutter questions |
| Flame Docs | https://flame.blue | Game engine help |
| Dart Docs | https://dart.dev | Dart language questions |
| Firebase Docs | https://firebase.google.com/docs | Backend help |
| GitHub Repo | [Ask lead] | Code, history, PRs |
| Firebase Console | [Ask lead] | Database, auth, logs |

## 10. Questions?

- **About gameplay**: Ask `[Game Designer Name]`
- **About code/architecture**: Ask `[Lead Developer Name]`
- **About Firebase/backend**: Ask `[Backend Lead Name]`
- **About assets/design**: Ask `[Designer Name]`

---

## Quick Checklist: Your First Day

- [ ] Fork/clone repo
- [ ] Run `flutter pub get`
- [ ] Receive `google-services.json` from lead
- [ ] Place it in `android/app/`
- [ ] Run `flutter run` on emulator
- [ ] See game launch and Google Sign-In work
- [ ] Explore code in `lib/main.dart`
- [ ] Find a small bug to fix (good first issue)
- [ ] Create a feature branch and commit

---

**Next Step:** Read `CLAUDE.md` for deep architecture details, or ask your team lead for specific tasks!

Good luck! 🎮

---

Last Updated: April 25, 2026
