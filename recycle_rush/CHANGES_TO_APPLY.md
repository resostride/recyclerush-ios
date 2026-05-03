# Changes To Apply to New Repo

These are all the changes made **after the last git push** on the `feature/major-functions-update` branch.
Apply these manually to the new repo before testing.

---

## 1. AndroidManifest Fix

**File:** `android/app/src/main/AndroidManifest.xml`

**What:** Add `android:enableOnBackInvokedCallback="true"` to the `<application>` tag.

**Why:** Removes the "OnBackInvokedCallback is not enabled" warning on Android 12+.

**Change:**
```xml
<!-- BEFORE -->
<application
    android:label="recycle_rush"
    android:name="${applicationName}"
    android:icon="@mipmap/ic_launcher">

<!-- AFTER -->
<application
    android:label="recycle_rush"
    android:name="${applicationName}"
    android:icon="@mipmap/ic_launcher"
    android:enableOnBackInvokedCallback="true">
```

---

## 2. BinComponent — Full Performance Overhaul

**File:** `lib/game/components/bin_component.dart`

**What:** Replace the entire file contents with the optimized version below.

**Why:**
- Was creating 2 `TextPainter` objects + calling `layout()` every frame × 4 bins = 480 allocations/sec (biggest CPU cost)
- Was calling `LinearGradient.createShader()` every frame × 4 bins
- Was running `MaskFilter.blur` (GPU blur) every frame on shadows, glow, and flash effects
- All of these caused skipped frames on mid/low-end Android devices

