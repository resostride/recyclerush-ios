# Claude Code Prompt — Recycle Rush (Android, VRcoin Ecosystem)

## Project Overview

Build "Recycle Rush" — a 2D reflex-based waste sorting mobile game for Android using Unity (C#) with a Supabase backend. The game is part of the VRcoin ecosystem where players earn virtual coins across multiple environmental games. This is the first game in the ecosystem.

**Zero-cost constraint:** Use only free-tier services. No paid hosting, no paid APIs.

---

## Tech Stack (Mandatory)

| Layer            | Technology                        | Notes                                      |
| ---------------- | --------------------------------- | ------------------------------------------ |
| Game Engine      | Unity 6 LTS (Personal License)   | Free under \$200K revenue                  |
| Render Pipeline  | URP 2D                           | Lightweight, mobile-optimized              |
| Language         | C#                               | Unity scripting                            |
| Auth             | Supabase Auth                    | Google Sign-In + anonymous auth            |
| Database         | Supabase PostgreSQL              | Free tier: 500MB, 2 projects               |
| Server Logic     | Supabase Edge Functions (Deno/TS)| Free tier: 500K invocations/month          |
| Build Target     | Android APK / AAB                | Min SDK 24 (Android 7.0), Target SDK 34    |
| Distribution     | Google Play Store                | \$25 one-time fee                          |

---

## Game Design Specification

### Core Game Loop

```
Items Spawn (top of screen)
    → Player drags item to correct bin
    → Instant feedback (correct/wrong animation + sound)
    → Score increases + combo tracker updates
    → Speed increases over time
    → Game over when lives = 0
    → Results screen shows score, accuracy, coins earned
    → VRcoins awarded (server-validated)
```

### Gameplay Rules

- **Orientation:** Portrait locked
- **Frame rate:** 60fps target
- **Bins:** 4 bins at bottom of screen — Recyclable, Organic, Hazardous, Landfill
- **Items:** Waste items spawn at top and fall downward. Each item belongs to exactly one bin category.
- **Controls:** Touch drag-and-drop. Player touches an item, drags it to a bin, releases.
- **Lives:** 5 lives. Lose 1 life per wrong sort OR missed item (falls off screen).
- **Combo system:** Consecutive correct sorts build a combo multiplier. Streaks of 5/10/15 increase multiplier. Resets on wrong sort.
- **Difficulty escalation:** Over time — faster spawn rate, faster fall speed, visually similar items, trick items.
- **Game over:** Lives reach 0. Show results screen with score, accuracy %, max combo, and VRcoins earned.

### Visual Style

- Dark neon aesthetic (dark background, glowing neon accents)
- Neon green, cyan, magenta, yellow for bin highlights and UI
- Items are simple, clean 2D sprites with slight glow outlines
- Particle effects on correct sort (sparkle burst), screen shake on wrong sort
- Combo counter with scaling animation on streak milestones

### Audio

- Background music: Upbeat electronic/chiptune loop
- SFX: Item pickup, correct sort (positive chime), wrong sort (buzzer), combo milestone (power-up sound), game over
- All audio should be royalty-free or generated

---

## Unity Project Structure

```
recycle-rush-unity/
├── Assets/
│   ├── Scenes/
│   │   ├── SplashScene.unity
│   │   ├── MainMenuScene.unity
│   │   ├── GameScene.unity
│   │   └── ResultsScene.unity
│   ├── Scripts/
│   │   ├── Core/
│   │   │   ├── GameManager.cs          # Game state machine (menu, playing, paused, gameover)
│   │   │   ├── DifficultyManager.cs    # Controls spawn rate, fall speed, item pool over time
│   │   │   ├── ScoreManager.cs         # Score tracking, accuracy calculation
│   │   │   └── AudioManager.cs         # Singleton for SFX and music
│   │   ├── Gameplay/
│   │   │   ├── ItemSpawner.cs          # Spawns waste item prefabs at random x positions
│   │   │   ├── WasteItem.cs            # Item behavior: falling, draggable, category metadata
│   │   │   ├── DragController.cs       # Touch input handling, raycasts, drag-and-drop logic
│   │   │   ├── Bin.cs                  # Bin trigger collider, category matching
│   │   │   ├── ComboTracker.cs         # Combo streak counter, multiplier calculation
│   │   │   └── LivesManager.cs         # 5-life system, game over trigger
│   │   ├── UI/
│   │   │   ├── HUDController.cs        # In-game HUD: score, combo, lives display
│   │   │   ├── MainMenuUI.cs           # Play button, shop button, settings
│   │   │   ├── ResultsScreenUI.cs      # Post-game stats and coin reward display
│   │   │   └── ShopUI.cs              # Shop interface for spending VRcoins
│   │   └── Network/
│   │       ├── SupabaseClient.cs       # HTTP wrapper for Supabase REST API
│   │       ├── AuthManager.cs          # Supabase Auth: Google Sign-In, JWT storage
│   │       └── CoinManager.cs          # Fetch balance, submit game results, purchase items
│   ├── Prefabs/
│   │   ├── WasteItems/                 # One prefab per waste item type
│   │   └── Bins/                       # 4 bin prefabs (Recyclable, Organic, Hazardous, Landfill)
│   ├── Sprites/
│   │   ├── Items/                      # Waste item sprites
│   │   ├── Bins/                       # Bin sprites with neon glow
│   │   ├── UI/                         # Buttons, icons, panels
│   │   └── Effects/                    # Particle textures
│   ├── Audio/
│   │   ├── Music/
│   │   └── SFX/
│   ├── Animations/                     # Item animations, combo animations
│   └── Resources/                      # Runtime-loaded assets if needed
├── ProjectSettings/
└── Packages/
```

---

## Script Specifications

### GameManager.cs

```
- Singleton pattern
- Game states enum: Splash, MainMenu, Playing, Paused, GameOver
- Controls scene transitions
- Holds references to other managers (ScoreManager, LivesManager, DifficultyManager)
- On GameOver: collect stats (score, accuracy, max_combo, items_sorted) and pass to ResultsScreen
- On ResultsScreen dismiss: call CoinManager.SubmitGameResult()
```

### ItemSpawner.cs

```
- Spawns WasteItem prefabs at random X positions within screen bounds
- Y position: just above screen top
- Spawn interval starts at 2.0s, decreases based on DifficultyManager
- Item pool: List of item types with category assignments
- Example items:
    - Recyclable: plastic bottle, aluminum can, newspaper, cardboard box, glass jar
    - Organic: banana peel, apple core, eggshell, coffee grounds, leaf
    - Hazardous: battery, paint can, light bulb, spray can, motor oil
    - Landfill: styrofoam, chip bag, diaper, broken ceramic, rubber band
- At higher difficulty: spawn items that look similar across categories (trick items)
```

### WasteItem.cs

```
- MonoBehaviour on each item prefab
- Fields: string itemName, enum WasteCategory (Recyclable, Organic, Hazardous, Landfill)
- Falls downward at speed controlled by DifficultyManager
- When touched: stop falling, follow finger position (handled by DragController)
- When released: check if overlapping a Bin collider
    - If overlapping correct bin → correct sort event
    - If overlapping wrong bin → wrong sort event
    - If not overlapping any bin → resume falling
- If falls below screen bottom → missed item event (lose a life)
- Destroy after sort or miss
```

### DragController.cs

```
- Handles Input.GetTouch (or Input System)
- On TouchPhase.Began: Raycast2D to detect WasteItem under finger
- On TouchPhase.Moved: Move item position to follow touch with slight lerp (smoothing)
- On TouchPhase.Ended: Release item, trigger bin overlap check
- Only one item draggable at a time
```

### Bin.cs

```
- Fields: WasteCategory binCategory
- Has a BoxCollider2D set as trigger
- Visual: sprite with neon glow outline matching category color
    - Recyclable: cyan
    - Organic: neon green
    - Hazardous: magenta/red
    - Landfill: yellow/orange
- On correct item drop: play correct animation (sparkle particles, slight scale bounce)
- On wrong item drop: play wrong animation (shake, flash red)
```

### ComboTracker.cs

```
- int currentStreak, int maxCombo, float currentMultiplier
- On correct sort: currentStreak++, update multiplier
    - Streak 0-4: 1.0x
    - Streak 5-9: 1.5x
    - Streak 10-14: 2.0x
    - Streak 15+: 3.0x
- On wrong sort: reset currentStreak to 0, multiplier to 1.0x
- Track maxCombo for results screen
- Fire events on milestone hits (5, 10, 15) for UI animation triggers
```

### LivesManager.cs

```
- int currentLives = 5
- On wrong sort OR missed item: currentLives--
- When currentLives <= 0: fire GameOver event
- Expose current lives for HUD display
```

### DifficultyManager.cs

```
- float gameTime (tracks elapsed time since game start)
- Controls:
    - spawnInterval: starts 2.0s → decreases to 0.5s minimum over 120 seconds
    - fallSpeed: starts 2.0 units/s → increases to 6.0 units/s
    - itemPoolComplexity: at 30s add similar-looking items, at 60s add trick items
- Use AnimationCurve or simple lerp formulas for smooth scaling
```

### ScoreManager.cs

```
- int totalScore, int correctSorts, int totalSorts
- On correct sort: totalScore += basePoints * comboMultiplier
- basePoints = 100
- Accuracy = (correctSorts / totalSorts) * 100
- Expose all stats for results screen
```

### SupabaseClient.cs

```
- Handles all HTTP communication with Supabase
- Config: supabaseUrl (string), anonKey (string) — stored in a ScriptableObject or Unity config
- Methods:
    - async Task<string> Get(string endpoint, string authToken)
    - async Task<string> Post(string endpoint, string jsonBody, string authToken)
    - async Task<string> CallEdgeFunction(string functionName, string jsonBody, string authToken)
- Uses UnityWebRequest internally
- Returns JSON strings (parse with JsonUtility or Newtonsoft.Json)
- Error handling: catch network errors, parse Supabase error responses
```

### AuthManager.cs

```
- Manages Supabase Auth flow
- Google Sign-In: open Supabase OAuth URL in Android WebView or Custom Chrome Tab
- Capture redirect with JWT token
- Store JWT in Android Keystore (production) or PlayerPrefs (development)
- Provide method: string GetAccessToken()
- Provide method: string GetUserId()
- Auto-refresh token before expiry
- Support anonymous auth as fallback (play without account, but no coin persistence)
```

### CoinManager.cs

```
- async Task<int> GetBalance(): GET /rest/v1/profiles?id=eq.{userId}&select=vrcoin_balance
- async Task<GameReward> SubmitGameResult(GameStats stats): calls Edge Function "submit-game-result"
    - Sends: { score, accuracy, max_combo, items_sorted, game_type: "recycle_rush" }
    - Receives: { coins_earned, new_balance }
- async Task<bool> PurchaseItem(int itemId): calls Edge Function "purchase-item"
    - Sends: { item_id }
    - Receives: { success, new_balance }
- async Task<List<ShopItem>> GetShopItems(): GET /rest/v1/shop_items
- async Task<List<InventoryItem>> GetInventory(): GET /rest/v1/user_inventory?user_id=eq.{userId}
```

---

## Supabase Backend

### Database Schema

```sql
-- Profiles table (extends Supabase auth.users)
create table public.profiles (
    id uuid references auth.users on delete cascade primary key,
    display_name text,
    vrcoin_balance integer default 0 check (vrcoin_balance >= 0),
    created_at timestamptz default now()
);

-- Auto-create profile on signup
create or replace function public.handle_new_user()
returns trigger as $$
begin
    insert into public.profiles (id, display_name)
    values (new.id, new.raw_user_meta_data->>'full_name');
    return new;
end;
$$ language plpgsql security definer;

create trigger on_auth_user_created
    after insert on auth.users
    for each row execute procedure public.handle_new_user();

-- Game sessions
create table public.game_sessions (
    id bigint generated always as identity primary key,
    user_id uuid references public.profiles(id) on delete cascade not null,
    game_type text not null default 'recycle_rush',
    score integer not null,
    accuracy real not null,
    max_combo integer not null,
    items_sorted integer not null,
    coins_earned integer not null,
    played_at timestamptz default now()
);

-- Shop items (admin-managed)
create table public.shop_items (
    id bigint generated always as identity primary key,
    name text not null,
    description text,
    price integer not null check (price > 0),
    effect_type text not null,       -- e.g., 'extra_life', 'time_freeze', 'magnet'
    effect_value real default 1.0,   -- magnitude of effect
    game_type text default 'recycle_rush',
    icon_name text,                  -- sprite name in Unity
    is_active boolean default true
);

-- Player inventory
create table public.user_inventory (
    id bigint generated always as identity primary key,
    user_id uuid references public.profiles(id) on delete cascade not null,
    item_id bigint references public.shop_items(id) not null,
    quantity integer default 1 check (quantity >= 0),
    purchased_at timestamptz default now(),
    unique(user_id, item_id)
);

-- Row Level Security
alter table public.profiles enable row level security;
alter table public.game_sessions enable row level security;
alter table public.user_inventory enable row level security;
alter table public.shop_items enable row level security;

-- Profiles: users can read/update only their own
create policy "Users can view own profile" on public.profiles
    for select using (auth.uid() = id);
create policy "Users can update own profile" on public.profiles
    for update using (auth.uid() = id);

-- Game sessions: users can read their own (insert via edge function only)
create policy "Users can view own sessions" on public.game_sessions
    for select using (auth.uid() = user_id);

-- Shop items: everyone can read active items
create policy "Anyone can view active shop items" on public.shop_items
    for select using (is_active = true);

-- User inventory: users can read their own (modifications via edge function only)
create policy "Users can view own inventory" on public.user_inventory
    for select using (auth.uid() = user_id);
```

### Edge Function: submit-game-result

```
File: supabase/functions/submit-game-result/index.ts

Purpose: Validate game stats and award VRcoins. NEVER trust the client's coin calculation.

Input (POST JSON):
{
    "score": number,
    "accuracy": number (0-100),
    "max_combo": number,
    "items_sorted": number,
    "game_type": "recycle_rush"
}

Validation rules:
- score >= 0 and score <= 999999
- accuracy >= 0 and accuracy <= 100
- max_combo >= 0 and max_combo <= items_sorted
- items_sorted >= 0 and items_sorted <= 9999
- game_type must be "recycle_rush" (expand later)

Reward formula:
    base_coins = floor(score / 100)
    accuracy_bonus = floor(accuracy * 0.5)   // max 50 bonus coins at 100% accuracy
    combo_bonus = max_combo * 2
    total_coins = base_coins + accuracy_bonus + combo_bonus

Logic:
1. Authenticate user from JWT in Authorization header
2. Validate all input fields
3. Calculate coins using formula
4. Begin transaction:
    a. Insert row into game_sessions
    b. Update profiles set vrcoin_balance = vrcoin_balance + total_coins
5. Return { coins_earned: total_coins, new_balance: updated_balance }

Response: { "coins_earned": number, "new_balance": number }
Error: { "error": "description" } with appropriate HTTP status
```

### Edge Function: purchase-item

```
File: supabase/functions/purchase-item/index.ts

Purpose: Deduct VRcoins and add item to inventory atomically.

Input (POST JSON):
{
    "item_id": number
}

Logic:
1. Authenticate user from JWT
2. Fetch item from shop_items (must exist and is_active = true)
3. Fetch user's current vrcoin_balance
4. If balance < item price → return error "Insufficient balance"
5. Begin transaction:
    a. Update profiles set vrcoin_balance = vrcoin_balance - item.price
    b. Upsert into user_inventory (increment quantity if already owned)
6. Return { "success": true, "new_balance": updated_balance }

Response: { "success": true, "new_balance": number }
Error: { "error": "description" }
```

---

## Seed Data for Shop Items

```sql
insert into public.shop_items (name, description, price, effect_type, effect_value, game_type, icon_name) values
    ('Extra Life', 'Start with 6 lives instead of 5', 50, 'extra_life', 1, 'recycle_rush', 'icon_heart'),
    ('Time Freeze', 'Items fall 30% slower for 15 seconds', 30, 'time_freeze', 0.7, 'recycle_rush', 'icon_clock'),
    ('Magnet', 'Items snap to nearest correct bin when close', 100, 'magnet', 1.0, 'recycle_rush', 'icon_magnet'),
    ('Shield', 'Blocks one wrong sort from losing a life', 40, 'shield', 1.0, 'recycle_rush', 'icon_shield');
```

---

## Build & Testing Instructions

1. **Unity setup:** Create new Unity 2D URP project, set Android build target, set min API 24, target API 34, portrait orientation
2. **Supabase setup:** Create free project at supabase.com, run the schema SQL in SQL Editor, deploy edge functions via Supabase CLI (`supabase functions deploy submit-game-result` and `supabase functions deploy purchase-item`)
3. **Configure in Unity:** Create a ScriptableObject or config file with `supabaseUrl` and `supabaseAnonKey`
4. **Test on device:** Build APK, sideload to Android phone (target: Samsung Galaxy A23 or equivalent mid-range)
5. **Performance targets:** Steady 60fps, < 50MB APK size, < 100MB RAM usage during gameplay

---

## Implementation Order

Follow this sequence:

1. **Unity project setup** — Create project, configure URP 2D, set Android build settings
2. **Core gameplay (offline first)** — ItemSpawner, WasteItem, DragController, Bin, ComboTracker, LivesManager, ScoreManager, DifficultyManager. Get the game fully playable without any network calls.
3. **UI screens** — HUD, MainMenu, ResultsScreen (show stats)
4. **Supabase schema** — Run all SQL migrations
5. **Edge Functions** — Deploy submit-game-result and purchase-item
6. **Network layer in Unity** — SupabaseClient, AuthManager, CoinManager
7. **Connect game to backend** — Auth flow, submit results after game, fetch/display balance
8. **Shop system** — ShopUI, purchase flow, inventory display
9. **Polish** — Particle effects, animations, audio, difficulty tuning
10. **Build & test** — APK on real device, performance profiling

---

## Important Constraints

- **Anti-cheat:** The client NEVER calculates coin rewards. It sends raw stats to the Edge Function which calculates and awards coins.
- **Offline play:** The game should be playable offline. Queue game results locally (PlayerPrefs or SQLite) and sync when connection is available.
- **Free tier limits:** Stay within Supabase free tier (500MB DB, 50K MAU, 500K edge function invocations). No other paid services.
- **Ecosystem ready:** The database schema and edge functions are designed to support multiple games. The `game_type` field in game_sessions and shop_items enables future games to plug into the same VRcoin economy without schema changes.
- **APK size:** Keep under 50MB by using compressed sprites (WebP), compressed audio (OGG), and no unnecessary packages.
