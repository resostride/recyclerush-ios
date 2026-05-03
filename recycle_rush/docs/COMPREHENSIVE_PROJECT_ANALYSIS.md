# Recycle Rush — Comprehensive Project Analysis

**Project:** Recycle Rush v0.1.0  
**Type:** Flutter 2D Mobile Game with Flame Engine  
**Purpose:** Eco-awareness waste sorting game with VRcoin ecosystem integration  
**Target:** Android/iOS (Portrait mode only)  
**Status:** MVP Complete (APK built and ready for Play Store)

---

## 1. Project Overview

### 1.1 Core Concept
Recycle Rush is a reflex-based waste sorting game where players:
- **Sort falling waste items** into 4 color-coded bins (Recyclable, Organic, Hazardous, Landfill)
- **Survive with 5 lives** by avoiding incorrect sorts and missed items
- **Build combos** for score multipliers (1x, 1.5x at 5-streak, 2x at 10-streak, 3x at 15-streak)
- **Earn VRcoins** based on score, accuracy, and combo performance
- **Play two modes:** Classic (unlimited time, lives-based) or Timed (60s countdown)

### 1.2 Architecture Pattern
**Layered Architecture** with clear separation:
- **UI Layer** (Screens): Splash, Main Menu, Game Screen, Settings, Shop, Results
- **Game Layer** (Flame Engine): Core game logic, components, managers
- **Data Layer** (Models): GameStats, ItemData, WasteCategory, Profile
- **Service Layer**: Auth, Coin tracking, Offline queue, Supabase integration
- **Design System**: Eco-aware color tokens (EC class), custom widgets (NeonButton)

### 1.3 Technology Stack
| Layer | Technology | Purpose |
|-------|-----------|---------|
| **Framework** | Flutter 3.11.4+ | Cross-platform mobile development |
| **Game Engine** | Flame 1.36.0 | 2D sprite rendering and physics |
| **Audio** | FlameAudio 2.12.0 | Background music and SFX playback |
| **Backend** | Supabase 2.12.2 | User auth, leaderboards, data sync |
| **Auth** | Google Sign-In 7.2.0 | OAuth authentication with Google |
| **Local Storage** | SharedPreferences 2.5.5 | Offline cache and settings |
| **Network** | Connectivity Plus 7.1.0 | Network status detection |
| **Fonts** | GoogleFonts 8.0.2 | Typography system |

---

## 2. File Structure & Architecture

### 2.1 Complete File Inventory (37 Dart Files)

#### **Configuration (1 file)**
```
lib/config/
├── supabase_config.dart          — Supabase URL & anon key from environment variables
```

#### **Design System (1 file)**
```
lib/design/
├── eco_colors.dart               — EC class: 58 color tokens for eco theme
```

#### **Game Core (20 files)**
```
lib/game/
├── recycle_rush_game.dart        — Main Flame game engine (extends FlameGame)
├── components/
│   ├── bin_component.dart        — Recycling bin with gradient, animations, emoji
│   ├── game_background.dart      — Sky, clouds, sun, green shelf rendering
│   ├── waste_item.dart           — Falling items with drag interaction
│   ├── item_spawner.dart         — Timer-based item spawn controller
│   ├── sparkle_particle.dart     — Particle effects for correct sorts
│   ├── layout_debug_overlay.dart — Debug visualization (optional)
├── managers/
│   ├── audio_manager.dart        — Singleton: BGM/SFX, lifecycle management
│   ├── combo_tracker.dart        — Streak tracking, multiplier calculation
│   ├── difficulty_manager.dart   — Spawn interval & fall speed progression
│   ├── lives_manager.dart        — Life counter (5 max) with loss tracking
│   ├── score_manager.dart        — Points calculation with multiplier
├── models/
│   ├── waste_category.dart       — Enum: Recyclable, Organic, Hazardous, Landfill
│   ├── item_data.dart            — ItemData class + ItemDatabase (20 waste types)
├── overlays/
│   ├── hud_overlay.dart          — In-game HUD: score, combo, lives, timer, pause
│   ├── pause_overlay.dart        — Pause menu
│   ├── game_over_overlay.dart    — Game over screen with stats
├── layout/
│   ├── game_layout.dart          — Responsive layout calculations
```

#### **Models (4 files)**
```
lib/models/
├── game_stats.dart               — GameStats: score, accuracy, combo, items_sorted
├── inventory_item.dart           — User inventory tracking
├── profile.dart                  — User profile data structure
├── shop_item.dart                — Shop item definition (power-ups, cosmetics)
```

