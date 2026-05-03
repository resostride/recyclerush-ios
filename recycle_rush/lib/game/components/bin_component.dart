import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart'
    show FontWeight, TextStyle, TextPainter, TextSpan, TextDirection, Colors, Curves, Alignment, LinearGradient, Shadow;
import '../models/waste_category.dart';
import '../recycle_rush_game.dart';

/// Bright, rounded recycling bin with simple flat design matching game mockup.
///
/// Performance notes
/// -----------------
/// • All Paint objects, gradient shaders, RRects, the handle Path, and
///   TextPainters are **built once** in [_buildCaches] and reused every frame.
/// • [_buildCaches] is called only on first load and when the component size
///   actually changes — not on every render tick.
/// • Drop-shadow, correct-flash, and hazardous-glow no longer use
///   MaskFilter.blur (GPU blur) — they use solid-colour fills instead.
///   The visual difference on a 5″ mobile screen is negligible.
class BinComponent extends PositionComponent
    with HasGameReference<RecycleRushGame> {
  final WasteCategory binCategory;

  Vector2? _lastBuiltSize;
  double _glowPulse = 0.0;
  bool _isWrongFlash = false;
  bool _isCorrectFlash = false;

  // ── Cached geometry ────────────────────────────────────────────────────
  Rect _bodyRect    = Rect.zero;
  Rect _lidRect     = Rect.zero;
  RRect? _shadowRRect;
  RRect? _bodyRRect;
  RRect? _lidRRect;
  RRect? _lidShineRRect;
  RRect? _glowRRect;
  Path? _handlePath;

  // ── Cached shaders & fill paints ──────────────────────────────────────
  Shader? _bodyShader;
  Shader? _lidShader;
  Paint?  _bodyFillPaint;
  Paint?  _lidFillPaint;

  // ── Cached static paints ───────────────────────────────────────────────
  Paint? _shadowPaint;
  Paint? _bodyBorderPaint;
  Paint? _lidBorderPaint;
  Paint? _lidShinePaint;
  Paint? _handleOuterPaint;
  Paint? _handleInnerPaint;
  Paint? _handleShinePaint;

  // Hazardous glow — colour set each frame (alpha pulse), no blur
  final Paint _glowPaint = Paint();

  // Flash paints — static colours, shared across all bin instances
  static final Paint _wrongFlashPaint =
      Paint()..color = const Color(0xFFFF5252).withValues(alpha: 0.50);
  static final Paint _correctFlashPaint =
      Paint()..color = const Color(0xFFFFD700).withValues(alpha: 0.45);

  // ── Cached TextPainters ────────────────────────────────────────────────
  TextPainter? _emojiPainter;
  TextPainter? _labelPainter;

  // ── Bin colour getters (cheap switch, no allocation) ──────────────────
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

  // ── Cache builder — called once on load, then only on size change ──────

  void _buildCaches() {
    final w = size.x;
    final h = size.y;
    if (w <= 0 || h <= 0) return;

    const bodyCorner = Radius.circular(14.0);
    const lidCorner  = Radius.circular(10.0);

    final lidH     = h * 0.20;
    final bodyTop  = lidH * 0.60;
    final overhang = w * 0.06;

    // ── Geometry ──────────────────────────────────────────────────────────
    _bodyRect    = Rect.fromLTWH(1, bodyTop, w - 2, h - bodyTop - 2);
    _lidRect     = Rect.fromLTWH(-overhang, 0, w + overhang * 2, lidH);

    final shadowRect   = _bodyRect.translate(0, 5);
    final lidShineRect = Rect.fromLTWH(-overhang, 0, w + overhang * 2, lidH * 0.35);
    final glowRect     = _bodyRect.inflate(4);

    _shadowRRect   = RRect.fromRectAndRadius(shadowRect,   bodyCorner);
    _bodyRRect     = RRect.fromRectAndRadius(_bodyRect,    bodyCorner);
    _lidRRect      = RRect.fromRectAndRadius(_lidRect,     lidCorner);
    _lidShineRRect = RRect.fromRectAndRadius(lidShineRect, lidCorner);
    _glowRRect     = RRect.fromRectAndRadius(glowRect,     bodyCorner);

    // ── Handle path ────────────────────────────────────────────────────────
    final hW = w * 0.30;
    final hX = (w - hW) / 2;
    _handlePath = Path()
      ..moveTo(hX, lidH * 0.30)
      ..quadraticBezierTo(hX,       -h * 0.038, w / 2,    -h * 0.048)
      ..quadraticBezierTo(hX + hW,  -h * 0.038, hX + hW,   lidH * 0.30);

    // ── Shaders ────────────────────────────────────────────────────────────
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

    // ── Static paints ──────────────────────────────────────────────────────
    // Shadow uses a solid fill (no MaskFilter.blur) — undetectable difference
    // at mobile resolution and saves 4 GPU blur ops per frame.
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

    // strokeWidth depends on h so rebuilt here whenever size changes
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

    // ── TextPainters — layout() called here, never in render() ────────────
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
    // Guard: caches not yet built (onLoad not complete)
    if (_bodyRRect == null) return;

    // ── 1. Drop shadow (solid — no blur) ─────────────────────────────────
    canvas.drawRRect(_shadowRRect!, _shadowPaint!);

    // ── 2. Body — cached gradient ─────────────────────────────────────────
    canvas.drawRRect(_bodyRRect!, _bodyFillPaint!);

    // ── 3. Body border ────────────────────────────────────────────────────
    canvas.drawRRect(_bodyRRect!, _bodyBorderPaint!);

    // ── 4. Lid — cached gradient ──────────────────────────────────────────
    canvas.drawRRect(_lidRRect!, _lidFillPaint!);
    canvas.drawRRect(_lidRRect!, _lidBorderPaint!);
    canvas.drawRRect(_lidShineRRect!, _lidShinePaint!);

    // ── 5. Arch handle ────────────────────────────────────────────────────
    if (_handlePath != null) {
      canvas.drawPath(_handlePath!, _handleOuterPaint!);
      canvas.drawPath(_handlePath!, _handleInnerPaint!);
      canvas.drawPath(_handlePath!, _handleShinePaint!);
    }

    // ── 6. Hazardous glow (alpha pulse — no blur for performance) ─────────
    if (binCategory == WasteCategory.hazardous) {
      _glowPaint.color = _binColor.withValues(alpha: 0.12 + 0.10 * sin(_glowPulse));
      canvas.drawRRect(_glowRRect!, _glowPaint);
    }

    // ── 7. Emoji — cached TextPainter, zero layout calls ─────────────────
    if (_emojiPainter != null) {
      _emojiPainter!.paint(
        canvas,
        Offset(
          (size.x - _emojiPainter!.width) / 2,
          _bodyRect.top + _bodyRect.height * 0.08,
        ),
      );
    }

    // ── 8. Label — cached TextPainter ─────────────────────────────────────
    if (_labelPainter != null) {
      _labelPainter!.paint(
        canvas,
        Offset(
          (size.x - _labelPainter!.width) / 2,
          size.y - _labelPainter!.height - size.y * 0.03,
        ),
      );
    }

    // ── 9. Wrong drop flash ───────────────────────────────────────────────
    if (_isWrongFlash) {
      canvas.drawRRect(_bodyRRect!, _wrongFlashPaint);
    }

    // ── 10. Correct drop flash (solid — no blur for performance) ──────────
    if (_isCorrectFlash) {
      canvas.drawRRect(_bodyRRect!, _correctFlashPaint);
    }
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
