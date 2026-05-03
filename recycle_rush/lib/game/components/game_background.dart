import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flutter/material.dart' show Colors, Alignment, LinearGradient;
import '../recycle_rush_game.dart';

/// Draws the sky background, sun, clouds, and green bin shelf behind all
/// game elements.
///
/// Performance notes
/// -----------------
/// • The sky gradient shader is built once in [_fit] and cached — it was
///   previously rebuilt on every render call.
/// • All static Paint objects (shelf, clouds, sun) are pre-allocated as
///   fields and reused every frame.
class GameBackground extends PositionComponent
    with HasGameReference<RecycleRushGame> {
  GameBackground() : super(priority: -10, anchor: Anchor.topLeft);

  // ── Cached sky shader (rebuilt only on resize) ─────────────────────────
  Shader? _skyShader;
  Paint?  _skyPaint;

  // ── Static paints (never change) ──────────────────────────────────────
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

      // Rebuild shader only when the viewport actually changes size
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
    } catch (_) {
      // Will be retried on next resize event
    }
  }

  @override
  void render(Canvas canvas) {
    final w = size.x;
    final h = size.y;
    if (w <= 0 || h <= 0) return;

    // ── 1. Sky gradient ───────────────────────────────────────────────────
    if (_skyPaint != null) {
      canvas.drawRect(Rect.fromLTWH(0, 0, w, h), _skyPaint!);
    } else {
      // Fallback before first resize fires
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()..color = const Color(0xFF9DD8F0),
      );
    }

    // ── 2. Sun (upper right) ──────────────────────────────────────────────
    _drawSun(canvas, Offset(w * 0.80, h * 0.10), w * 0.076);

    // ── 3. Clouds ─────────────────────────────────────────────────────────
    _drawCloud(canvas, Offset(w * 0.16, h * 0.15), w * 0.11);
    _drawCloud(canvas, Offset(w * 0.60, h * 0.08), w * 0.085);

    // ── 4. Green shelf (behind bins) ──────────────────────────────────────
    final layout = game.layout;
    final localShelfTop =
        h - layout.binHeight - layout.binBottomInset - layout.scale * 14;
    final shelfRect = Rect.fromLTWH(0, localShelfTop, w, h - localShelfTop);

    // Main shelf fill
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        shelfRect,
        topLeft:  const Radius.circular(22),
        topRight: const Radius.circular(22),
      ),
      _shelfPaint,
    );

    // Top highlight strip
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(0, localShelfTop, w, 6),
        topLeft:  const Radius.circular(22),
        topRight: const Radius.circular(22),
      ),
      _shelfHighlightPaint,
    );

    // Inner shadow line just below highlight
    canvas.drawLine(
      Offset(24, localShelfTop + 8),
      Offset(w - 24, localShelfTop + 8),
      _shelfShadowPaint,
    );
  }

  void _drawSun(Canvas canvas, Offset center, double radius) {
    // Soft outer glow (one blur per frame is acceptable for background)
    canvas.drawCircle(center, radius * 1.55, _sunGlowPaint);
    // Sun body
    canvas.drawCircle(center, radius, _sunBodyPaint);
    // Inner lighter circle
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
