import 'dart:ui';
import 'package:flame/components.dart';
import '../recycle_rush_game.dart';

/// Dev-only overlay to visualize gameplay layout zones.
class LayoutDebugOverlay extends Component with HasGameReference<RecycleRushGame> {
  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final layout = game.layout;
    final viewport = layout.viewportRect;
    final spawnY = layout.spawnCenterY;
    final binTop = layout.binCenterY - (layout.binHeight / 2);

    final hudPaint = Paint()
      ..color = const Color(0x6644AAFF)
      ..style = PaintingStyle.fill;
    final linePaint = Paint()
      ..color = const Color(0xCC2F2D3A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final hudRect = Rect.fromLTWH(
      viewport.left,
      viewport.top,
      viewport.width,
      layout.hudSafeTop,
    );
    canvas.drawRect(hudRect, hudPaint);
    canvas.drawLine(
      Offset(viewport.left, spawnY),
      Offset(viewport.right, spawnY),
      linePaint,
    );
    canvas.drawLine(
      Offset(viewport.left, binTop),
      Offset(viewport.right, binTop),
      linePaint,
    );
  }
}
