import 'package:flutter/material.dart';
import '../recycle_rush_game.dart';
import '../../widgets/neon_button.dart';
import '../../design/eco_colors.dart';
import '../../services/ads_service.dart';

/// Eco-themed pause overlay with forest green backdrop and leaf icon.
class PauseOverlay extends StatelessWidget {
  final RecycleRushGame game;

  const PauseOverlay({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: EC.overlayGreen,
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 16),
            const DemoBannerAd(
              placement: AdPlacement.gameOverBanner,
            ),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
            // Leaf icon instead of generic pause
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: EC.leafGreen.withValues(alpha: 0.15),
                border: Border.all(
                  color: EC.leafGreen.withValues(alpha: 0.6),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: EC.leafGreen.withValues(alpha: 0.2),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: const Text('🌿', style: TextStyle(fontSize: 42)),
            ),
            const SizedBox(height: 20),
            const Text(
              'PAUSED',
              style: TextStyle(
                color: Colors.white,
                fontSize: 36,
                fontWeight: FontWeight.bold,
                letterSpacing: 6,
              ),
            ),

            // Quick stats row
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '⭐ ${game.scoreManager.totalScore}',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(width: 20),
                  Text(
                    '❤️ ${game.livesManager.currentLives}',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(width: 20),
                  Text(
                    '🔥 ${game.comboTracker.currentStreak}',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),

            NeonButton(
              text: 'RESUME',
              icon: Icons.play_arrow,
              color: EC.leafGreen,
              onPressed: () => game.resumeGame(),
            ),
            const SizedBox(height: 16),
            NeonButton(
              text: 'RESTART',
              icon: Icons.refresh,
              color: EC.sunYellow,
              onPressed: () {
                game.resumeEngine();
                game.restartGame();
              },
            ),
            const SizedBox(height: 16),
            NeonButton(
              text: 'QUIT',
              icon: Icons.exit_to_app,
              color: EC.heartRed,
              onPressed: () {
                game.audioManager.stopBackgroundMusic();
                game.resumeEngine();
                Navigator.of(context).pop();
              },
            ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