#### **Screens (7 files)**
```
lib/screens/
├── splash_screen.dart            — EcoPlay Studios logo splash (2800ms animation)
├── main_menu_screen.dart         — Main menu with PLAY/SHOP/Settings + earth logo
├── game_screen.dart              — Game wrapper + Flame GameWidget + audio context
├── settings_screen.dart          — Audio settings (music/SFX toggles) + about
├── shop_screen.dart              — Power-ups and cosmetic items marketplace
├── results_screen.dart           — Game over results with coin rewards
├── design_showcase_screen.dart   — Optional design preview (for testing)
```

#### **Services (3 files)**
```
lib/services/
├── auth_service.dart             — Supabase OAuth (Google) + anonymous auth singleton
├── coin_service.dart             — VRcoin currency system (earn, spend, balance)
├── offline_queue.dart            — Offline event queue for async data sync
```

#### **Widgets (2 files)**
```
lib/widgets/
├── neon_button.dart              — Cartoony 3D button with raised shadow, bounce animation
├── game_widgets.dart             — CoinDisplay, LifeIndicator, ComboDisplay
```

#### **App Entry (1 file)**
```
lib/main.dart                      — RecycleRushApp: Material app setup, AudioManager init
```

---

## 3. Core Game Systems

### 3.1 Game Flow State Machine

```
┌──────────────┐
│  SplashScreen│  2800ms animation → auto-navigate
└──────┬───────┘
       │
       ↓
┌──────────────────┐
│  MainMenuScreen  │  PLAY button → show mode selection
│  - Play Button   │
│  - Shop Button   │
│  - Settings      │
└──────┬───────────┘
       │
       ├──→ GameMode.Classic
       │       └──→ ┌─────────────────────┐
       │           │  GameScreen (Flame) │
       │           │  Lives: 5, no timer │
       │           └──────┬──────────────┘
       │                  ↓
       │           ┌──────────────────┐
       │           │  Game Playing    │
       │           │  - Spawn items   │
       │           │  - Player drags  │
       │           │  - Sort → score  │
       │           └──────┬───────────┘
       │                  ↓
       │           ┌──────────────────┐
       │           │  Lives Depleted? │  YES  → GameOverOverlay
       │           └──────┬───────────┘
       │                  │ NO (pause/resume)
       │                  ↓
       │           ┌──────────────────┐
       │           │ ResultsScreen    │
       │           │ Display coins    │
       │           │ Back to menu?    │
       │           └──────────────────┘
       │
       └──→ GameMode.Timed
               └──→ [same flow with 60s countdown]
       
       │
       ├──→ ShopScreen
       │   - Buy power-ups
       │   - Cosmetics
       │   - Back to menu
       │
       └──→ SettingsScreen
           - Audio on/off
           - About info
           - Back to menu
```

### 3.2 Lifecycle Management

#### **App Lifecycle**
- **onCreate** → `AudioManager.init()` (register WidgetsBindingObserver)
- **onResumed** → Resume context music (menu or game)
- **onPaused** → Pause all audio
- **onDetached** → Stop all audio

#### **Screen Lifecycle**
- **SplashScreen** → Auto-fade to MainMenuScreen after 2800ms
- **MainMenuScreen** → AudioManager.enterMenuContext() (starts menu BGM)
- **GameScreen.initState** → AudioManager.enterGameContext() (switches to game music)
- **GameScreen.dispose** → AudioManager.leaveGameContext() (resumes menu music)

### 3.3 Game Tick & Update Loop

