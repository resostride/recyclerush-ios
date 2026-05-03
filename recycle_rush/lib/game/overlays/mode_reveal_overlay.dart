import 'package:flutter/material.dart';
import '../recycle_rush_game.dart';

/// Full-screen splash shown for ~2.5s at game start revealing the assigned mode.
/// Fades out automatically then calls [onComplete].
class ModeRevealOverlay extends StatefulWidget {
  final GameMode mode;
  final VoidCallback onComplete;

  const ModeRevealOverlay({
    super.key,
    required this.mode,
    required this.onComplete,
  });

  @override
  State<ModeRevealOverlay> createState() => _ModeRevealOverlayState();
}

class _ModeRevealOverlayState extends State<ModeRevealOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeIn;
  late final Animation<double> _scaleIn;
  late final Animation<double> _fadeOut;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );

    // Fade+scale in: 0ms → 400ms
    _fadeIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.18, curve: Curves.easeOut),
    );
    _scaleIn = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.20, curve: Curves.elasticOut),
      ),
    );

    // Fade out: 70% → 100%
    _fadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.75, 1.0, curve: Curves.easeIn),
      ),
    );

    _controller.forward().then((_) {
      if (mounted) widget.onComplete();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = _modeConfig(widget.mode);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _fadeIn.value * _fadeOut.value,
          child: Container(
            color: config.bgColor.withValues(alpha: 0.95),
            child: Center(
              child: ScaleTransition(
                scale: _scaleIn,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Mode icon
                    Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.15),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.4),
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        config.icon,
                        size: 60,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // "YOU GOT" label
                    Text(
                      'YOU GOT',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 4,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Mode name
                    Text(
                      config.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Divider
                    Container(
                      width: 60,
                      height: 2,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Mode description chips
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: config.tags
                          .map((tag) => _buildTag(tag))
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _ModeConfig {
  final String title;
  final IconData icon;
  final Color bgColor;
  final List<String> tags;

  const _ModeConfig({
    required this.title,
    required this.icon,
    required this.bgColor,
    required this.tags,
  });
}

_ModeConfig _modeConfig(GameMode mode) {
  switch (mode) {
    case GameMode.classic:
      return const _ModeConfig(
        title: 'CLASSIC',
        icon: Icons.sports_esports_rounded,
        bgColor: Color(0xFF2E7D32), // dark green
        tags: ['5 Lives', 'Endless Waves', 'Normal Speed'],
      );
    case GameMode.timed:
      return const _ModeConfig(
        title: 'TIMED',
        icon: Icons.timer_rounded,
        bgColor: Color(0xFFF57F17), // dark amber
        tags: ['60 Seconds', 'Beat the Clock', 'Normal Speed'],
      );
    case GameMode.hardcore:
      return const _ModeConfig(
        title: 'HARDCORE',
        icon: Icons.flash_on_rounded,
        bgColor: Color(0xFFC62828), // dark red
        tags: ['1 Life', '1.25× Speed', '1.5× Points'],
      );
  }
}
