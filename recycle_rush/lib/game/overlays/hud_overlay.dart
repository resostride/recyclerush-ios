import 'package:flutter/material.dart';
import '../recycle_rush_game.dart';
import '../../widgets/game_widgets.dart';

/// In-game HUD overlay with eco theme — score, combo, lives, optional timer.
class HudOverlay extends StatefulWidget {
  final RecycleRushGame game;

  const HudOverlay({super.key, required this.game});

  @override
  State<HudOverlay> createState() => _HudOverlayState();
}

class _HudOverlayState extends State<HudOverlay> {
  @override
  void initState() {
    super.initState();
    widget.game.onStatsChanged = () {
      if (mounted) setState(() {});
    };
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 390;

          return Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 12,
              vertical: 8,
            ),
            child: Column(
              children: [
                // Timed mode countdown
                if (game.isTimedMode) ...[
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.70),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color:
                              const Color(0xFFFFB300).withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('⏱️', style: TextStyle(fontSize: 14)),
                          const SizedBox(width: 6),
                          Text(
                            '${game.timeRemainingSeconds}s',
                            style: const TextStyle(
                              color: Color(0xFF795548),
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],

                if (compact) ...[
                  Row(
                    children: [
                      _buildScorePill(game),
                      const Spacer(),
                      _buildPauseButton(game, compact: true),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ComboDisplay(
                        streak: game.comboTracker.currentStreak,
                        multiplier: game.comboTracker.currentMultiplier,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      LifeIndicator(
                        currentLives: game.livesManager.currentLives,
                        maxLives: game.isHardcoreMode ? 1 : 5,
                      ),
                      if (game.selectedPowerUpId != null) ...[
                        const SizedBox(width: 8),
                        _buildPowerUpButton(game, compact: true),
                      ],
                    ],
                  ),
                ] else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildScorePill(game),
                      Expanded(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: ComboDisplay(
                              streak: game.comboTracker.currentStreak,
                              multiplier: game.comboTracker.currentMultiplier,
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          LifeIndicator(
                            currentLives: game.livesManager.currentLives,
                            maxLives: game.isHardcoreMode ? 1 : 5,
                          ),
                          const SizedBox(width: 8),
                          if (game.selectedPowerUpId != null)
                            _buildPowerUpButton(game),
                          const SizedBox(width: 8),
                          _buildPauseButton(game),
                        ],
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildScorePill(RecycleRushGame game) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.70),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF5A8C5E).withValues(alpha: 0.30),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('⭐', style: TextStyle(fontSize: 13)),
          const SizedBox(width: 5),
          Text(
            '${game.scoreManager.totalScore}',
            style: const TextStyle(
              color: Color(0xFF4A6741),
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPauseButton(RecycleRushGame game, {bool compact = false}) {
    return GestureDetector(
      onTap: () => game.pauseGame(),
      child: Container(
        padding: EdgeInsets.all(compact ? 6 : 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.70),
          shape: BoxShape.circle,
          border: Border.all(
            color: const Color(0xFF78909C).withValues(alpha: 0.30),
          ),
        ),
        child: Icon(
          Icons.pause,
          color: const Color(0xFF546E7A),
          size: compact ? 16 : 17,
        ),
      ),
    );
  }

  Widget _buildPowerUpButton(RecycleRushGame game, {bool compact = false}) {
    final effectType = game.selectedPowerUpEffectType;
    final used = game.powerUpUsed;
    final icon = _getPowerUpIcon(effectType);

    // Derive label and color based on effect state
    String label;
    Color labelColor;
    if (!used) {
      label = 'READY';
      labelColor = const Color(0xFFFFB300);
    } else if (effectType == 'time_freeze' && game.isTimeFrozen) {
      label = '${game.timeFreezeSecondsLeft}s';
      labelColor = const Color(0xFF42A5F5);
    } else if (effectType == 'magnet' && game.autoSortRemaining > 0) {
      label = '×${game.autoSortRemaining}';
      labelColor = const Color(0xFF66BB6A);
    } else {
      label = 'USED';
      labelColor = const Color(0xFF9E9E9E);
    }

    final isActive = !used ||
        (effectType == 'time_freeze' && game.isTimeFrozen) ||
        (effectType == 'magnet' && game.autoSortRemaining > 0);

    return GestureDetector(
      onTap: used ? null : () => game.activatePowerUp(),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: compact ? 80 : 90),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 7 : 8,
            vertical: compact ? 4 : 5,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: isActive ? 0.70 : 0.40),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: labelColor.withValues(alpha: isActive ? 0.40 : 0.20),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(icon, style: TextStyle(fontSize: compact ? 11 : 12)),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    color: labelColor,
                    fontSize: compact ? 9 : 10,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getPowerUpIcon(String? effectType) {
    switch (effectType) {
      case 'time_freeze':
        return '⏱️';
      case 'magnet':
        return '🧲';
      case 'shield':
        return '🛡️';
      default:
        return '🎁';
    }
  }
}
