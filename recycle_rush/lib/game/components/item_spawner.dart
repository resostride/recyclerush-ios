import 'dart:math';
import 'package:flame/components.dart';
import '../models/item_data.dart';
import '../managers/difficulty_manager.dart';
import 'waste_item.dart';
import '../recycle_rush_game.dart';

/// Spawns waste items at the top of the screen at intervals
/// controlled by the DifficultyManager.
class ItemSpawner extends Component with HasGameReference<RecycleRushGame> {
  final DifficultyManager difficultyManager;
  final Random _random = Random();

  double _timeSinceLastSpawn = 0.0;
  bool _active = false;

  ItemSpawner({required this.difficultyManager});

  void start() {
    _active = true;
    _timeSinceLastSpawn = 0.0;
  }

  void stop() {
    _active = false;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!_active) return;

    _timeSinceLastSpawn += dt;

    // Apply hardcore mode spawn speed multiplier (1.25x faster = shorter interval)
    double spawnInterval = difficultyManager.spawnInterval;
    if (game.isHardcoreMode) {
      spawnInterval /= RecycleRushGame.hardcoreItemSpawnMultiplier;
    }

    if (_timeSinceLastSpawn >= spawnInterval) {
      _timeSinceLastSpawn = 0.0;
      _spawnItem();
    }
  }

  void _spawnItem() {
    final items = ItemDatabase.getItemsForDifficulty(
      difficultyManager.itemComplexity,
    );

    if (items.isEmpty) return;

    // Pick random item from pool
    final itemData = items[_random.nextInt(items.length)];

    // Shared layout keeps spawn behavior in sync with HUD and bins.
    final layout = game.layout;
    final minX = layout.viewportRect.left + layout.spawnMarginX;
    final maxX = layout.viewportRect.right - layout.spawnMarginX;
    final spawnX = maxX > minX
        ? minX + _random.nextDouble() * (maxX - minX)
        : layout.viewportRect.center.dx;
    final spawnY = layout.spawnCenterY;

    final wasteItem = WasteItem(
      itemData: itemData,
      fallSpeed: difficultyManager.fallSpeed,
      position: Vector2(spawnX, spawnY),
      size: layout.itemSize,
    );

    wasteItem.priority = 20;
    game.world.add(wasteItem);
  }
}
