---
name: Recycle Rush game project
description: Flutter waste-sorting mobile game with bright eco-friendly aesthetics, 4-bin system, and Firebase-backed auth/data services
type: project
---

Recycle Rush is a Flutter mobile game where players sort falling waste into 4 bins (Organic, Recyclable, Hazardous, Landfill). The current build uses Firebase for authentication and data storage.

Current Design:
- Visual Style: Bright, colorful eco-friendly theme
  - Sky blue gradient background with clouds, sun, and green shelf
  - Bright saturated bin colors: Blue (Recyclable), Green (Organic), Red (Hazardous), Grey (Landfill)
  - White card backgrounds for waste items with dark labels
- Gameplay: Survival mode (lives-based, no timer limit in classic mode; optional timer in timed mode)
- Audio: Integrated background music system with app lifecycle management
- Backend: Firebase Auth + Firestore + callable Cloud Functions (with safe client fallbacks)

Key Files:
- lib/main.dart - App entry point with Firebase initialization and AudioManager lifecycle
- lib/screens/main_menu_screen.dart - Main menu with PLAY/SHOP/Settings
- lib/screens/splash_screen.dart - Splash + first-launch auth gate routing
- lib/screens/first_launch_login_screen.dart - Mandatory first-launch Google sign-in UI
- lib/screens/game_screen.dart - Game wrapper with audio context management
- lib/game/recycle_rush_game.dart - Flame game engine
- lib/game/components/game_background.dart - Background rendering
- lib/game/components/waste_item.dart - Falling waste cards
- lib/game/components/bin_component.dart - Bin visuals and interactions
- lib/services/auth_service.dart - Firebase Auth and Google Sign-In integration
- lib/services/coin_service.dart - Coins/result submission/shop operations
- lib/services/subscription_service.dart - Premium status and subscription flows
- FIREBASE_SETUP.md - End-to-end Firebase setup instructions

Status:
- Game mechanics complete (sorting, lives, combos, score)
- Visual redesign complete (bright eco aesthetics)
- Audio system complete (background music + SFX)
- Main menu and navigation complete
- Firebase migration complete in app runtime path
- Firestore security rules and server validation should be finalized before production launch

Build for APK:
```bash
flutter build apk --release
```
