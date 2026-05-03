import 'dart:async';
import 'package:flutter/material.dart';
import '../recycle_rush_game.dart';
import '../../models/game_stats.dart';
import '../../screens/results_screen.dart';
import '../../widgets/neon_button.dart';
import '../../design/eco_colors.dart';
import '../../services/ads_service.dart';
import '../../services/auth_service.dart';
import '../../services/coin_service.dart';
import '../../services/offline_queue.dart';

/// Eco-themed game over overlay with earthy gradient and eco motivation.
class GameOverOverlay extends StatefulWidget {
  final RecycleRushGame game;

  const GameOverOverlay({super.key, required this.game});

  @override
  State<GameOverOverlay> createState() => _GameOverOverlayState();
}

class _GameOverOverlayState extends State<GameOverOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeIn;
  late Animation<double> _slideUp;
  late GameStats _stats;
  bool _isProcessingRewarded = false;
  bool _shouldShowAds = true;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeIn = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _slideUp = Tween<double>(begin: 50.0, end: 0.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
    );
    _animController.forward();

    // Use the canonical stats stored on the game instance (carries the stable runId).
    // Fall back to building from managers only as a defensive measure.
    _stats = widget.game.finalStats ?? GameStats(
      runId: GameStats.newRunId(),
      score: widget.game.scoreManager.totalScore,
      accuracy: widget.game.scoreManager.accuracy,
      maxCombo: widget.game.comboTracker.maxCombo,
      itemsSorted: widget.game.scoreManager.totalSorts,
      gameType: widget.game.isHardcoreMode
          ? 'recycle_rush_hardcore'
          : widget.game.isTimedMode
              ? 'recycle_rush_timed'
              : 'recycle_rush',
      coinMultiplier: widget.game.isHardcoreMode
          ? RecycleRushGame.hardcorePointMultiplier
          : 1.0,
    );

    // Submit in the background immediately — covers Play Again / Main Menu taps
    // that bypass the results screen.
    unawaited(_submitInBackground());

    AdsService.instance.shouldShowAds(forceRefresh: true).then((value) {
      if (mounted) setState(() => _shouldShowAds = value);
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  /// Fire-and-forget submission — ensures the run is submitted even if the
  /// player never navigates to the results screen.
  Future<void> _submitInBackground() async {
    if (!AuthService.instance.isAuthenticated) return;
    try {
      final result = await CoinService.instance.submitGameResultOnce(_stats);
      if (result == null) {
        await OfflineQueue.enqueue(_stats);
      }
    } catch (_) {
      await OfflineQueue.enqueue(_stats);
    }
  }

  Future<void> _navigateToResults() async {
    await AdsService.instance.showInterstitial(
      placement: AdPlacement.postGameInterstitial,
      context: context,
      isPremium: !_shouldShowAds,
      onDismissed: () {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                ResultsScreen(stats: _stats),
            transitionDuration: const Duration(milliseconds: 500),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
          ),
        );
      },
    );
  }

  Future<void> _continueAfterRewardedAd() async {
    if (_isProcessingRewarded || !widget.game.canUseRewardedRevive) return;
    setState(() => _isProcessingRewarded = true);

    await AdsService.instance.showRewarded(
      placement: AdPlacement.rewardedRevive,
      context: context,
      isPremium: !_shouldShowAds,
      onEarned: () {
        widget.game.reviveAfterRewardedAd();
      },
      onDismissed: () {
        if (mounted) {
          setState(() => _isProcessingRewarded = false);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return _GameOverAnimatedBuilder(
      animation: _animController,
      builder: (context, _) {
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                EC.overlayGreen.withValues(alpha: 0.95 * _fadeIn.value),
                const Color(0xDD2E3B2E).withValues(alpha: 0.95 * _fadeIn.value),
              ],
            ),
          ),
          child: Center(
            child: Opacity(
              opacity: _fadeIn.value,
              child: Transform.translate(
                offset: Offset(0, _slideUp.value),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DemoBannerAd(
                          placement: AdPlacement.gameOverBanner,
                          margin: const EdgeInsets.only(bottom: 14),
                        ),

                        // Sad earth + game over
                        const Text('🌍', style: TextStyle(fontSize: 56)),
                        const SizedBox(height: 8),
                        const Text(
                          'GAME OVER',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 42,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 6,
                          ),
                        ),
                        if (widget.game.gameOverReason == GameOverReason.timeUp) ...[
                          const SizedBox(height: 10),
                          const Text(
                            "TIME'S UP",
                            style: TextStyle(
                              color: EC.sunYellow,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),

                        // Eco motivation
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: EC.leafGreen.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'You diverted ${_stats.itemsSorted} items from landfill!',
                            style: const TextStyle(
                              color: EC.limeGreen,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Stats card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: EC.cardBg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: EC.leafGreen.withValues(alpha: 0.3),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: EC.forestGreen.withValues(alpha: 0.15),
                                blurRadius: 20,
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              _StatRow(
                                icon: '🏆',
                                label: 'Score',
                                value: '${_stats.score}',
                                color: EC.coinGold,
                              ),
                              Divider(color: EC.grassLight.withValues(alpha: 0.2), height: 24),
                              _StatRow(
                                icon: '🎯',
                                label: 'Accuracy',
                                value:
                                    '${_stats.accuracy.toStringAsFixed(1)}%',
                                color: EC.leafGreen,
                              ),
                              Divider(color: EC.grassLight.withValues(alpha: 0.2), height: 24),
                              _StatRow(
                                icon: '🔥',
                                label: 'Max Combo',
                                value: '${_stats.maxCombo}',
                                color: EC.comboOrange,
                              ),
                              Divider(color: EC.grassLight.withValues(alpha: 0.2), height: 24),
                              _StatRow(
                                icon: '📦',
                                label: 'Items Sorted',
                                value: '${_stats.itemsSorted}',
                                color: EC.skyBlue,
                              ),
                              Divider(color: EC.grassLight.withValues(alpha: 0.2), height: 24),
                              _StatRow(
                                icon: '🪙',
                                label: 'VRcoins Earned',
                                value: '+${CoinService.instance.calculateCoinReward(_stats.score, multiplier: _stats.coinMultiplier)}',
                                color: EC.coinGold,
                                isBig: true,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Action buttons
                        if (widget.game.canUseRewardedRevive) ...[
                          NeonButton(
                            text: _shouldShowAds
                                ? (_isProcessingRewarded
                                    ? 'PLAYING DEMO AD...'
                                    : 'WATCH AD TO CONTINUE')
                                : 'CONTINUE (PREMIUM)',
                            icon: Icons.ondemand_video,
                            color: EC.limeGreen,
                            onPressed: _isProcessingRewarded
                                ? () {}
                                : _continueAfterRewardedAd,
                          ),
                          const SizedBox(height: 16),
                        ],

                        NeonButton(
                          text: 'VIEW RESULTS',
                          icon: Icons.bar_chart,
                          color: EC.sunYellow,
                          onPressed: _navigateToResults,
                        ),
                        const SizedBox(height: 16),
                        NeonButton(
                          text: 'MAIN MENU',
                          icon: Icons.home,
                          color: EC.skyBlue,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StatRow extends StatelessWidget {
  final String icon;
  final String label;
  final String value;
  final Color color;
  final bool isBig;

  const _StatRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.isBig = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(icon, style: TextStyle(fontSize: isBig ? 24 : 20)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: EC.textMed,
              fontSize: isBig ? 16 : 14,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: isBig ? 24 : 20,
            fontWeight: FontWeight.bold,
            shadows: [
              Shadow(color: color.withValues(alpha: 0.5), blurRadius: 8),
            ],
          ),
        ),
      ],
    );
  }
}

class _GameOverAnimatedBuilder extends AnimatedWidget {
  final Widget Function(BuildContext, Widget?) builder;

  const _GameOverAnimatedBuilder({
    required Animation<double> animation,
    required this.builder,
  }) : super(listenable: animation);

  @override
  Widget build(BuildContext context) => builder(context, null);
}