```
RecycleRushGame extends FlameGame:
  
  onLoad():
    ├─ Initialize managers (ComboTracker, ScoreManager, LivesManager, DifficultyManager)
    ├─ Preload audio (AudioManager.preload())
    ├─ Add GameBackground to world
    ├─ Add ItemSpawner component
    ├─ Call _startGame()
    │  └─ Reset all managers
    │  └─ Start ItemSpawner
    │  └─ Show HUD overlay
    └─ Return

  update(dt):
    ├─ Update DifficultyManager (elapsedTime += dt)
    ├─ Check if timed mode: update _timeRemainingSeconds
    │  ├─ If <= 0: call _endGame(GameOverReason.timeUp)
    │  └─ Announce time changes every second
    └─ Return
  
  ItemSpawner.update(dt):
    ├─ _timeSinceLastSpawn += dt
    ├─ If _timeSinceLastSpawn >= spawnInterval:
    │  ├─ Pick random item from ItemDatabase
    │  ├─ Calculate spawn position (randomized X, top Y)
    │  ├─ Create WasteItem with current fallSpeed
    │  └─ Add to game.world
    └─ Return
  
  WasteItem.update(dt):
    ├─ If dragging: update position from drag events
    ├─ Else: position.y += fallSpeed * dt (gravity)
    ├─ Check if below visible rect: call _onMissed()
    └─ Return
  
  On Drag Events:
    ├─ onDragStart: scale up 1.18x, raise priority
    ├─ onDragUpdate: clamp position to screen bounds
    ├─ onDragEnd:
    │  ├─ Check overlap with all BinComponent.dropTargetRect
    │  ├─ If correct: game.onCorrectSort(this, bin)
    │  ├─ If wrong: game.onWrongSort(this, bin)
    │  └─ Scale down to 0.0, remove from parent
    └─ Return
```

### 3.4 Score & Combo System

#### **ComboTracker**
- **_currentStreak:** Increments on correct sorts, resets on wrong sorts
- **_maxCombo:** Maximum streak achieved in session
- **Multiplier Tiers:**
  - 0-4 streak: 1.0x
  - 5-9 streak: 1.5x
  - 10-14 streak: 2.0x
  - 15+ streak: 3.0x
- **Milestone Detection:** Returns true when hitting 5, 10, or 15-streak (triggers combo SFX)

#### **ScoreManager**
- **Base Points:** 100 points per sort
- **Formula:** `points = 100 * currentMultiplier` (rounded down to int)
- **Accuracy:** `(correctSorts / totalSorts) * 100%`
- **Tracked Metrics:** totalScore, correctSorts, totalSorts, accuracy

#### **Coin Calculation** (GameStats.estimatedCoinsEarned)
```
baseCoins = score ÷ 100
accuracyBonus = accuracy × 0.5 (floored)
comboBonus = maxCombo × 2
total = baseCoins + accuracyBonus + comboBonus
```
*Server recalculates for final record to prevent cheating.*

### 3.5 Difficulty Progression

#### **DifficultyManager**
Implements smooth linear interpolation over 120 seconds:

| Metric | Start | End | Duration |
|--------|-------|-----|----------|
| **Spawn Interval** | 2.0s | 0.5s | 120s |
| **Fall Speed** | 120 px/s | 360 px/s | 120s |
| **Item Complexity** | Level 0 (12 easy items) | Level 1+ (20 items) | 30s & 60s thresholds |

Formula: `value = lerp(start, end, (elapsedTime / 120).clamp(0, 1))`

---

## 4. Audio System

### 4.1 AudioManager Architecture

**Type:** Singleton with WidgetsBindingObserver

**Enum: _AudioContext**
- `none` — No music playing
- `menu` — Menu background music
- `game` — Game background music

**Key State Variables**
- `_musicEnabled` (default: true)
- `_sfxEnabled` (default: true)
- `_currentContext` (_AudioContext.none)
- `_player` (FlameAudio player)

### 4.2 Audio Files (Generated)

#### **Background Music (30s loops)**
- `assets/audio/music/menu_background.wav`
  - 95 BPM, A major pentatonic (C4-A5)
  - Steel drum melody + ukulele chords + bell accents
  - High-pass filtered at 150Hz
  - Fade in 0.6s, fade out 1.0s
  - Volume: 0.45

- `assets/audio/music/background.wav`
  - 100 BPM, G major pentatonic
  - Similar synthesis to menu music (more upbeat)
  - Volume: 0.50

#### **Sound Effects (10 files)**
| File | Event | Volume | Duration |
|------|-------|--------|----------|
| `correct.ogg` | Correct sort | 0.7 | ~300ms |
| `wrong.ogg` | Wrong sort | 0.7 | ~400ms |
| `combo.ogg` | Combo milestone (5/10/15) | 0.8 | ~500ms |
| `pickup.ogg` | Item picked up | 0.5 | ~150ms |
| `gameover.ogg` | Game over | 0.7 | ~1s |
| `life_lost.ogg` | Life penalty | 0.6 | ~300ms |
| `item_missed.ogg` | Item fell off screen | 0.6 | ~200ms |
| `shop_purchase.ogg` | Shop transaction | 0.6 | ~400ms |
| `ui_click.ogg` | Button pressed | 0.5 | ~100ms |
| `game_start.ogg` | Game start | 0.7 | ~500ms |

