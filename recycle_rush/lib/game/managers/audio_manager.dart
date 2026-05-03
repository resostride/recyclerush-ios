import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flame_audio/flame_audio.dart';

/// Tracks where in the app we are so we know what music to play.
enum _AudioContext { none, menu, game }

/// Singleton audio manager — handles music, SFX, app lifecycle, and
/// screen transitions. One source of truth for all audio state.
class AudioManager with WidgetsBindingObserver {
  // ── Singleton ──────────────────────────────────────────────────────────────
  static final AudioManager _instance = AudioManager._internal();
  factory AudioManager() => _instance;
  AudioManager._internal();

  // Register the lifecycle observer once at startup.
  static bool _observerRegistered = false;
  static void init() {
    if (!_observerRegistered) {
      WidgetsBinding.instance.addObserver(_instance);
      _observerRegistered = true;
    }
  }

  // ── State ──────────────────────────────────────────────────────────────────
  bool _musicEnabled = true;
  bool _sfxEnabled  = true;
  bool _preloaded   = false;
  _AudioContext _context = _AudioContext.none;

  bool get musicEnabled => _musicEnabled;
  bool get sfxEnabled  => _sfxEnabled;

  // ── SFX player pool ────────────────────────────────────────────────────────
  // One player per sound file. Re-triggering a sound cancels the current
  // playback and starts fresh — no stacking, no skipping.
  final Map<String, AudioPlayer> _sfxPlayers = {};

  // ── Preload ────────────────────────────────────────────────────────────────
  Future<void> preload() async {
    if (_preloaded) return; // only load once
    try {
      await FlameAudio.audioCache.loadAll([
        'sfx/correct.ogg',
        'sfx/wrong.ogg',
        'sfx/pickup.ogg',
        'sfx/combo.ogg',
        'sfx/gameover.ogg',
        'sfx/life_lost.ogg',
        'sfx/item_missed.ogg',
        'sfx/shop_purchase.ogg',
        'sfx/ui_click.ogg',
        'music/menu_background.wav',
        'music/background.wav',
        'music/game_start.ogg',
      ]);
      _musicEnabled = true;
      _sfxEnabled   = true;
      _preloaded    = true;
    } catch (e, st) {
      _musicEnabled = false;
      _sfxEnabled   = false;
      if (kDebugMode) debugPrint('AudioManager.preload: $e\n$st');
    }
  }

  // ── App lifecycle ──────────────────────────────────────────────────────────
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        // App going to background — stop everything
        _stopBgm();
        break;
      case AppLifecycleState.resumed:
        // App coming back — resume whatever was playing for this context
        _resumeContextMusic();
        break;
      case AppLifecycleState.inactive:
        // Transitioning (e.g. notification shade) — do nothing
        break;
    }
  }

  // ── Context management (call these on screen transitions) ─────────────────

  /// Call when entering the menu / splash screen.
  void enterMenuContext() {
    _context = _AudioContext.menu;
    _stopBgm();
    if (_musicEnabled) {
      unawaited(_playBgm('music/menu_background.wav', volume: 0.45));
    }
  }

  /// Call when entering the game screen.
  void enterGameContext() {
    _context = _AudioContext.game;
    _stopBgm();
    if (_musicEnabled) {
      unawaited(_playBgm('music/background.wav', volume: 0.50));
    }
  }

  /// Call when leaving a screen entirely (e.g. game screen disposed back to menu).
  void leaveGameContext() {
    if (_context == _AudioContext.game) {
      enterMenuContext();
    }
  }

  // ── Internal BGM helpers ───────────────────────────────────────────────────
  Future<void> _playBgm(String track, {double volume = 0.5}) async {
    try {
      await FlameAudio.bgm.play(track, volume: volume);
    } catch (e, st) {
      if (kDebugMode) debugPrint('AudioManager bgm ($track): $e\n$st');
    }
  }

  void _stopBgm() {
    try {
      FlameAudio.bgm.stop();
    } catch (_) {}
  }

  void _resumeContextMusic() {
    if (!_musicEnabled) return;
    switch (_context) {
      case _AudioContext.menu:
        unawaited(_playBgm('music/menu_background.wav', volume: 0.45));
        break;
      case _AudioContext.game:
        unawaited(_playBgm('music/background.wav', volume: 0.50));
        break;
      case _AudioContext.none:
        break;
    }
  }

  // ── Public music controls (kept for legacy call sites) ────────────────────
  void playMenuMusic()       => enterMenuContext();
  void playBackgroundMusic() => enterGameContext();

  void stopBackgroundMusic() {
    _stopBgm();
    stopAllSfx(); // Kill all queued SFX so they don't bleed past game over
  }

  // ── SFX ───────────────────────────────────────────────────────────────────
  Future<void> _sfx(String asset, {double volume = 1.0}) async {
    if (!_sfxEnabled) return;
    try {
      // Stop the existing instance of this sound (if still playing),
      // then start a fresh one. BGM is on a separate system and unaffected.
      final existing = _sfxPlayers[asset];
      if (existing != null) {
        try { await existing.stop(); } catch (_) {}
      }
      final player = await FlameAudio.play(asset, volume: volume);
      _sfxPlayers[asset] = player;
      // Clean up the slot once playback finishes naturally.
      player.onPlayerComplete.listen((_) {
        if (_sfxPlayers[asset] == player) _sfxPlayers.remove(asset);
      });
    } catch (e, st) {
      if (kDebugMode) debugPrint('AudioManager sfx ($asset): $e\n$st');
    }
  }

  /// Stops all active SFX instantly (e.g. on game over).
  /// BGM is unaffected — use stopBackgroundMusic() for that.
  void stopAllSfx() {
    for (final player in _sfxPlayers.values) {
      try { player.stop(); } catch (_) {}
    }
    _sfxPlayers.clear();
  }

  void playCorrectSort()    => unawaited(_sfx('sfx/correct.ogg',      volume: 0.7));
  void playWrongSort()      => unawaited(_sfx('sfx/wrong.ogg',         volume: 0.7));
  void playPickup()         => unawaited(_sfx('sfx/pickup.ogg',        volume: 0.5));
  void playComboMilestone() => unawaited(_sfx('sfx/combo.ogg',         volume: 0.8));
  void playGameOver()       => unawaited(_sfx('sfx/gameover.ogg',      volume: 0.8));
  void playGameStart()      => unawaited(_sfx('music/game_start.ogg',  volume: 0.7));
  void playLifeLost()       => unawaited(_sfx('sfx/life_lost.ogg',     volume: 0.7));
  void playItemMissed()     => unawaited(_sfx('sfx/item_missed.ogg',   volume: 0.6));
  void playShopPurchase()   => unawaited(_sfx('sfx/shop_purchase.ogg', volume: 0.7));
  void playUiClick()        => unawaited(_sfx('sfx/ui_click.ogg',      volume: 0.5));

  // ── Toggle helpers ────────────────────────────────────────────────────────
  void toggleMusic() {
    _musicEnabled = !_musicEnabled;
    if (_musicEnabled) {
      _resumeContextMusic();
    } else {
      _stopBgm();
    }
  }

  void toggleSfx() => _sfxEnabled = !_sfxEnabled;

  void dispose() {
    _stopBgm();
    FlameAudio.bgm.dispose();
  }
}
