# Recycle Rush - Project Documentation

## Project Overview
**Recycle Rush** is a Flutter-based waste-sorting mobile game with a dark neon aesthetic. Players sort waste items into 4 bins (Blue, Green, Red, Grey) in survival mode with increasing difficulty. The game integrates with a VRcoin ecosystem for rewards and monetization, powered by Firebase backend.

- **Platform**: Android (Flutter)
- **Engine**: Flame 2D game engine
- **State Management**: Provider/GetX
- **Backend**: Firebase (Auth + Firestore)
- **Monetization**: Razorpay (payments), In-App Purchase
- **Target**: Google Play Store
- **Min SDK**: Android 21

---

## Quick Start

### Prerequisites
- Flutter 3.0+ with Dart
- Android SDK (API 21+)
- Git

### Setup
```bash
# Clone the repository
git clone <repo-url>
cd recycle_rush

# Get dependencies
flutter pub get

# Set up environment variables (see .env.example)
# You'll need Supabase credentials - ask project lead

# Run on Android device/emulator
flutter run
```

### Build Release APK
```bash
# Build with Firebase Google Sign-In Server Client ID
# Extract from android/app/google-services.json or use build_release.sh
flutter build apk --release \
  --dart-define=GOOGLE_SIGN_IN_SERVER_CLIENT_ID=<your-web-client-id>

# Output: build/app/outputs/flutter-apk/app-release.apk

# Helper script available:
./build_release.sh
```

### Build Windows (Development)
```bash
flutter run -d windows
# Note: Firebase warnings about missing PDB files can be ignored in dev
```

---

## Architecture

### Project Structure
```
lib/
├── main.dart                          # App entry point, AudioManager init
├── screens/
│   ├── splash_screen.dart             # Logo animation (1.5s)
│   ├── main_menu_screen.dart          # PLAY, SHOP, Settings buttons
│   ├── game_screen.dart               # Main game UI + game engine
│   └── settings_screen.dart           # Audio toggles, about info
├── game/
│   ├── recycle_rush_game.dart         # Flame game engine main class
│   ├── components/
│   │   ├── bin_component.dart         # 4 colored trash bins (interactive)
│   │   ├── waste_item.dart            # Falling waste items (draggable)
│   │   ├── game_background.dart       # Sky, sun, clouds, green shelf
│   │   ├── score_display.dart         # Points, multiplier, wave info
│   │   └── particle_effect.dart       # Success/failure animations
│   ├── overlays/
│   │   ├── hud_overlay.dart           # Game HUD (pause, score, timer)
│   │   ├── game_over_overlay.dart     # Final score, retry button
│   │   └── tutorial_overlay.dart      # First-time player guide
│   └── logic/
│       ├── game_rules.dart            # Scoring, difficulty progression
│       ├── wave_manager.dart          # Wave/round management
│       └── collision_manager.dart     # Bin-item interactions
├── services/
│   ├── audio_manager.dart             # Music & SFX lifecycle management
│   ├── auth_service.dart              # Firebase Auth + Google Sign-In
│   ├── firestore_service.dart         # Firestore backend API calls
│   ├── vrcoin_manager.dart            # In-game currency logic
│   └── analytics_service.dart         # Firebase Analytics
├── models/
│   ├── player.dart                    # Player profile data
│   ├── game_session.dart              # Current game state
│   ├── leaderboard_entry.dart         # Leaderboard data
│   └── waste_category.dart            # Waste types & properties
└── assets/
    ├── images/
    │   ├── ui/ecoplay_logo.png        # Splash screen logo
    │   ├── bins/                      # Bin graphics
    │   └── waste/                     # Waste item graphics
    ├── audio/
    │   ├── menu_background.wav        # 30s loop (steel drum)
    │   ├── background.wav             # 30s loop (upbeat game version)
    │   ├── correct.wav                # Successful sort sound
    │   ├── wrong.wav                  # Wrong bin sound
    │   └── [8 more SFX files]
    └── fonts/                         # Custom fonts

pubspec.yaml                           # Dependencies
```

### Key Components

#### 1. **GameBackground** (`lib/game/components/game_background.dart`)
- Sky gradient (light blue → pale blue)
- Animated sun with glow rings (upper right)
- Two fluffy white clouds
- Green curved shelf (behind bins)
- Renders behind all game objects

