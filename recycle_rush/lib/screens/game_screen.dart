import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import '../game/recycle_rush_game.dart';
import '../game/managers/audio_manager.dart';
import '../game/overlays/hud_overlay.dart';
import '../game/overlays/pause_overlay.dart';
import '../game/overlays/game_over_overlay.dart';
import '../game/overlays/mode_reveal_overlay.dart';

/// Screen that hosts the Flame GameWidget and all overlays.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    this.mode = GameMode.classic,
    this.timedDurationSeconds = RecycleRushGame.defaultTimedDurationSeconds,
    this.selectedPowerUpId,
    this.selectedPowerUpEffectType,
  });

  final GameMode mode;
  final double timedDurationSeconds;
  final String? selectedPowerUpId;
  final String? selectedPowerUpEffectType;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final RecycleRushGame _game;
  bool _showingModeReveal = true;

  @override
  void initState() {
    super.initState();
    _game = RecycleRushGame(
      mode: widget.mode,
      timedDurationSeconds: widget.timedDurationSeconds,
      selectedPowerUpId: widget.selectedPowerUpId,
      selectedPowerUpEffectType: widget.selectedPowerUpEffectType,
    );
    // Switch to game music context — stops menu music, starts game music
    AudioManager().enterGameContext();
  }

  @override
  void dispose() {
    // Return to menu music context when leaving game screen
    AudioManager().leaveGameContext();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          if (_game.state == GameState.playing) {
            _game.pauseGame();
          } else {
            Navigator.of(context).pop();
          }
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F8E9),
        body: Stack(
          children: [
            // Game widget always rendered underneath
            GameWidget(
              game: _game,
              overlayBuilderMap: {
                'hud': (context, game) =>
                    HudOverlay(game: game as RecycleRushGame),
                'pause': (context, game) =>
                    PauseOverlay(game: game as RecycleRushGame),
                'gameOver': (context, game) =>
                    GameOverOverlay(game: game as RecycleRushGame),
              },
              loadingBuilder: (context) => const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      valueColor:
                          AlwaysStoppedAnimation(Color(0xFF43A047)),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Loading...',
                      style: TextStyle(
                        color: Color(0xFF1A2E1A),
                        fontSize: 16,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
              errorBuilder: (context, error) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline,
                          color: Color(0xFFE53935), size: 48),
                      const SizedBox(height: 16),
                      Text(
                        'Something went wrong:\n$error',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Color(0xFF1A2E1A), fontSize: 14),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFFFFF),
                          foregroundColor: const Color(0xFF4A4761),
                        ),
                        child: const Text('Back to Menu'),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Mode reveal splash — covers game for ~2.5s then fades out
            if (_showingModeReveal)
              ModeRevealOverlay(
                mode: widget.mode,
                onComplete: () {
                  if (mounted) {
                    setState(() => _showingModeReveal = false);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}