### 4.3 Audio Context Management

#### **Context Flow**
```
enterMenuContext():
  - Set _currentContext = _AudioContext.menu
  - Stop game music if playing
  - Play menu BGM loop (if _musicEnabled)

enterGameContext():
  - Set _currentContext = _AudioContext.game
  - Stop menu music
  - Play game BGM loop (if _musicEnabled)

leaveGameContext():
  - Set _currentContext = _AudioContext.none
  - Stop game music
  - Resume menu music if was playing before (smart resume)
```

#### **App Lifecycle Hook**
```
didChangeAppLifecycleState(state):
  - resumed: Resume _currentContext music
  - paused: Pause all audio
  - detached: Stop all audio
  - hidden: Pause all audio
```

### 4.4 SFX Playback Methods
- `playCorrectSort()` — Plays correct.ogg (0.7 volume)
- `playWrongSort()` — Plays wrong.ogg (0.7 volume)
- `playComboMilestone()` — Plays combo.ogg (0.8 volume)
- `playPickup()` — Plays pickup.ogg (0.5 volume)
- `playGameOver()` — Plays gameover.ogg (0.7 volume)
- `playLifeLost()` — Plays life_lost.ogg (0.6 volume)
- `playItemMissed()` — Plays item_missed.ogg (0.6 volume)
- `playShopPurchase()` — Plays shop_purchase.ogg (0.6 volume)
- `playUiClick()` — Plays ui_click.ogg (0.5 volume)
- `playGameStart()` — Plays game_start.ogg (0.7 volume)

---

## 5. Data Models & Type Definitions

### 5.1 Game Models

#### **WasteCategory** (enum)
```dart
enum WasteCategory { recyclable, organic, hazardous, landfill }

// Extension properties:
- displayName: "Recyclable" | "Organic" | "Hazardous" | "Landfill"
- colorValue: 0xFF2196F3 (blue) | 0xFF2E7D32 (green) | 0xFFC62828 (red) | 0xFF424242 (grey)
```

#### **ItemData** (class)
```dart
class ItemData {
  String name;           // e.g., "Plastic Bottle"
  WasteCategory category;
  String spritePath;     // asset path
}
```

#### **ItemDatabase** (static)
- **20 Total Items** (5 per category)
- Complexity-based filtering:
  - Level 0: First 3 items per category (12 items)
  - Level 1+: All 20 items

**Items by Category:**
- **Recyclable (5):** Plastic Bottle, Aluminum Can, Newspaper, Cardboard Box, Glass Jar
- **Organic (5):** Banana Peel, Apple Core, Eggshell, Coffee Grounds, Leaf
- **Hazardous (5):** Battery, Paint Can, Light Bulb, Spray Can, Motor Oil
- **Landfill (5):** Styrofoam, Chip Bag, Diaper, Broken Ceramic, Rubber Band

#### **GameStats** (class)
```dart
class GameStats {
  int score;
  double accuracy;       // 0.0 to 100.0
  int maxCombo;
  int itemsSorted;
  String gameType;       // "recycle_rush" or "recycle_rush_timed"
  
  // Computed:
  int estimatedCoinsEarned;  // calculated by formula
  Map<String, dynamic> toJson();
}
```

### 5.2 User Models

#### **Profile** (class)
```dart
class Profile {
  String userId;
  String username;
  int totalCoins;
  int totalScore;
  DateTime createdAt;
  // ... leaderboard tracking
}
```

#### **InventoryItem** (class)
- Tracks user power-ups and cosmetics
- Links to ShopItem via item_id
- Quantity tracking for consumables

#### **ShopItem** (class)
```dart
class ShopItem {
  String id;
  String name;
  int priceCoins;
  String type;           // "power_up" or "cosmetic"
  String description;
}
```

---

## 6. UI Components & Screens

### 6.1 Screen Hierarchy

#### **SplashScreen** (StatefulWidget)
- **Purpose:** EcoPlay Studios logo animation
- **Animation:** 2800ms total
  - 0-280ms: Fade in + scale 0.85→1.0
  - 280-2400ms: Hold at full opacity
  - 2400-2800ms: Fade out
- **Auto-navigation:** PageRouteBuilder with 400ms FadeTransition to MainMenuScreen
- **Background:** Pure black
- **Logo:** 240×240 SizedBox, centered