#### 2. **BinComponent** (`lib/game/components/bin_component.dart`)
- 4 interactive waste bins with bright colors:
  - Blue (#1E88E5) - Paper/Cardboard
  - Green (#43A047) - Organic
  - Red (#E53935) - Non-recyclable
  - Grey (#78909C) - Metal/Glass
- 50% emoji size (large icons)
- Smooth idle animation (2.5% scale pulse)
- Detects collision with waste items

#### 3. **WasteItem** (`lib/game/components/waste_item.dart`)
- Draggable items falling from top
- White card background with soft shadow
- Emoji (54% card size) + dark green label at bottom
- Physics: gravity, rotation, collision detection
- Properties: category, points, difficulty multiplier

#### 4. **AudioManager** (`lib/services/audio_manager.dart`)
- Manages app lifecycle (WidgetsBindingObserver)
- Context-aware: different music for menu vs game
- Stops audio when app backgrounded
- Resumes correct music on foreground
- Preloads all 12 audio files on startup
- Music loops seamlessly (30s clips)

#### 5. **HUDOverlay** (`lib/game/overlays/hud_overlay.dart`)
- Frosted glass styling with glassmorphism effect
- Real-time score, multiplier, wave counter
- Pause button (opens pause menu)
- Timer for current wave/level

### Game Rules

**Scoring System:**
- Correct sort: `base_points × difficulty_multiplier × current_wave`
- Wrong sort: -50 points
- Missed item (bottom of screen): -100 points

**Difficulty Progression:**
- Waves 1-3: 1 item/second
- Waves 4-7: 1.5 items/second
- Waves 8+: 2 items/second (accelerating)

**Waste Categories:**
- Paper/Cardboard → Blue
- Organic → Green
- Non-recyclable → Red
- Metal/Glass → Grey

---

## Current Status

### ✅ Completed
- [x] Game screen redesign (GameBackground, WasteItem, BinComponent)
- [x] Screen structure (Splash → Menu → Game)
- [x] Audio system with lifecycle management
- [x] Firebase Auth setup (Google Sign-In)
- [x] Cloud Firestore integration
- [x] All visual assets created

### ⚠️ In Progress / TODO
- [ ] Firestore security rules configuration for production (see FIREBASE_SETUP.md)
- [ ] Play Store submission preparation (screenshots, descriptions)
- [ ] Cross-device testing (Samsung, Pixel, budget devices)
- [ ] Analytics integration (Firebase Analytics setup)
- [ ] Monetization testing (Razorpay, In-App Purchase)
- [ ] Build signed APK and test on real devices

### Known Issues
- **Firebase PDB warnings** (Windows debug build): Safe to ignore, debug info files not critical
- **Google Sign-In**: Requires `google-services.json` in android/app/ and serverClientId dart-define
- **Audio preload**: All audio files loaded at startup (~2-3MB RAM) — monitor on low-end devices
- **Touch input**: Android 12+ gesture navigation may interfere with drag-and-drop
- **Firestore**: Security rules are initially open—configure RLS-equivalent rules before production

---

## Development Workflow

### Branch Strategy
- `main` - Production-ready code, merged PRs only
- `develop` - Active development, all features branch from here
- Feature branches: `feature/game-redesign`, `feature/leaderboard`, etc.
- Hotfix branches: `hotfix/audio-crash` for critical bugs

### Commit Message Format
```
[TYPE] Brief description (50 chars max)

Optional detailed explanation. Reference issue #123 if applicable.

Type: feat, fix, refactor, docs, test, chore
```

Example:
```
[feat] Add wave difficulty scaling to waste item spawn rate

Implemented exponential scaling for item spawn rate:
- Waves 1-3: 1 item/sec
- Waves 4-7: 1.5 items/sec  
- Waves 8+: 2 items/sec

Fixes #45
```

### Testing Checklist Before Commit
- [ ] Game runs without crashes
- [ ] Audio plays (menu music, SFX)
- [ ] Items fall and can be dragged
- [ ] Scoring works correctly
- [ ] Bins accept correct items only
- [ ] Game over triggers after 3 misses
- [ ] Settings persist across restarts

### Code Style
- Follow Dart conventions (effective-dart.dev)
- Use `const` constructors where possible
- Prefer `final` over `var` for clarity
- Comment non-obvious game logic

---

## Deployment

### Play Store Release Checklist
- [ ] Update version in `pubspec.yaml` (e.g., 1.0.0+1)
- [ ] Test APK on real device (at least 2 different phones)
- [ ] Verify Firestore security rules are configured (see FIREBASE_SETUP.md)
- [ ] Create Play Store account / app listing
- [ ] Prepare screenshots (5-8 images, 1440x2560)
- [ ] Write app description, privacy policy
- [ ] Set content rating (ESRB: Everyone)
- [ ] Ensure `google-services.json` is in `android/app/`
- [ ] Build signed APK (helper script provided):
  ```bash
  ./build_release.sh
  # Script extracts web client ID from google-services.json automatically
  ```
- [ ] Upload to Play Store (may take 2-3 hours for review)
- [ ] Monitor Firebase console for crashes and errors

### Security Notes
- ✅ `google-services.json` should be in `.gitignore` (contains API keys)
- ✅ Sensitive operations (payments, data access) use Firestore security rules
- ✅ Google Sign-In requires serverClientId from Firebase project
- ⚠️ Configure Firestore security rules before production release (see FIREBASE_SETUP.md)
- ⚠️ Never commit `google-services.json` to git — distribute securely to team

### Environment Variables
```bash
# .env (not tracked in git)
# These are injected during build via --dart-define or build scripts
GOOGLE_SIGN_IN_SERVER_CLIENT_ID=<from-google-services.json>
```

### Firebase Configuration
- `google-services.json` is required and must be placed at `android/app/google-services.json`
- Download from Firebase Console > Project Settings > Android app
- Never commit to git (add to `.gitignore`)

---

## For New Contributors

### Getting Oriented (10 min)
1. Read this file from start to "Architecture" section
2. Clone repo, run `flutter pub get`, run on emulator
3. Open `lib/main.dart` — trace app flow: Splash → Menu → Game
4. Explore `lib/game/components/` — understand 3 main game objects

### Common Tasks

**Add a new waste category:**
1. Edit `lib/models/waste_category.dart` — add new enum
2. Edit `lib/game/logic/game_rules.dart` — add mapping to bin color
3. Add emoji + label in `lib/game/components/waste_item.dart`
4. Update waste pool in `lib/game/logic/wave_manager.dart`

**Adjust game difficulty:**
1. Edit `lib/game/logic/game_rules.dart` — modify spawn rates
2. Edit scoring multipliers in same file
3. Test in game: run 3-4 waves to validate feel

**Add a new screen:**
1. Create `lib/screens/new_screen.dart` extending `StatelessWidget`
2. Add to navigation in `lib/screens/main_menu_screen.dart`
3. Update audio context in `lib/services/audio_manager.dart` if needed

**Fix a bug:**
1. Create branch: `git checkout -b fix/bug-description`
2. Write minimal reproducible test case
3. Fix the issue
4. Test on device
5. Create PR with detailed description

### Useful Commands
```bash
flutter clean          # Clear build artifacts
flutter pub get        # Update dependencies
flutter analyze        # Code quality check
flutter test           # Run unit tests
flutter devices        # List connected devices
```

### Resources
- Flame 2D Documentation: `flame.blue`
- Flutter Docs: `flutter.dev`
- Dart Effective Dart: `effective-dart.dev`
- GetX Documentation: `github.com/jonataslaw/getx`

### Questions? Contact
- Project Lead: [Add name/email]
- Backend (Supabase): [Add contact]
- Design Assets: [Add contact]

---

## Key Files & Their Purpose

| File | Purpose | Last Updated |
|------|---------|--------------|
| `lib/main.dart` | App entry, AudioManager lifecycle | Apr 2026 |
| `lib/game/recycle_rush_game.dart` | Flame game engine core | Apr 2026 |
| `lib/game/components/bin_component.dart` | Trash bins (interactive) | Apr 2026 |
| `lib/game/components/waste_item.dart` | Falling waste items | Apr 2026 |
| `lib/game/components/game_background.dart` | Visual background | Apr 2026 |
| `lib/services/audio_manager.dart` | Music + SFX + lifecycle | Apr 2026 |
| `lib/services/supabase_service.dart` | Backend API | Apr 2026 |
| `pubspec.yaml` | Dependencies | Apr 2026 |

---

## Notes for Next Sessions

- **APK size**: Expected ~55-60MB (Firebase + Flame + assets) — monitor with new features
- **Audio performance**: All files preloaded at startup (~2-3MB RAM) — acceptable on Android 21+
- **Firebase setup**: Ensure `google-services.json` is updated and never committed to git
- **Firestore security rules**: Must be configured before user data is stored (see FIREBASE_SETUP.md section 13)
- **Google Sign-In**: Test on real device (emulator may have issues with Play Services)
- **Play Store review**: Expect 2-3 hours to 1 week for review process
- **Analytics**: Consider setting up Firebase Analytics events for user behavior tracking

---

**Last Updated**: April 25, 2026  
**Version**: 0.1.0  
**Status**: Ready for initial testing & Play Store preparation (Firebase/Firestore security rules pending)  
**Backend**: Firebase Auth + Cloud Firestore  
**Next Major Task**: Configure Firestore security rules, build signed APK, test on real devices