**How it was fixed:**
- Added `_buildCaches()` method — called once on load, and only again when bin size changes
- All `TextPainter`, shaders, `Paint` objects, `Rect`, `RRect`, and handle `Path` are now cached fields
- `render()` now creates zero new objects per frame
- `MaskFilter.blur` removed from drop shadow, hazardous glow, and correct flash (replaced with solid fills — visually identical on 5" mobile)

**Replace entire file with:**

```dart
import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart'
    show FontWeight, TextStyle, TextPainter, TextSpan, TextDirection, Colors, Curves, Alignment, LinearGradient, Shadow;
import '../models/waste_category.dart';
import '../recycle_rush_game.dart';

class BinComponent extends PositionComponent
    with HasGameReference<RecycleRushGame> {
  final WasteCategory binCategory;

  Vector2? _lastBuiltSize;
  double _glowPulse = 0.0;
  bool _isWrongFlash = false;
  bool _isCorrectFlash = false;

  // Cached geometry
  Rect _bodyRect    = Rect.zero;
  Rect _lidRect     = Rect.zero;
  RRect? _shadowRRect;
  RRect? _bodyRRect;
  RRect? _lidRRect;
  RRect? _lidShineRRect;
  RRect? _glowRRect;
  Path? _handlePath;

  // Cached shaders & fill paints
  Shader? _bodyShader;
  Shader? _lidShader;
  Paint?  _bodyFillPaint;
  Paint?  _lidFillPaint;

  // Cached static paints
  Paint? _shadowPaint;
  Paint? _bodyBorderPaint;
  Paint? _lidBorderPaint;
  Paint? _lidShinePaint;
  Paint? _handleOuterPaint;
  Paint? _handleInnerPaint;
  Paint? _handleShinePaint;

  final Paint _glowPaint = Paint();

  static final Paint _wrongFlashPaint =
      Paint()..color = const Color(0xFFFF5252).withValues(alpha: 0.50);
  static final Paint _correctFlashPaint =
      Paint()..color = const Color(0xFFFFD700).withValues(alpha: 0.45);

  // Cached TextPainters
  TextPainter? _emojiPainter;
  TextPainter? _labelPainter;

  Color get _binColor {
    switch (binCategory) {
      case WasteCategory.recyclable: return const Color(0xFF1E88E5);
      case WasteCategory.organic:    return const Color(0xFF43A047);
      case WasteCategory.hazardous:  return const Color(0xFFE53935);
      case WasteCategory.landfill:   return const Color(0xFF78909C);
    }
  }

  Color get _lidColor {
    switch (binCategory) {
      case WasteCategory.recyclable: return const Color(0xFF1565C0);
      case WasteCategory.organic:    return const Color(0xFF2E7D32);
      case WasteCategory.hazardous:  return const Color(0xFFB71C1C);
      case WasteCategory.landfill:   return const Color(0xFF546E7A);
    }
  }

  Color get _lightColor {
    switch (binCategory) {
      case WasteCategory.recyclable: return const Color(0xFF64B5F6);
      case WasteCategory.organic:    return const Color(0xFF81C784);
      case WasteCategory.hazardous:  return const Color(0xFFEF9A9A);
      case WasteCategory.landfill:   return const Color(0xFFB0BEC5);
    }
  }

  BinComponent({
    required this.binCategory,
    required Vector2 position,
    required Vector2 size,
  }) : super(position: position, size: size, anchor: Anchor.center, priority: 5);

  @override
  Future<void> onLoad() async {
    _lastBuiltSize = size.clone();
    _buildCaches();
    _startIdleAnimation();
  }

  void _buildCaches() {
    final w = size.x;
    final h = size.y;
    if (w <= 0 || h <= 0) return;

    const bodyCorner = Radius.circular(14.0);
    const lidCorner  = Radius.circular(10.0);

    final lidH     = h * 0.20;
    final bodyTop  = lidH * 0.60;
    final overhang = w * 0.06;

    _bodyRect = Rect.fromLTWH(1, bodyTop, w - 2, h - bodyTop - 2);
    _lidRect  = Rect.fromLTWH(-overhang, 0, w + overhang * 2, lidH);

    final shadowRect   = _bodyRect.translate(0, 5);
    final lidShineRect = Rect.fromLTWH(-overhang, 0, w + overhang * 2, lidH * 0.35);
    final glowRect     = _bodyRect.inflate(4);

    _shadowRRect   = RRect.fromRectAndRadius(shadowRect,   bodyCorner);
    _bodyRRect     = RRect.fromRectAndRadius(_bodyRect,    bodyCorner);
    _lidRRect      = RRect.fromRectAndRadius(_lidRect,     lidCorner);
    _lidShineRRect = RRect.fromRectAndRadius(lidShineRect, lidCorner);
    _glowRRect     = RRect.fromRectAndRadius(glowRect,     bodyCorner);

    final hW = w * 0.30;
    final hX = (w - hW) / 2;
    _handlePath = Path()
      ..moveTo(hX, lidH * 0.30)
      ..quadraticBezierTo(hX,      -h * 0.038, w / 2,   -h * 0.048)
      ..quadraticBezierTo(hX + hW, -h * 0.038, hX + hW,  lidH * 0.30);

    _bodyShader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [_lightColor, _binColor, _lidColor],
      stops: const [0.0, 0.55, 1.0],
    ).createShader(_bodyRect);

    _lidShader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [_lightColor, _binColor],
    ).createShader(_lidRect);

    _bodyFillPaint = Paint()..shader = _bodyShader;
    _lidFillPaint  = Paint()..shader = _lidShader;

    _shadowPaint = Paint()..color = _lidColor.withValues(alpha: 0.18);

    _bodyBorderPaint = Paint()
      ..color = _lidColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    _lidBorderPaint = Paint()
      ..color = _lidColor.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    _lidShinePaint = Paint()..color = Colors.white.withValues(alpha: 0.20);

    _handleOuterPaint = Paint()
      ..color = _lidColor.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * 0.048
      ..strokeCap = StrokeCap.round;

    _handleInnerPaint = Paint()
      ..color = _binColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * 0.034
      ..strokeCap = StrokeCap.round;

    _handleShinePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * 0.014
      ..strokeCap = StrokeCap.round;

    _emojiPainter = TextPainter(
      text: TextSpan(
        text: _getCategoryEmoji(),
        style: TextStyle(fontSize: w * 0.50),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    _labelPainter = TextPainter(
      text: TextSpan(
        text: binCategory.displayName.toUpperCase(),
        style: TextStyle(
          fontSize: w * 0.112,
          color: Colors.white,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.2,
          shadows: [
            Shadow(color: _lidColor.withValues(alpha: 0.85), blurRadius: 3),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: w - 4);
  }

  void _startIdleAnimation() {
    add(
      ScaleEffect.by(
        Vector2.all(1.025),
        EffectController(
          duration: 1.2 + binCategory.index * 0.20,
          reverseDuration: 1.2 + binCategory.index * 0.20,
          infinite: true,
          curve: Curves.easeInOut,
        ),
      ),
    );
  }

  void updateLayout({required Vector2 position, required Vector2 size}) {
    this.position = position;
    final needsRebuild = _lastBuiltSize == null ||
        (_lastBuiltSize!.x - size.x).abs() > 0.5 ||
        (_lastBuiltSize!.y - size.y).abs() > 0.5;
    this.size = size;
    if (needsRebuild) {
      _lastBuiltSize = size.clone();
      _buildCaches();
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _glowPulse = (_glowPulse + dt * 3.0) % (2 * pi);
  }

  Rect get dropTargetRect {
    final base = Rect.fromCenter(
      center: Offset(position.x, position.y),
      width: size.x,
      height: size.y,
    );
    return base.inflate(size.y * 0.10);
  }

  @override
  void render(Canvas canvas) {
    if (_bodyRRect == null) return;

    const bodyCorner = Radius.circular(14.0);

    canvas.drawRRect(_shadowRRect!, _shadowPaint!);
    canvas.drawRRect(_bodyRRect!, _bodyFillPaint!);
    canvas.drawRRect(_bodyRRect!, _bodyBorderPaint!);
    canvas.drawRRect(_lidRRect!, _lidFillPaint!);
    canvas.drawRRect(_lidRRect!, _lidBorderPaint!);
    canvas.drawRRect(_lidShineRRect!, _lidShinePaint!);

    if (_handlePath != null) {
      canvas.drawPath(_handlePath!, _handleOuterPaint!);
      canvas.drawPath(_handlePath!, _handleInnerPaint!);
      canvas.drawPath(_handlePath!, _handleShinePaint!);
    }

    if (binCategory == WasteCategory.hazardous) {
      _glowPaint.color = _binColor.withValues(alpha: 0.12 + 0.10 * sin(_glowPulse));
      canvas.drawRRect(_glowRRect!, _glowPaint);
    }

    if (_emojiPainter != null) {
      _emojiPainter!.paint(
        canvas,
        Offset(
          (size.x - _emojiPainter!.width) / 2,
          _bodyRect.top + _bodyRect.height * 0.08,
        ),
      );
    }

    if (_labelPainter != null) {
      _labelPainter!.paint(
        canvas,
        Offset(
          (size.x - _labelPainter!.width) / 2,
          size.y - _labelPainter!.height - size.y * 0.03,
        ),
      );
    }

    if (_isWrongFlash) canvas.drawRRect(_bodyRRect!, _wrongFlashPaint);
    if (_isCorrectFlash) canvas.drawRRect(_bodyRRect!, _correctFlashPaint);
  }

  void onCorrectDrop() {
    _isCorrectFlash = true;
    add(ScaleEffect.by(
      Vector2.all(1.15),
      EffectController(duration: 0.1, reverseDuration: 0.15),
      onComplete: () => _isCorrectFlash = false,
    ));
  }

  void onWrongDrop() {
    _isWrongFlash = true;
    add(MoveEffect.by(
      Vector2(8, 0),
      EffectController(duration: 0.05, reverseDuration: 0.05, repeatCount: 3),
      onComplete: () => _isWrongFlash = false,
    ));
  }

  String _getCategoryEmoji() {
    switch (binCategory) {
      case WasteCategory.recyclable: return '♻️';
      case WasteCategory.organic:    return '🌿';
      case WasteCategory.hazardous:  return '☣️';
      case WasteCategory.landfill:   return '🗑️';
    }
  }
}
```

---

## 3. GameBackground — Sky Shader Caching

**File:** `lib/game/components/game_background.dart`

**What:** Replace entire file with the optimized version below.

**Why:** Sky gradient `createShader()` was called every frame. All cloud/shelf/sun paints were recreated every frame.

**How fixed:** Sky shader cached in `_fit()`, rebuilt only on resize. All static paints are `static final` fields.

**Replace entire file with:**

```dart
import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flutter/material.dart' show Colors, Alignment, LinearGradient;
import '../recycle_rush_game.dart';

class GameBackground extends PositionComponent
    with HasGameReference<RecycleRushGame> {
  GameBackground() : super(priority: -10, anchor: Anchor.topLeft);

  Shader? _skyShader;
  Paint?  _skyPaint;

  static final Paint _shelfPaint =
      Paint()..color = const Color(0xFF388E3C);
  static final Paint _shelfHighlightPaint =
      Paint()..color = const Color(0xFF66BB6A);
  static final Paint _shelfShadowPaint = Paint()
    ..color = const Color(0xFF1B5E20).withValues(alpha: 0.25)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;
  static final Paint _sunGlowPaint = Paint()
    ..color = const Color(0xFFFFEB3B).withValues(alpha: 0.22)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
  static final Paint _sunBodyPaint = Paint()..color = const Color(0xFFFFD600);
  static final Paint _sunInnerPaint = Paint()..color = const Color(0xFFFFF176);
  static final Paint _cloudPaint = Paint()..color = Colors.white;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _fit();
  }

  void _fit() {
    try {
      final rect = game.camera.visibleWorldRect;
      if (rect.width <= 0 || rect.height <= 0) return;
      position = Vector2(rect.left, rect.top);
      final newSize = Vector2(rect.width, rect.height);
      if (newSize.x != size.x || newSize.y != size.y) {
        size = newSize;
        final skyRect = Rect.fromLTWH(0, 0, size.x, size.y);
        _skyShader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF9DD8F0), Color(0xFFCCEEFA)],
        ).createShader(skyRect);
        _skyPaint = Paint()..shader = _skyShader;
      }
    } catch (_) {}
  }

  @override
  void render(Canvas canvas) {
    final w = size.x;
    final h = size.y;
    if (w <= 0 || h <= 0) return;

    if (_skyPaint != null) {
      canvas.drawRect(Rect.fromLTWH(0, 0, w, h), _skyPaint!);
    } else {
      canvas.drawRect(Rect.fromLTWH(0, 0, w, h),
          Paint()..color = const Color(0xFF9DD8F0));
    }

    _drawSun(canvas, Offset(w * 0.80, h * 0.10), w * 0.076);
    _drawCloud(canvas, Offset(w * 0.16, h * 0.15), w * 0.11);
    _drawCloud(canvas, Offset(w * 0.60, h * 0.08), w * 0.085);

    final layout = game.layout;
    final localShelfTop =
        h - layout.binHeight - layout.binBottomInset - layout.scale * 14;
    final shelfRect = Rect.fromLTWH(0, localShelfTop, w, h - localShelfTop);

    canvas.drawRRect(
      RRect.fromRectAndCorners(shelfRect,
          topLeft: const Radius.circular(22), topRight: const Radius.circular(22)),
      _shelfPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(Rect.fromLTWH(0, localShelfTop, w, 6),
          topLeft: const Radius.circular(22), topRight: const Radius.circular(22)),
      _shelfHighlightPaint,
    );
    canvas.drawLine(
      Offset(24, localShelfTop + 8),
      Offset(w - 24, localShelfTop + 8),
      _shelfShadowPaint,
    );
  }

  void _drawSun(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(center, radius * 1.55, _sunGlowPaint);
    canvas.drawCircle(center, radius, _sunBodyPaint);
    canvas.drawCircle(
      Offset(center.dx - radius * 0.12, center.dy - radius * 0.12),
      radius * 0.76,
      _sunInnerPaint,
    );
  }

  void _drawCloud(Canvas canvas, Offset center, double r) {
    final cx = center.dx;
    final cy = center.dy;
    canvas.drawCircle(Offset(cx,            cy           ), r * 0.72, _cloudPaint);
    canvas.drawCircle(Offset(cx + r * 0.68, cy + r * 0.10), r * 0.58, _cloudPaint);
    canvas.drawCircle(Offset(cx - r * 0.62, cy + r * 0.18), r * 0.52, _cloudPaint);
    canvas.drawCircle(Offset(cx + r * 1.28, cy + r * 0.26), r * 0.45, _cloudPaint);
    canvas.drawRect(
      Rect.fromLTWH(cx - r * 0.62, cy + r * 0.10, r * 2.0, r * 0.60),
      _cloudPaint,
    );
  }
}
```

---

## 4. Auth Service — Add Firestore Profile Bootstrap

**File:** `lib/services/auth_service.dart`

**What:** Add `cloud_firestore` import, `_firestore` field, and `_ensureProfileDocument()` method.

**Why:** Creates/updates a Firestore profile doc immediately after every sign-in. Ensures profile exists for coin balance, session, and inventory features.

**Step 1** — Add import at top:
```dart
import 'package:cloud_firestore/cloud_firestore.dart';
```

**Step 2** — Add `_firestore` field next to `_auth`:
```dart
final FirebaseFirestore _firestore = FirebaseFirestore.instance;
```

**Step 3** — After `await _auth.signInWithCredential(credential);` in the normal sign-in path, add:
```dart
await _ensureProfileDocument();
```

**Step 4** — Same call in the retry/reauth path (same location in the catch block).

**Step 5** — Add this method at the bottom of the class before the closing `}`:
```dart
Future<void> _ensureProfileDocument() async {
  final user = _auth.currentUser;
  if (user == null) return;

  final displayName =
      (user.displayName?.trim().isNotEmpty ?? false)
          ? user.displayName!.trim()
          : (user.email?.split('@').first ?? 'Eco Player');

  try {
    await _firestore.collection('profiles').doc(user.uid).set({
      'display_name': displayName,
      'email': user.email,
      'updated_at': FieldValue.serverTimestamp(),
      'last_login_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  } catch (e) {
    debugPrint('AuthService: failed to ensure profile document: $e');
  }
}
```

---

## 5. Remove Extra Life from Shop and HUD

**File:** `lib/screens/shop_screen.dart`

Find `_effectColor` getter and remove the `extra_life` case:
```dart
// REMOVE this case:
case 'extra_life':
  return EC.heartRed;
```

**File:** `lib/game/overlays/hud_overlay.dart`

Find `_getPowerUpIcon` method and remove the `extra_life` case:
```dart
// REMOVE this case:
case 'extra_life':
  return '❤️';
```

---

## 6. Fix Coin Tier — Low Score Should Give 2 Coins

**File:** `lib/services/coin_service.dart`

**What:** Change the `< 1000` score tier from 0 coins to 2 coins.

**Find this:**
```dart
int calculateCoinReward(int score, {double multiplier = 1.0}) {
  final int base;
  if (score < 1000) {
    base = 0;
  } else if (score < 2000) {
```

**Change to:**
```dart
int calculateCoinReward(int score, {double multiplier = 1.0}) {
  final int base;
  if (score < 1000) {
    base = 2;
  } else if (score < 2000) {
```

**Final coin tiers:**
| Score | Coins |
|---|---|
| Any score below 1000 | 2 |
| 1000 – 1999 | 2 |
| 2000 – 2999 | 4 |
| 3000+ | 5 |
| Max per session (3 plays) | 15 |

---

## 7. Server-Side Tasks (Coworker — Firebase Console)

### 7a. Firestore Security Rules

Firebase Console → Firestore Database → Rules → paste and publish:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    function isAuth() {
      return request.auth != null;
    }

    function isOwner(userId) {
      return isAuth() && request.auth.uid == userId;
    }

    match /profiles/{userId} {
      allow read: if isOwner(userId);
      allow create: if isOwner(userId);
      allow update: if isOwner(userId);

      match /user_inventory/{itemId} {
        allow read, write: if isOwner(userId);
      }

      match /session/{doc} {
        allow read, write: if isOwner(userId);
      }

      match /game_results/{resultId} {
        allow read: if isOwner(userId);
        allow create: if isOwner(userId);
        allow update, delete: if false;
      }
    }

    match /shop_items/{itemId} {
      allow read: if true;
      allow write: if false;
    }

    match /leaderboards/{mode}/entries/{userId} {
      allow read: if true;
      allow write: if isAuth() && request.auth.uid == userId;
    }
  }
}
```

### 7b. Seed Shop Items

Firebase Console → Firestore Database → `shop_items` collection → add these 4 documents:

**Document ID: `time_freeze`**
```
id:           "time_freeze"
name:         "Time Freeze"
description:  "Freezes all falling items for 10 seconds"
price:        4
effect_type:  "time_freeze"
display_icon: "⏱️"
is_active:    true
```

**Document ID: `auto_sort`**
```
id:           "auto_sort"
name:         "Auto Sort"
description:  "Auto-corrects your next 5 wrong drops"
price:        4
effect_type:  "magnet"
display_icon: "🧲"
is_active:    true
```

<!-- coin_booster removed -->

**Document ID: `streak_saver`**
```
id:           "streak_saver"
name:         "Streak Saver"
description:  "Protects your combo on the next wrong sort"
price:        2
effect_type:  "shield"
display_icon: "🛡️"
is_active:    true
```

---

## Summary Checklist

| # | Task | File | Done? |
|---|---|---|---|
| 1 | AndroidManifest callback fix | `android/app/src/main/AndroidManifest.xml` | Apply manually |
| 2 | BinComponent performance overhaul | `lib/game/components/bin_component.dart` | Apply manually |
| 3 | GameBackground shader caching | `lib/game/components/game_background.dart` | Apply manually |
| 4 | Auth service Firestore profile bootstrap | `lib/services/auth_service.dart` | Apply manually |
| 5 | Remove extra_life from shop + HUD | `shop_screen.dart`, `hud_overlay.dart` | Apply manually |
| 6 | Fix coin tier (< 1000 → 2 coins) | `lib/services/coin_service.dart` | Apply manually |
| 7a | Firestore security rules | Firebase Console | Coworker |
| 7b | Seed 4 shop items in Firestore | Firebase Console | Coworker |