#### **MainMenuScreen** (StatefulWidget)
- **Purpose:** Game mode selection + navigation hub
- **Animations:**
  - Logo scale bounce (1200ms) with elasticOut curve
  - Text fade + slide (800ms)
  - Buttons fade + slide (600ms)
- **Background:** Eco gradient + floating leaves (🍃)
- **Components:**
  - Earth globe (🌍) with elastic pulse
  - Title: "RECYCLE RUSH!" (white + lime green highlight)
  - Tagline: "🌍 Sort waste, save the world!"
  - PLAY button → mode selection modal (Classic/Timed)
  - SHOP button → ShopScreen
  - Settings button → SettingsScreen
  - About button → snackbar "Coming soon!"
- **Audio:** enterMenuContext() on initState

#### **GameScreen** (StatefulWidget)
- **Purpose:** Flame game host + overlay management
- **Core:** FlameGame widget hosting RecycleRushGame instance
- **Overlays:**
  - `hud` — Always visible, shows score/combo/lives/timer
  - `pause` — Shows on pause button press
  - `gameOver` — Shows when lives reach 0 (classic) or timer reaches 0 (timed)
- **Audio:** enterGameContext() on initState → leaveGameContext() on dispose
- **Game Modes:**
  - Classic: 5 lives, no timer
  - Timed: 60s countdown, lives don't deplete

#### **SettingsScreen** (StatefulWidget)
- **Purpose:** Audio configuration
- **Background:** Green forest eco theme
- **Components:**
  - Music toggle (🎵) → AudioManager.toggleMusic()
  - SFX toggle (🔔) → AudioManager.toggleSfx() (plays confirm sound)
  - About section with eco information
  - Back button (pop navigation)
- **Theme:** Light with white cards on green background

#### **ShopScreen** (StatefulWidget)
- **Purpose:** Power-ups and cosmetic marketplace
- **Navigation:** From MainMenuScreen SHOP button
- **Features:**
  - Display available items (power-ups, cosmetics)
  - Coin balance display
  - Purchase flow with confirmation
  - Inventory management

#### **ResultsScreen** (StatefulWidget)
- **Purpose:** Game over results display
- **Metrics Shown:**
  - Final score
  - Accuracy percentage
  - Max combo
  - Items sorted
  - Coins earned
  - Breakdown by category
- **Navigation:** Back to MainMenuScreen

### 6.2 Custom Widgets

#### **NeonButton** (StatefulWidget)
- **Visual:** Cartoony 3D button with raised shadow effect
- **Interaction:** Bounce on press (scale effect)
- **Customization:**
  - `text` — Button label
  - `onPressed` — Callback
  - `color` — Base button color (auto-darkens for shadow)
  - `width` / `height` — Dimensions
  - `fontSize` — Text size
  - `icon` — Optional icon
- **Text Color:** Auto-determined (dark if light color, white if dark)
- **Animation:** AnimatedContainer on press (80ms bounce)

#### **LifeIndicator** (from game_widgets.dart)
- Displays user lives as red hearts (❤️)
- Color: #E53935 (red)
- Shows count (e.g., "❤️ 5")

#### **ComboDisplay** (from game_widgets.dart)
- Shows current streak
- Displays multiplier (1.0x, 1.5x, 2.0x, 3.0x)
- Highlight when milestone hit

#### **CoinDisplay** (from game_widgets.dart)
- Shows current coin balance
- Icon: 💰
- Color: #FFB300 (gold)

---

## 7. Game Components (Flame Engine)

### 7.1 BinComponent

**Type:** PositionComponent with HasGameReference

**Rendering:** Custom Canvas-based (no sprite)
- **Colors:** Bright saturated palette via EC.binColorsFor()
  - Recyclable: Blue #42A5F5
  - Organic: Green #66BB6A
  - Hazardous: Orange #FF7043
  - Landfill: Blue-grey #90A4AE
- **Structure:**
  - Drop shadow (blurred, translucent)
  - Gradient body (light→dark diagonal)
  - Rounded border (14px radius)
  - Lid with shine highlight
  - Arch handle (3-layer stroke for depth)
  - Emoji centered in body (50% of bin width)
  - Label below emoji (uppercase, white, shadowed)

