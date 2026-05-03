import 'dart:math';
import 'dart:ui';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import 'components/waste_item.dart';
import 'components/bin_component.dart';
import 'components/item_spawner.dart';
import 'components/sparkle_particle.dart';
import 'components/layout_debug_overlay.dart';
import 'components/game_background.dart';
import 'managers/combo_tracker.dart';
import 'managers/score_manager.dart';
import 'managers/lives_manager.dart';
import 'managers/difficulty_manager.dart';
import 'managers/audio_manager.dart';
import 'models/waste_category.dart';
import 'layout/game_layout.dart';
import '../models/game_stats.dart';

enum GameState { playing, paused, gameOver }
enum GameMode { classic, timed, hardcore }
enum GameOverReason { livesDepleted, timeUp }

class RecycleRushGame extends FlameGame with DragCallbacks {
  static const bool showLayoutDebugOverlay = false;
  static const bool enableSortParticles = false;
  static const double defaultTimedDurationSeconds = 60;

  // Hardcore mode constants
  static const double hardcoreItemSpawnMultiplier = 1.25; // 25% faster
  static const double hardcorePointMultiplier = 1.5;      // 50% more points
  static const int hardcoreLives = 1;                     // 1 life only

  RecycleRushGame({
    this.mode = GameMode.classic,
    this.timedDurationSeconds = defaultTimedDurationSeconds,
    this.selectedPowerUpId,
    this.selectedPowerUpEffectType,
  });

  final GameMode mode;
  final double timedDurationSeconds;
  final String? selectedPowerUpId;
  final String? selectedPowerUpEffectType;
  bool get isTimedMode => mode == GameMode.timed;
  bool get isHardcoreMode => mode == GameMode.hardcore;

  // Managers
  late final ComboTracker comboTracker;
  late final ScoreManager scoreManager;
  late final LivesManager livesManager;
  late final DifficultyManager difficultyManager;
  final AudioManager audioManager = AudioManager();

  // Components
  late final ItemSpawner itemSpawner;

  // State
  GameState _state = GameState.playing;
  GameState get state => _state;
  GameOverReason _gameOverReason = GameOverReason.livesDepleted;
  GameOverReason get gameOverReason => _gameOverReason;
  bool _reviveUsed = false;
  bool get canUseRewardedRevive =>
      _state == GameState.gameOver &&
      _gameOverReason == GameOverReason.livesDepleted &&
      !_reviveUsed &&
      !isHardcoreMode; // No revives in hardcore
  bool _powerUpUsed = false;
  bool get powerUpUsed => _powerUpUsed;

  // The canonical stats object for the last completed run.
  // Stored here so the game-over overlay reads the same object without rebuilding.
  GameStats? _finalStats;
  GameStats? get finalStats => _finalStats;

  // Power-up effect state
  double _timeFreezeRemaining = 0.0;
  int _autoSortRemaining = 0;
  bool _streakSaverActive = false;
  // coin booster feature removed

  bool get isTimeFrozen => _timeFreezeRemaining > 0;
  int get autoSortRemaining => _autoSortRemaining;
  int get timeFreezeSecondsLeft => _timeFreezeRemaining.ceil();

  double _timeRemainingSeconds = 0;
  int _lastAnnouncedSecond = -1;
  int get timeRemainingSeconds => _timeRemainingSeconds.ceil();

  // Callbacks for overlay updates
  Function()? onStatsChanged;
  Function(GameStats stats)? onGameOver;

  final Random _random = Random();
  bool _binsInitialized = false;
  @override
  Color backgroundColor() => const Color(0xFF9DD8F0); // Sky blue (matches background top)

  GameLayout get layout => GameLayout.fromViewport(camera.visibleWorldRect);

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Initialize managers
    comboTracker = ComboTracker();
    scoreManager = ScoreManager(comboTracker: comboTracker);
    livesManager = LivesManager();
    difficultyManager = DifficultyManager();
    itemSpawner = ItemSpawner(difficultyManager: difficultyManager);
    await audioManager.preload();

    // Add background (sky, clouds, sun, green shelf)
    world.add(GameBackground());

    // Add spawner to the game
    add(itemSpawner);
    if (showLayoutDebugOverlay) {
      add(LayoutDebugOverlay());
    }

