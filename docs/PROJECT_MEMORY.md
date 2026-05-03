# Recycle Rush — Project Memory & Context

**Project:** [Recycle Rush project](../recycle_rush) — Flutter waste-sorting game, dark neon aesthetic, 4-bin survival mode, VRcoin ecosystem

---

## Design Preview & Visual Refinements (Latest Session)

### Completed Work

#### 1. Standalone Design Preview App
Location: `recycle_rush_design_preview/`

Two separate theme galleries showing UI mockups before integration into main game:
- **V1 (Cartoony)** — 6 screens: bright saturated colors, simple rounded shapes, neon-inspired palette
- **V2 (Eco-Awareness)** — 7 screens: forest greens, sky blues, earth tones, nature scenes with painted backgrounds

**How to Run:**
```bash
cd recycle_rush_design_preview
flutter run -d windows    # Desktop
flutter run -d chrome     # Web
flutter run -d <device>   # Android/iOS
```

Opens home screen → select V1 or V2 → swipe through mockups → approve/reject on last page.

#### 2. Falling Waste Items (Game Screen)
- Removed colored background containers that were providing category hints
- Items now show as pure emoji (44px) with subtle drop shadow only
- Makes game harder (players can't see category before dropping)

#### 3. Main Menu Background (V2) — 8-Layer Nature Scene
Massive painted background replacing simple gradients:
- **Layer 1:** 3-stop sky gradient (sky blue → light blue → mint)
- **Layer 2:** Distant foggy mountains (atmospheric blue-grey, low opacity)
- **Layer 3:** Rainbow arc (7 colored stripes, 20% opacity)
- **Layer 4:** Sun with 3 glow rings + 12 rays
- **Layer 5:** 5 fluffy multi-oval clouds
- **Layer 6:** 5 birds (curved V-shapes)
- **Layer 7:** Far hill with 14-tree dense tree line + 8 scattered flowers
- **Layer 8:** Near hill with 4 large 3-layer canopy trees + 3 butterflies + grass tufts + 6 foreground flowers

File: `recycle_rush_design_preview/lib/mockups_eco/main_menu_mockup.dart`

#### 4. Bin Redesign — From "Balloon-Like" to Solid Plastic
**Problem:** Bins looked like rubber balloons (very round, shiny, rubbery)

**Root causes identified:**
- Corner radius was 18% of width (excessive rounding)
- Gradient was diagonal top-left→bottom-right (sphere effect)
- Large blurry oval shine (balloon highlight)
- No structural detail

**Solution — Complete BinPainter Rewrite:**
- Corner radius: fixed `Radius.circular(7.0)` (boxy, not round)
- Gradient: left→right only (flat plastic surface, not sphere)
- Removed large blurry oval shine
- Added structural details:
  - 3 vertical rib lines (plastic texture)
  - Recessed front panel (where emoji sits, like real bin label recess)
  - Bottom base strip (bin foot)
  - Lid-to-body seam line (visible rim)
  - Arch handle with 3-pass layering: dark shadow → lid-color body → white highlight

**Result:** Looks like solid plastic recycling bin, not rubber balloon

File: `recycle_rush_design_preview/lib/design/bin_painter.dart`

---

### Key Files Created/Modified

**Design System Files:**
- `lib/design/eco_colors.dart` — EC color token class for eco theme (forest greens, sky blues, earth tones)
- `lib/design/eco_widgets.dart` — Reusable eco widgets (EcoBtn, EcoCard, EcoBadge)
- `lib/design/bin_painter.dart` — Shared CustomPainter for both V1 & V2 bins (takes color parameters)

**V2 Mockup Screens:**
- `lib/mockups_eco/splash_mockup.dart` — Earth globe + floating leaves + 3-stop gradient
- `lib/mockups_eco/main_menu_mockup.dart` — 8-layer nature painter scene (mountains, rainbow, sun, clouds, birds, trees, butterflies)
- `lib/mockups_eco/game_mockup.dart` — Game screen with pure emoji items, HUD, 4 eco bins, grassy ground
- `lib/mockups_eco/pause_mockup.dart` — Forest green overlay, leaf icon, pause dialog
- `lib/mockups_eco/game_over_mockup.dart` — Dark earthy background, sad earth emoji, eco motivation message
- `lib/mockups_eco/results_mockup.dart` — All 4 waste categories with progress bars, stats grid, VRcoin card
- `lib/mockups_eco/shop_mockup.dart` — 4 game items (Extra Life 50🪙, Time Freeze 30🪙, Magnet 100🪙, Shield 40🪙)

**Gallery Screens:**
- `lib/eco_gallery_screen.dart` — V2 swipeable PageView gallery (7 screens, forest green chrome, approve/reject workflow)
- `lib/gallery_screen.dart` — V1 swipeable PageView gallery (6 screens)
- `lib/main.dart` — App entry point with home screen showing V1 vs V2 theme selection

**Documentation:**
- `recycle_rush_design_preview/FILE_GUIDE.md` — Comprehensive guide to all files, directory structure, design decisions

---

### Architecture Decisions

1. **Standalone Preview App** — Completely separate from main game (no Supabase, no Flame)
2. **Shared BinPainter** — Used by both preview AND main game (colors passed as parameters)
3. **V1 vs V2 Separation** — Each theme has own implementations (no shared mockup code between them)
4. **Pure Flutter Canvas** — All rendering via CustomPainter (no external dependencies)
5. **Eco Theme Chrome** — Green badges, leaf accents, forest gradient bars in V2 gallery
6. **Design-First Workflow** — Preview → approve/reject → integrate into main game

---

### What's NOT Done Yet

These are pending for the next phase:

- [ ] **Integrate redesigned bins into main game** — Swap color tokens, test on actual gameplay
- [ ] **Apply V2 eco theme to main game** — Use mockups as reference for screens
- [ ] **Add splash screen to main game** — V2 has one, needs wiring to game startup
- [ ] **Migrate nature painter to main game menu** — Can copy _ScenePainter from preview
- [ ] **Full main menu redesign** — Reference V2 main_menu_mockup.dart
- [ ] **Test bin rendering with falling items** — Ensure new design works in gameplay
- [ ] **Performance test nature painter** — Low-end Android device compatibility
- [ ] **Integrate results 4-category breakdown** — Add to main game results screen
- [ ] **Wire shop items display** — Link to main game shop screen

---

### How Developers Should Use This Context

When working on this project:

1. **For UI/Design changes:** Reference `recycle_rush_design_preview/` to preview before integration
2. **For bin colors:** Check `lib/design/eco_colors.dart` (EC class) for all eco-theme colors
3. **For game screens:** See `lib/mockups_eco/` for layout/component inspiration
4. **For component patterns:** Reference `lib/design/eco_widgets.dart` for button/card/badge styles
5. **For file structure:** Read `FILE_GUIDE.md` for detailed documentation of every file

---

### Running the Preview App

```bash
cd recycle_rush_design_preview

# Desktop (Windows)
flutter run -d windows

# Web
flutter run -d chrome

# Mobile (if connected)
flutter run
```

Then on home screen:
- Click **V1** to see cartoony theme (6 screens)
- Click **V2** to see eco-awareness theme (7 screens)
- Swipe through all screens
- Approve or reject on last page

---

**Last Updated:** April 2026  
**Status:** Design preview app complete, ready for integration into main game