**Animations:**
- **Idle:** Subtle scale pulse (2.5%, 1.2s+offset, infinite easeInOut)
- **Hazardous glow:** Pulsing radial glow using sin(glowPulse)
- **Correct drop:** Golden flash + scale bounce to 1.15x (100ms), back to 1x (150ms)
- **Wrong drop:** Red flash + horizontal shake (±8px, 5 repeats of 50ms)

**Drop Target:** Inflated rect around bin body (size.y × 0.10 extra on each side)

**State Variables:**
- `_glowPulse` — Oscillates for hazardous glow
- `_isWrongFlash` — Red overlay flag
- `_isCorrectFlash` — Golden overlay flag

### 7.2 WasteItem

**Type:** PositionComponent with DragCallbacks, HasGameReference

**Visual Rendering:** Custom Canvas-based
- **Card:** White background (#FFFFFF, 0.93 alpha), 14px border radius
- **Drop Shadow:** Dark translucent (#28000000) with blur
- **Border:** Subtle dark outline (#22000000, 1px)
- **Content:**
  - Emoji (44px)
  - Item name label (7.5px font, dark green #2E5E2E)

**Interaction (Drag):**
- **onDragStart:** Scale 1.18x, raise priority to 100, play pickup SFX
- **onDragUpdate:** Move with drag delta, clamp to screen bounds
- **onDragEnd:**
  - Check overlap with BinComponent.dropTargetRect
  - If matches itemData.category → call game.onCorrectSort()
  - Else → call game.onWrongSort()
  - Scale down to 0.0 and remove (200-300ms animation)

**Gravity:**
- Falls at `fallSpeed` pixels per second (from DifficultyManager)
- Checks if y > visibleRect.bottom + size.y → calls _onMissed()

**Properties:**
- `itemData` — ItemData reference
- `fallSpeed` — Pixels per second (difficulty-scaled)
- `_isDragging` — User interaction flag
- `_isSorted` — Prevents re-interaction after sort

### 7.3 GameBackground

**Type:** PositionComponent

**Layers (Render Order):**
1. **Sky:** Gradient #B3E5FC (top) → #CCEEFA (bottom)
2. **Sun:** Yellow circle with 3 concentric glow rings
3. **Clouds:** 2 fluffy white clouds (multi-oval composition)
4. **Green shelf:** #388E3C base with highlight strip, shadow line
   - Represents bottom edge where bins sit
   - Scales to visible world rect width

**Responsive:** Recalculates on onGameResize() to fit viewport

### 7.4 ItemSpawner

**Type:** Component with HasGameReference<RecycleRushGame>

**Spawn Behavior:**
- **Interval:** Controlled by DifficultyManager.spawnInterval
- **Position:**
  - X: Randomized across screen width (with margins)
  - Y: Fixed spawn line from GameLayout.spawnCenterY
- **Item Selection:** Random from ItemDatabase.getItemsForDifficulty()
- **Fall Speed:** Set from DifficultyManager.fallSpeed
- **Priority:** 20 (above background, below effects)

**Lifecycle:**
- `start()` — Reset timer, set _active = true
- `stop()` — Set _active = false (paused)
- `update(dt)` — Increment timer, spawn when interval reached

### 7.5 SparkleParticle

**Type:** PositionComponent (particle effect)

**Visual:** Small circles with opacity fade

**Behavior:**
- Spawned on correct sorts (if enableSortParticles = true)
- 8 particles per correct sort
- Random velocity and trajectory
- Color matches bin category
- Fades out over lifetime

---

## 8. Layout & Responsive Design

### 8.1 GameLayout

**Type:** Value class for responsive sizing

**Design Canvas:** 360×780 logical pixels (standard mobile)

**Key Measurements:**
- **Viewport Rect:** Current visible world rectangle
- **Bin Area:**
  - Y position (binCenterY)
  - Height (binHeight)
  - Gap between bins (binGap)
- **Spawn Area:**
  - Center Y (spawnCenterY)
  - Margins (spawnMarginX)
- **Item Size:** 72×72 logical pixels
- **HUD:** Top-safe area for score/combo/lives

**Calculation:** `fromViewport(Rect visibleWorldRect)`

**Purpose:** Ensures HUD, bins, items align properly across device sizes

---

## 9. Services & Backend Integration

### 9.1 AuthService

**Type:** Singleton pattern

**Features:**
- **Google OAuth:** `signInWithGoogle()` with deep link callback
- **Anonymous Auth:** `signInAnonymously()` for guest play
- **Sign Out:** `signOut()`
- **State Tracking:**
  - `currentUser` — Current authenticated user
  - `userId` — User ID for database queries
  - `accessToken` — JWT for authenticated API calls
  - `isAuthenticated` — Boolean flag
- **Stream:** `onAuthStateChange` for reactive updates

**Integration:** Called from MainMenuScreen for auth flow

### 9.2 CoinService

**Type:** Singleton (implied)

**Functionality:**
- Track user's VRcoin balance
- Add coins (after game completion)
- Deduct coins (shop purchases)
- Sync with Supabase profiles table

**Flow:**
1. Game ends → GameStats calculated
2. Results screen displays estimatedCoinsEarned
3. Submit to server (via CoinService)
4. Server recalculates to prevent cheating
5. Update user's coin_balance

### 9.3 OfflineQueue

**Type:** Local persistence layer

**Purpose:**
- Queue game results when offline
- Retry submission when network returns
- Prevent data loss during network disruption

**Storage:** SharedPreferences for local cache

---

## 10. Design System (EC Color Tokens)

### 10.1 Color Palette

#### **Backgrounds**
- `splashTop`: #1A3C2A (Deep forest night)
- `splashMid`: #2E7D32 (Forest green)
- `splashBottom`: #4FC3F7 (Morning sky)
- `menuBg`: #F1F8E9 (Soft mint)
- `gameSky`: #B3E5FC (Sky blue)
- `gameGrass`: #66BB6A (Grass green)
- `gameGrassDark`: #2E7D32 (Deep grass)
- `cardBg`: #FAFDF7 (Warm paper white)
- `scaffoldBg`: #F1F8E9 (Eco base)

#### **Bin Colors** (Light, Dark, Lid variants)
| Category | Light | Dark | Lid |
|----------|-------|------|-----|
| Recyclable | #42A5F5 | #1565C0 | #00ACC1 |
| Organic | #66BB6A | #2E7D32 | #7CB342 |
| Hazardous | #FF7043 | #BF360C | #E64A19 |
| Landfill | #90A4AE | #455A64 | #607D8B |

#### **Accents**
- `forestGreen`: #2E7D32
- `leafGreen`: #43A047
- `limeGreen`: #8BC34A
- `sunYellow`: #FFD54F
- `sunGlow`: #FF8F00
- `skyBlue`: #29B6F6
- `oceanBlue`: #1565C0
- `earthBrown`: #795548
- `sandBeige`: #D7CCC8
- `coinGold`: #FFB300
- `heartRed`: #E53935
- `comboOrange`: #FF7043

#### **Text**
- `textDark`: #1A2E1A (Dark green)
- `textMed`: #4A6741 (Medium green)
- `textLight`: #78909C (Light grey)

### 10.2 Color Selection Logic

**binColorsFor(String category)** returns tuple:
```dart
(Color light, Color dark, Color lid)
```
Used by BinComponent to fetch appropriate colors based on WasteCategory.

---

## 11. Asset Organization

```
assets/
├── images/
│   ├── items/              — Item sprites (20 PNGs)
│   ├── bins/               — Bin sprites (if any)
│   └── ui/
│       └── ecoplay_logo.png.png  — Splash logo (240×240)
├── audio/
│   ├── music/
│   │   ├── menu_background.wav
│   │   └── background.wav
│   └── sfx/
│       ├── correct.ogg
│       ├── wrong.ogg
│       ├── combo.ogg
│       ├── pickup.ogg
│       ├── gameover.ogg
│       ├── life_lost.ogg
│       ├── item_missed.ogg
│       ├── shop_purchase.ogg
│       ├── ui_click.ogg
│       └── game_start.ogg
```

**Asset Declaration (pubspec.yaml):**
```yaml
assets:
  - assets/images/items/
  - assets/images/bins/
  - assets/images/ui/
  - assets/audio/music/
  - assets/audio/sfx/
```

---

## 12. Build & Deployment

### 12.1 APK Build Command

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://gceffafbwbuilnayjtrc.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_Sf_3LjWf-1cISWGKlvB_pg_prESbvu9
```

**Output:** `build/app/outputs/apk/release/app-release.apk` (54.0MB approx)

### 12.2 Supabase Configuration

**Type:** Dart string constants from environment

**Variables:**
- `SUPABASE_URL` — Project URL
- `SUPABASE_ANON_KEY` — Publishable anon key

**Security Model:**
- Anon key is **intentionally public** (client-side only)
- **Row-Level Security (RLS)** enforces access control on database
- Server recalculates scores/coins to prevent cheating
- Deep-link OAuth callback: `com.vrcoin.recyclerush://login-callback`

### 12.3 Play Store Requirements

- ✅ APK built with 64-bit ARM support
- ✅ Portrait orientation only (configured in main.dart)
- ✅ Status bar + nav bar system UI styling set
- ✅ Privacy policy (points to VRcoin privacy docs)
- ✅ Content rating (T for Teen due to minor rewards system)
- ⚠️ RLS rules production-ready (currently needs final audit)

---

## 13. Development Notes

### 13.1 Key Design Decisions

1. **Eco-Aware Theme:** Bright, nature-inspired colors to promote environmental consciousness
2. **Flame Engine:** Lightweight 2D rendering, perfect for arcade-style games
3. **Audio Lifecycle:** Context-aware music switching prevents audio clashing
4. **Difficulty Curve:** Linear ramp over 120s keeps game engaging without sudden spikes
5. **5-Life System:** Accessible difficulty, multiple failures allowed
6. **Combo Multipliers:** Encourages skill progression and high-score chasing
7. **Offline-First:** OfflineQueue ensures data isn't lost during network issues
8. **Modular Services:** Auth, Coin, Queue services are pluggable/testable

### 13.2 Known Limitations

- **RLS Rules:** Database security rules need final production audit
- **Sprite Assets:** Currently using emojis; PNG sprite support ready in ItemData
- **Shop System:** Framework in place, actual power-up mechanics not yet implemented
- **Leaderboards:** Infrastructure exists, UI not yet connected
- **Cosmetics:** Inventory system ready, visual implementation pending
- **Analytics:** No event tracking currently (can add Firebase later)

### 13.3 Future Expansions

- [ ] Power-up system (extra lives, slow motion, freeze time)
- [ ] Cosmetic skins for bins
- [ ] Leaderboard display (global, friends)
- [ ] Achievements/badges system
- [ ] Daily challenges
- [ ] Multiplayer competitive mode
- [ ] Sound pack variations
- [ ] Difficulty settings (easy, hard, endless)
- [ ] Tutorial/onboarding screens
- [ ] Analytics dashboard

---

## 14. Testing Checklist

### 14.1 Game Mechanics
- [ ] Items spawn at correct intervals
- [ ] Fall speed increases over time
- [ ] Correct sorts award points + combo
- [ ] Wrong sorts lose lives
- [ ] Missed items lose lives
- [ ] Game over at 0 lives
- [ ] Timed mode ends at 0 seconds
- [ ] Score calculation matches formula
- [ ] Combo multipliers apply correctly
- [ ] Results display accuracy & coins

### 14.2 Audio
- [ ] Menu music plays on startup
- [ ] Game music plays when entering game
- [ ] Audio pauses when app minimized
- [ ] Audio resumes on return
- [ ] SFX play at correct volumes
- [ ] Audio toggles work
- [ ] No audio clashing on transitions

### 14.3 UI
- [ ] Splash animation completes (2800ms)
- [ ] Buttons respond to taps
- [ ] Navigation flows correctly
- [ ] Overlays display/hide properly
- [ ] Text renders legibly on all sizes
- [ ] Colors match design tokens

### 14.4 Performance
- [ ] Game runs at 60 FPS
- [ ] No memory leaks
- [ ] Smooth animations
- [ ] Quick startup time

---

## 15. File Statistics Summary

| Category | Count | Total Lines |
|----------|-------|-------------|
| Configuration | 1 | ~30 |
| Design System | 1 | ~75 |
| Game Core | 20 | ~2500 |
| Models | 4 | ~150 |
| Screens | 7 | ~1200 |
| Services | 3 | ~250 |
| Widgets | 2 | ~300 |
| Main App | 1 | ~70 |
| **TOTAL** | **39** | **~4575** |

---

## 16. Contact & Support

**Project:** Recycle Rush v0.1.0  
**Developer:** EcoPlay Studios  
**Status:** MVP Ready for App Store Submission  
**Last Updated:** April 18, 2026

**Key Contacts:**
- Supabase Project: https://supabase.com (Project: gceffafbwbuilnayjtrc)
- Google Cloud: OAuth app setup for Play Services

---

**END OF COMPREHENSIVE PROJECT ANALYSIS**