    // Start the game
    _startGame();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (!_binsInitialized && this.size.x > 0 && this.size.y > 0) {
      _layoutBins();
      _binsInitialized = true;
    }
  }

  void _layoutBins() {
    final existingBins = world.children.whereType<BinComponent>().toList()
      ..sort((a, b) => a.binCategory.index.compareTo(b.binCategory.index));
    final categories = WasteCategory.values;
    final currentLayout = layout;
    final rect = currentLayout.viewportRect;
    final binWidth = rect.width / categories.length;
    final binHeight = currentLayout.binHeight;
    final binY = currentLayout.binCenterY;
    final binSize = Vector2(binWidth - currentLayout.binGap, binHeight);

    for (int i = 0; i < categories.length; i++) {
      final binX = rect.left + binWidth * i + binWidth / 2;
      final binPosition = Vector2(binX, binY);

      if (i < existingBins.length) {
        existingBins[i].updateLayout(position: binPosition, size: binSize.clone());
      } else {
        final bin = BinComponent(
          binCategory: categories[i],
          position: binPosition,
          size: binSize.clone(),
        );
        world.add(bin);
      }
    }

    if (existingBins.length > categories.length) {
      for (int i = categories.length; i < existingBins.length; i++) {
        existingBins[i].removeFromParent();
      }
    }
  }

  void _startGame() {
    _state = GameState.playing;
    _gameOverReason = GameOverReason.livesDepleted;
    comboTracker.reset();
    scoreManager.reset();
    livesManager.reset();
    difficultyManager.reset();
    _reviveUsed = false;
    _powerUpUsed = false;
    _timeFreezeRemaining = 0.0;
    _autoSortRemaining = 0;
    _streakSaverActive = false;
    // coin booster feature removed
    _finalStats = null;

    // Hardcore mode overrides default lives to 1
    if (isHardcoreMode) {
      livesManager.setLives(hardcoreLives); // 1 life only
    }

    if (isTimedMode) {
      _timeRemainingSeconds = timedDurationSeconds;
      _lastAnnouncedSecond = _timeRemainingSeconds.ceil();
    } else {
      _timeRemainingSeconds = 0;
      _lastAnnouncedSecond = -1;
    }
    itemSpawner.start();
    // Music is started by GameScreen.initState via AudioManager.enterGameContext()
    overlays.add('hud');
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (_state != GameState.playing) return;

    difficultyManager.update(dt);

    // Count down time freeze and resume spawner when it expires
    if (_timeFreezeRemaining > 0) {
      _timeFreezeRemaining = (_timeFreezeRemaining - dt).clamp(0.0, 10.0);
      if (_timeFreezeRemaining <= 0) {
        itemSpawner.start();
        onStatsChanged?.call();
      }
    }

    if (!isTimedMode) return;

    _timeRemainingSeconds = (_timeRemainingSeconds - dt).clamp(0, timedDurationSeconds);
    final currentSecond = _timeRemainingSeconds.ceil();

    if (currentSecond != _lastAnnouncedSecond) {
      _lastAnnouncedSecond = currentSecond;
      onStatsChanged?.call();
    }

    if (_timeRemainingSeconds <= 0) {
      _endGame(GameOverReason.timeUp);
    }
  }

  /// Called when an item is correctly sorted into a bin.
  void onCorrectSort(WasteItem item, BinComponent bin) {
    try {
      final isMilestone = comboTracker.onCorrectSort();
      scoreManager.onCorrectSort(
        modeMultiplier: isHardcoreMode ? hardcorePointMultiplier : 1.0,
      );

      if (bin.isMounted) {
        bin.onCorrectDrop();
      }
      audioManager.playCorrectSort();

      if (enableSortParticles) {
        // Particles are optional to keep frame pacing stable on low-end devices.
        _spawnSparkles(bin.position, Color(bin.binCategory.colorValue));
      }

      if (isMilestone) {
        audioManager.playComboMilestone();
      }

      onStatsChanged?.call();
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('onCorrectSort failure: $e\n$st');
      }
    }
  }

  /// Called when an item is dropped in the wrong bin.
  void onWrongSort(WasteItem item, BinComponent bin) {
    try {
      // Auto-sort: treat wrong sort as correct for the next N items
      if (_autoSortRemaining > 0) {
        _autoSortRemaining--;
        onCorrectSort(item, bin);
        return;
      }

      // Streak saver: protect combo once on wrong sort
      if (_streakSaverActive) {
        _streakSaverActive = false;
        scoreManager.onWrongSort();
        if (bin.isMounted) bin.onWrongDrop();
        audioManager.playWrongSort();
        final isGameOver = livesManager.loseLife();
        onStatsChanged?.call();
        if (isGameOver) _endGame(GameOverReason.livesDepleted);
        return;
      }

      comboTracker.onWrongSort();
      scoreManager.onWrongSort();
      if (bin.isMounted) {
        bin.onWrongDrop();
      }
      audioManager.playWrongSort();

      final isGameOver = livesManager.loseLife();
      onStatsChanged?.call();

      if (isGameOver) {
        _endGame(GameOverReason.livesDepleted);
      }
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('onWrongSort failure: $e\n$st');
      }
    }
  }

  /// Called when an item falls off the bottom of the screen.
  void onItemMissed(WasteItem item) {
    // Streak saver also protects combo on missed items
    if (_streakSaverActive) {
      _streakSaverActive = false;
      scoreManager.onWrongSort();
      final isGameOver = livesManager.loseLife();
      onStatsChanged?.call();
      if (isGameOver) _endGame(GameOverReason.livesDepleted);
      return;
    }

    comboTracker.onWrongSort();
    scoreManager.onWrongSort();

    final isGameOver = livesManager.loseLife();
    onStatsChanged?.call();

    if (isGameOver) {
      _endGame(GameOverReason.livesDepleted);
    }
  }

  void _spawnSparkles(Vector2 position, Color color) {
    for (int i = 0; i < 8; i++) {
      final sparkle = SparkleParticle(
        position: position.clone(),
        color: color.withValues(alpha: 0.8),
        speed: 80 + _random.nextDouble() * 120,
        driftX: (_random.nextDouble() - 0.5) * 150,
        radius: 2 + _random.nextDouble() * 4,
      );
      world.add(sparkle);
    }
  }

  void _endGame(GameOverReason reason) {
    if (_state == GameState.gameOver) return;

    _state = GameState.gameOver;
    _gameOverReason = reason;
    itemSpawner.stop();
    audioManager.stopBackgroundMusic(); // stop game bgm, game over sfx plays next
    audioManager.playGameOver();

    // Remove remaining items
    world.children.whereType<WasteItem>().toList().forEach((item) {
      item.removeFromParent();
    });

    // Build and store final stats with a stable runId.
    // If the player used a revive this run, preserve the original runId so
    // the session play count is not incremented a second time (the revive is
    // a continuation of the same play, not a new one).
    _finalStats = GameStats(
      runId: (_reviveUsed && _finalStats != null)
          ? _finalStats!.runId
          : GameStats.newRunId(),
      score: scoreManager.totalScore,
      accuracy: scoreManager.accuracy,
      maxCombo: comboTracker.maxCombo,
      itemsSorted: scoreManager.totalSorts,
      gameType: isHardcoreMode
          ? 'recycle_rush_hardcore'
          : isTimedMode
              ? 'recycle_rush_timed'
              : 'recycle_rush',
      coinMultiplier: 1.0,
      selectedPowerUpId: selectedPowerUpId,
      wasRevived: _reviveUsed,
    );

    // Show game over overlay
    overlays.remove('hud');
    overlays.add('gameOver');
    onGameOver?.call(_finalStats!);
  }

  /// Continue the same run after a rewarded ad.
  ///
  /// Score/combo/progress are preserved. The player gets exactly one life and resumes.
  /// Uses setLives(1) instead of addLife(1) to be idempotent — guarantees the
  /// player ends up with exactly 1 life regardless of any state inconsistencies
  /// (e.g., duplicate callback invocations from the ad SDK).
  void reviveAfterRewardedAd() {
    if (!canUseRewardedRevive) return;

    _reviveUsed = true;
    livesManager.setLives(1);
    _state = GameState.playing;
    itemSpawner.start();

    overlays.remove('gameOver');
    overlays.add('hud');
    onStatsChanged?.call();
  }

  void pauseGame() {
    if (_state != GameState.playing) return;
    _state = GameState.paused;
    itemSpawner.stop();
    pauseEngine();
    overlays.add('pause');
  }

  void resumeGame() {
    if (_state != GameState.paused) return;
    _state = GameState.playing;
    itemSpawner.start();
    resumeEngine();
    overlays.remove('pause');
  }

  void activatePowerUp() {
    if (selectedPowerUpEffectType == null || _powerUpUsed || _state != GameState.playing) {
      return;
    }

    _powerUpUsed = true;

    switch (selectedPowerUpEffectType) {
      case 'time_freeze':
        _timeFreezeRemaining = 10.0;
        itemSpawner.stop();
      case 'magnet':
        _autoSortRemaining = 5;
      case 'shield':
        _streakSaverActive = true;
    }

    onStatsChanged?.call();
  }

  void restartGame() {
    // Clear all items
    world.children.whereType<WasteItem>().toList().forEach((item) {
      item.removeFromParent();
    });

    overlays.remove('gameOver');
    overlays.remove('pause');

    _startGame();
    onStatsChanged?.call();
  }
}
