import 'dart:ui';

/// Shared world-space layout values used by gameplay components.
class GameLayout {
  // Fixed virtual design space (portrait).
  static const double designWidth = 360.0;
  static const double designHeight = 780.0;

  // Fixed design metrics, scaled uniformly for all displays.
  static const double _designHudSafeTop = 116.0;
  static const double _designSpawnMarginX = 30.0;
  static const double _designItemSize = 66.0;
  static const double _designBinHeight = 96.0;
  static const double _designBinGap = 8.0;
  static const double _designBinBottomInset = 14.0;

  final Rect viewportRect;
  final double scale;
  final double hudSafeTop;
  final double spawnMarginX;
  final double itemSize;
  final double binHeight;
  final double binGap;
  final double binBottomInset;

  const GameLayout({
    required this.viewportRect,
    required this.scale,
    required this.hudSafeTop,
    required this.spawnMarginX,
    required this.itemSize,
    required this.binHeight,
    required this.binGap,
    required this.binBottomInset,
  });

  double get binCenterY => viewportRect.bottom - (binHeight / 2) - binBottomInset;
  double get spawnCenterY => viewportRect.top + hudSafeTop + (itemSize / 2);

  static GameLayout fromViewport(Rect viewportRect) {
    final scaleX = viewportRect.width / designWidth;
    final scaleY = viewportRect.height / designHeight;
    final scale = scaleX < scaleY ? scaleX : scaleY;

    // Center the virtual game area inside the visible viewport.
    final contentWidth = designWidth * scale;
    final contentHeight = designHeight * scale;
    final left = viewportRect.left + (viewportRect.width - contentWidth) / 2;
    final top = viewportRect.top + (viewportRect.height - contentHeight) / 2;
    final contentRect = Rect.fromLTWH(left, top, contentWidth, contentHeight);

    final itemSize = _designItemSize * scale;
    final spawnMarginX = _designSpawnMarginX * scale;
    final hudSafeTop = _designHudSafeTop * scale;
    final binHeight = _designBinHeight * scale;
    final binGap = _designBinGap * scale;
    final binBottomInset = _designBinBottomInset * scale;

    return GameLayout(
      viewportRect: contentRect,
      scale: scale,
      hudSafeTop: hudSafeTop,
      spawnMarginX: spawnMarginX,
      itemSize: itemSize,
      binHeight: binHeight,
      binGap: binGap,
      binBottomInset: binBottomInset,
    );
  }
}
