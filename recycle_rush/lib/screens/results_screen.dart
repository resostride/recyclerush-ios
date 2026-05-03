import 'package:flutter/material.dart';
import '../design/eco_colors.dart';
import '../models/game_stats.dart';
import '../widgets/neon_button.dart';
import '../services/coin_service.dart';
import '../services/offline_queue.dart';
import '../services/auth_service.dart';
import '../services/ads_service.dart';

/// Eco-themed post-game results screen showing stats and submitting coin rewards.
class ResultsScreen extends StatefulWidget {
  final GameStats stats;

  const ResultsScreen({super.key, required this.stats});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeIn;
  late Animation<double> _slideUp;

  bool _isSubmitting = false;
  int? _serverCoinsEarned;
  int? _newBalance;
  String? _error;
  bool _shouldShowAds = true;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeIn = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _slideUp = Tween<double>(begin: 60.0, end: 0.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
    );
    _animController.forward();

    _submitResults();

    AdsService.instance.shouldShowAds(forceRefresh: true).then((value) {
      if (mounted) setState(() => _shouldShowAds = value);
    });
  }

  Future<void> _submitResults() async {
    if (!AuthService.instance.isAuthenticated) return;

    setState(() => _isSubmitting = true);

    try {
      // submitGameResultOnce deduplicates against the background submit already
      // triggered by the game-over overlay \u2014 only one Firestore write per run.
      final result =
          await CoinService.instance.submitGameResultOnce(widget.stats);
      if (result != null) {
        setState(() {
          _serverCoinsEarned = result['coins_earned'] as int?;
          _newBalance = result['new_balance'] as int?;
          _isSubmitting = false;
        });
      } else {
        await OfflineQueue.enqueue(widget.stats);
        setState(() {
          _error = 'Saved offline. Will sync later.';
          _isSubmitting = false;
        });
      }
    } catch (e) {
      await OfflineQueue.enqueue(widget.stats);
      setState(() {
        _error = 'Saved offline. Will sync later.';
        _isSubmitting = false;
      });
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stats = widget.stats;
    final coinsEarned = _serverCoinsEarned ?? CoinService.instance.calculateCoinReward(stats.score, multiplier: stats.coinMultiplier);

    return Scaffold(
      backgroundColor: EC.resultsBg,
      body: SafeArea(
        child: _ResultsFadeAnimatedBuilder(
          animation: _animController,
          builder: (context, _) {
            return Opacity(
              opacity: _fadeIn.value,
              child: Transform.translate(
                offset: Offset(0, _slideUp.value),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 32,
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 20),

                      // Earth + trophy
                      const Text('🌍', style: TextStyle(fontSize: 48)),
                      const SizedBox(height: 8),

                      // Title
                      const Text(
                        'RESULTS',
                        style: TextStyle(
                          color: EC.forestGreen,
                          fontSize: 42,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 6,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _getPerformanceLabel(stats),
                        style: TextStyle(
                          color: _getPerformanceColor(stats),
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 36),

                      // Stats card
                      _buildStatsCard(stats),
                      const SizedBox(height: 24),

                      // Coins earned card
                      _buildCoinsCard(coinsEarned),
                      const SizedBox(height: 12),

                      // Sync status
                      if (_isSubmitting)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation(EC.leafGreen),
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Syncing with server...',
                                style: TextStyle(
                                  color: EC.textLight,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.cloud_off,
                                  color: EC.textLight, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                _error!,
                                style: const TextStyle(
                                  color: EC.textLight,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (_newBalance != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: EC.coinGold.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: EC.coinGold.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('🪙',
                                    style: TextStyle(fontSize: 18)),
                                const SizedBox(width: 8),
                                Text(
                                  'Balance: $_newBalance',
                                  style: const TextStyle(
                                    color: EC.earthBrown,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      const SizedBox(height: 20),

                      // Action buttons
                      NeonButton(
                        text: 'MAIN MENU',
                        icon: Icons.home,
                        color: EC.skyBlue,
                        onPressed: () {
                          Navigator.of(context).pop('menu');
                        },
                      ),
                      if (_shouldShowAds) ...[
                        const SizedBox(height: 16),
                        const DemoBannerAd(
                          placement: AdPlacement.resultsBanner,
                          margin: EdgeInsets.zero,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildStatsCard(GameStats stats) {
    return Container(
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
            color: EC.forestGreen.withValues(alpha: 0.10),
            blurRadius: 24,
          ),
        ],
      ),
      child: Column(
        children: [
          _StatRow(
            icon: '🏆',
            label: 'Score',
            value: '${stats.score}',
            color: EC.coinGold,
          ),
          Divider(color: EC.grassLight.withValues(alpha: 0.2), height: 24),
          _StatRow(
            icon: '🎯',
            label: 'Accuracy',
            value: '${stats.accuracy.toStringAsFixed(1)}%',
            color: EC.leafGreen,
          ),
          Divider(color: EC.grassLight.withValues(alpha: 0.2), height: 24),
          _StatRow(
            icon: '🔥',
            label: 'Max Combo',
            value: '${stats.maxCombo}',
            color: EC.comboOrange,
          ),
          Divider(color: EC.grassLight.withValues(alpha: 0.2), height: 24),
          _StatRow(
            icon: '📦',
            label: 'Items Sorted',
            value: '${stats.itemsSorted}',
            color: EC.skyBlue,
          ),
        ],
      ),
    );
  }

  Widget _buildCoinsCard(int coinsEarned) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            EC.coinGold.withValues(alpha: 0.15),
            EC.sunYellow.withValues(alpha: 0.10),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: EC.coinGold.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🪙', style: TextStyle(fontSize: 32)),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'VRcoins Earned',
                style: TextStyle(
                  color: EC.textMed,
                  fontSize: 12,
                ),
              ),
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: coinsEarned),
                duration: const Duration(milliseconds: 1200),
                builder: (context, value, _) {
                  return Text(
                    '+$value',
                    style: const TextStyle(
                      color: EC.earthBrown,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(
                          color: EC.coinGold,
                          blurRadius: 12,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getPerformanceLabel(GameStats stats) {
    if (stats.accuracy >= 90 && stats.maxCombo >= 15) return '⭐ LEGENDARY ⭐';
    if (stats.accuracy >= 80 && stats.maxCombo >= 10) return '🔥 AMAZING';
    if (stats.accuracy >= 70) return '✨ GREAT';
    if (stats.accuracy >= 50) return '👍 GOOD';
    return '💪 KEEP TRYING';
  }

  Color _getPerformanceColor(GameStats stats) {
    if (stats.accuracy >= 90) return EC.coinGold;
    if (stats.accuracy >= 70) return EC.leafGreen;
    if (stats.accuracy >= 50) return EC.skyBlue;
    return EC.textLight;
  }
}

class _StatRow extends StatelessWidget {
  final String icon;
  final String label;
  final String value;
  final Color color;

  const _StatRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(icon, style: const TextStyle(fontSize: 20)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: EC.textMed, fontSize: 14),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 22,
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

class _ResultsFadeAnimatedBuilder extends AnimatedWidget {
  final Widget Function(BuildContext, Widget?) builder;

  const _ResultsFadeAnimatedBuilder({
    required Animation<double> animation,
    required this.builder,
  }) : super(listenable: animation);

  @override
  Widget build(BuildContext context) => builder(context, null);
}
