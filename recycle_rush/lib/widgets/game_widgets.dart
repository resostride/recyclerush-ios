import 'package:flutter/material.dart';
import '../design/eco_colors.dart'; // ignore: unused_import — EC used in CoinDisplay

/// Displays VRcoin balance with animated counter — eco theme.
class CoinDisplay extends StatelessWidget {
  final int balance;
  final double fontSize;

  const CoinDisplay({
    super.key,
    required this.balance,
    this.fontSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: EC.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: EC.coinGold.withValues(alpha: 0.5),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: EC.coinGold.withValues(alpha: 0.2),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🪙', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 6),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: balance),
            duration: const Duration(milliseconds: 800),
            builder: (context, value, child) {
              return Text(
                '$value',
                style: TextStyle(
                  color: EC.earthBrown,
                  fontSize: fontSize,
                  fontWeight: FontWeight.bold,
                  shadows: [
                    Shadow(
                      color: EC.coinGold.withValues(alpha: 0.5),
                      blurRadius: 8,
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Shows lives as heart icons — eco red.
class LifeIndicator extends StatelessWidget {
  final int currentLives;
  final int maxLives;

  const LifeIndicator({
    super.key,
    required this.currentLives,
    this.maxLives = 5,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(maxLives, (index) {
        final isFilled = index < currentLives;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Icon(
              isFilled ? Icons.favorite : Icons.favorite_border,
              key: ValueKey('$index-$isFilled'),
              color: isFilled
                  ? const Color(0xFFD07070) // muted soft red
                  : const Color(0xFFD07070).withValues(alpha: 0.25),
              size: 22,
              shadows: null,
            ),
          ),
        );
      }),
    );
  }
}

/// Combo multiplier display with eco-themed glow.
class ComboDisplay extends StatelessWidget {
  final int streak;
  final double multiplier;

  const ComboDisplay({
    super.key,
    required this.streak,
    required this.multiplier,
  });

  @override
  Widget build(BuildContext context) {
    if (streak == 0) return const SizedBox.shrink();

    Color glowColor;
    if (multiplier >= 3.0) {
      glowColor = const Color(0xFFD07070); // muted red
    } else if (multiplier >= 2.0) {
      glowColor = const Color(0xFFCC8860); // muted orange
    } else if (multiplier >= 1.5) {
      glowColor = const Color(0xFFB8A040); // muted gold
    } else {
      glowColor = const Color(0xFF7A9080); // muted sage
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.8, end: 1.0),
      duration: const Duration(milliseconds: 200),
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: glowColor.withValues(alpha: 0.35)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${multiplier}x',
                  style: TextStyle(
                    color: glowColor,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '🔥 $streak',
                  style: TextStyle(
                    color: glowColor.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
