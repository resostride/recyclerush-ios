import 'dart:ui' show Offset, Rect;
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/effects.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show FontWeight, TextStyle, Curves, Color, Shadow;
import '../models/item_data.dart';
import 'bin_component.dart';
import '../recycle_rush_game.dart';

/// A falling waste item the player drags to the correct bin.
class WasteItem extends PositionComponent
    with DragCallbacks, HasGameReference<RecycleRushGame> {
  final ItemData itemData;
  double fallSpeed;
  bool _isDragging = false;
  bool _isSorted = false;

  WasteItem({
    required this.itemData,
    required this.fallSpeed,
    required Vector2 position,
    double size = 72,
  }) : super(
          position: position,
          size: Vector2.all(size),
          anchor: Anchor.center,
          priority: 20,
        );

  @override
  Future<void> onLoad() async {
    // Emoji icon — centred in the item
    final iconSize = (size.x * 0.70).clamp(32.0, 52.0);
    final icon = TextComponent(
      text: _getEmoji(),
      textRenderer: TextPaint(style: TextStyle(fontSize: iconSize)),
      anchor: Anchor.center,
      position: Vector2(size.x / 2, size.y * 0.42),
    );
    add(icon);

    // Item name label — white with shadow so it reads against the sky
    final label = TextComponent(
      text: itemData.name,
      textRenderer: TextPaint(
        style: const TextStyle(
          fontSize: 7.5,
          color: Color(0xFFFFFFFF),
          fontWeight: FontWeight.w800,
          shadows: [
            Shadow(color: Color(0x99000000), blurRadius: 4, offset: Offset(0, 1)),
          ],
        ),
      ),
      anchor: Anchor.center,
      position: Vector2(size.x / 2, size.y - 8),
    );
    add(label);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_isSorted) return;

    if (!_isDragging && !game.isTimeFrozen) {
      position.y += fallSpeed * dt;
      final visibleRect = game.camera.visibleWorldRect;
      if (position.y > visibleRect.bottom + size.y) {
        _onMissed();
      }
    }
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (_isSorted) return;
    _isDragging = true;
    game.audioManager.playPickup();

    add(ScaleEffect.to(
      Vector2.all(1.18),
      EffectController(duration: 0.1, curve: Curves.easeOut),
    ));
    priority = 100;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (!_isDragging || _isSorted) return;
    position += event.localDelta;

    final visibleRect = game.camera.visibleWorldRect;
    position.x = position.x.clamp(
      visibleRect.left + size.x / 2,
      visibleRect.right - size.x / 2,
    );
    position.y = position.y.clamp(
      visibleRect.top + size.y / 2,
      visibleRect.bottom - size.y / 2,
    );
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (!_isDragging || _isSorted) return;
    try {
      _isDragging = false;

      add(ScaleEffect.to(
        Vector2.all(1.0),
        EffectController(duration: 0.1),
      ));
      priority = 20;

      final bins = game.world.children.whereType<BinComponent>().toList();
      BinComponent? droppedBin;

      for (final bin in bins) {
        if (!bin.isMounted) continue;
        if (_isOverlapping(bin)) {
          droppedBin = bin;
          break;
        }
      }

      if (droppedBin != null) {
        _isSorted = true;
        if (droppedBin.binCategory == itemData.category) {
          _onCorrectSort(droppedBin);
        } else {
          _onWrongSort(droppedBin);
        }
      }
    } catch (e, st) {
      if (kDebugMode) debugPrint('Drag end sort failure: $e\n$st');
      _isDragging = false;
      priority = 20;
    }
  }

  bool _isOverlapping(BinComponent bin) {
    // Use 50% of the item size as the hit area so edge-drags don't
    // ghost into adjacent bins — the player's finger must be clearly
    // centred over the target bin.
    final itemRect = Rect.fromCenter(
      center: Offset(position.x, position.y),
      width: size.x * 0.50,
      height: size.y * 0.50,
    );
    return itemRect.overlaps(bin.dropTargetRect);
  }

  void _onCorrectSort(BinComponent bin) {
    game.onCorrectSort(this, bin);
    add(ScaleEffect.to(
      Vector2.all(0.0),
      EffectController(duration: 0.2),
      onComplete: removeFromParent,
    ));
  }

  void _onWrongSort(BinComponent bin) {
    game.onWrongSort(this, bin);
    add(ScaleEffect.to(
      Vector2.all(0.0),
      EffectController(duration: 0.3),
      onComplete: removeFromParent,
    ));
  }

  void _onMissed() {
    if (_isSorted) return;
    _isSorted = true;
    game.onItemMissed(this);
    removeFromParent();
  }

  String _getEmoji() {
    switch (itemData.name) {
      case 'Plastic Bottle': return '🧴';
      case 'Aluminum Can':   return '🥫';
      case 'Newspaper':      return '📰';
      case 'Cardboard Box':  return '📦';
      case 'Glass Jar':      return '🫙';
      case 'Banana Peel':    return '🍌';
      case 'Apple Core':     return '🍎';
      case 'Eggshell':       return '🥚';
      case 'Coffee Grounds': return '☕';
      case 'Leaf':           return '🍃';
      case 'Battery':        return '🔋';
      case 'Paint Can':      return '🪣';
      case 'Light Bulb':     return '💡';
      case 'Spray Can':      return '🧯';
      case 'Motor Oil':      return '🛢️';
      case 'Styrofoam':      return '📋';
      case 'Chip Bag':       return '🍟';
      case 'Diaper':         return '🧷';
      case 'Broken Ceramic': return '🏺';
      case 'Rubber Band':    return '⭕';
      default:               return '♻️';
    }
  }
}
