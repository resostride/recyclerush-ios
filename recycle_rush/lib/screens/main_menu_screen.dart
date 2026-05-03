import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../design/eco_colors.dart';
import '../game/managers/audio_manager.dart';
import '../game/recycle_rush_game.dart';
import '../models/game_session.dart';
import '../services/auth_service.dart';
import '../services/offline_queue.dart';
import '../services/session_service.dart';
import 'power_up_selection_screen.dart';
import 'inventory_screen.dart';
import 'shop_screen.dart';
import 'leaderboard_screen.dart';
import 'settings_screen.dart';
import '../services/ads_service.dart';
import '../widgets/neon_button.dart';

/// Eco-themed main menu with earth globe, floating leaves, and menu buttons.
class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _logoController;
  late AnimationController _textController;
  late AnimationController _buttonsController;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _textOpacity;
  late Animation<Offset> _textSlide;
  late Animation<double> _buttonsOpacity;
  late Animation<Offset> _buttonsSlide;
  static const double _timedModeDurationSeconds = 60;

  // Session state
  GameSession? _session;
  bool _sessionLoading = false;
  Timer? _cooldownTimer;

  // Tracks whether the route was obscured (navigated away) so we can
  // refresh the session when the player returns to the main menu.
  bool _routeWasObscured = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _textController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _buttonsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _logoScale = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.elasticOut),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: const Interval(0.0, 0.5)),
    );
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeIn),
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeOut),
    );
    _buttonsOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _buttonsController, curve: Curves.easeIn),
    );
    _buttonsSlide = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _buttonsController, curve: Curves.easeOut),
    );

    _startAnimation();
    // Preload audio then enter menu context (starts menu music)
    AudioManager().preload().then((_) => AudioManager().enterMenuContext());
    _loadSession();
    // Retry any runs that were queued offline during the previous session.
    unawaited(OfflineQueue.flush());
  }

  Future<void> _loadSession() async {
    if (!AuthService.instance.isAuthenticated) return;
    setState(() => _sessionLoading = true);
    final session = await SessionService.instance.getOrCreateSession();
    if (!mounted) return;
    setState(() {
      _session = session;
      _sessionLoading = false;
    });
    _startCooldownTimer();
  }

  void _startCooldownTimer() {
    _cooldownTimer?.cancel();
    if (_session?.isOnCooldown == true) {
      _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) {
          _cooldownTimer?.cancel();
          return;
        }
        // Cooldown expired — refresh session
        if (_session?.cooldownRemaining == Duration.zero) {
          _cooldownTimer?.cancel();
          _loadSession();
          return;
        }
        setState(() {});
      });
    }
  }

  Future<void> _startAnimation() async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    _logoController.forward();
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    _textController.forward();
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    _buttonsController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isCurrent = ModalRoute.of(context)?.isCurrent ?? false;
    if (isCurrent && _routeWasObscured) {
      // Returned to main menu from another screen (e.g. ResultsScreen popped back)
      _routeWasObscured = false;
      _loadSession();
    } else if (!isCurrent) {
      _routeWasObscured = true;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      // Refresh session when app comes to foreground (e.g., returning from game)
      _loadSession();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cooldownTimer?.cancel();
    _logoController.dispose();
    _textController.dispose();
    _buttonsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [EC.splashTop, EC.splashMid, EC.splashBottom],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // Falling leaf decorations (continuous loop)
            FallingLeaf(leftPosition: 30, fontSize: 22, duration: const Duration(seconds: 5)),
            FallingLeaf(leftPosition: 300, fontSize: 18, duration: const Duration(seconds: 6, milliseconds: 500)),
            FallingLeaf(leftPosition: 60, fontSize: 20, duration: const Duration(seconds: 5, milliseconds: 500)),
            FallingLeaf(leftPosition: 320, fontSize: 16, duration: const Duration(seconds: 7)),
            FallingLeaf(leftPosition: 20, fontSize: 14, duration: const Duration(seconds: 4, milliseconds: 500)),
            FallingLeaf(leftPosition: 280, fontSize: 24, duration: const Duration(seconds: 6)),

            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Earth globe logo
                      _MenuAnimatedBuilder(
                        listenable: _logoController,
                        builder: (context, _) {
                          return Opacity(
                            opacity: _logoOpacity.value,
                            child: Transform.scale(
                              scale: _logoScale.value,
                              child: Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const RadialGradient(
                                    colors: [EC.leafGreen, EC.forestGreen],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: EC.leafGreen.withValues(alpha: 0.4),
                                      blurRadius: 30,
                                      spreadRadius: 5,
                                    ),
                                    BoxShadow(
                                      color: EC.skyBlue.withValues(alpha: 0.3),
                                      blurRadius: 50,
                                      spreadRadius: 10,
                                    ),
                                  ],
                                ),
                                child: const Center(
                                  child: Text('🌍', style: TextStyle(fontSize: 56)),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 32),

                      // Title
                      SlideTransition(
                        position: _textSlide,
                        child: FadeTransition(
                          opacity: _textOpacity,
                          child: Column(
                            children: [
                              const Text(
                                'RECYCLE',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 42,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 6,
                                  shadows: [
                                    Shadow(color: Color(0x55000000), offset: Offset(0, 3), blurRadius: 6),
                                  ],
                                ),
                              ),
                              Text(
                                'RUSH!',
                                style: TextStyle(
                                  color: EC.limeGreen,
                                  fontSize: 42,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 6,
                                  shadows: [
                                    Shadow(color: EC.forestGreen.withValues(alpha: 0.5), offset: const Offset(0, 3), blurRadius: 6),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                decoration: BoxDecoration(
                                  color: EC.sunYellow.withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Text(
                                  '🌍  Sort waste, save the world!',
                                  style: TextStyle(
                                    color: EC.textDark,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 48),

                      // Buttons (appear after animations)
                      SlideTransition(
                        position: _buttonsSlide,
                        child: FadeTransition(
                          opacity: _buttonsOpacity,
                          child: Column(
                            children: [
                              // Play button
                              NeonButton(
                                text: _session?.isOnCooldown == true
                                    ? 'ON COOLDOWN'
                                    : 'PLAY',
                                icon: _session?.isOnCooldown == true
                                    ? Icons.lock_clock
                                    : Icons.play_arrow_rounded,
                                color: _session?.isOnCooldown == true
                                    ? EC.textLight
                                    : EC.leafGreen,
                                width: 220,
                                height: 60,
                                fontSize: 22,
                                onPressed: _session?.isOnCooldown == true
                                    ? () {}
                                    : () {
                                        AudioManager().playUiClick();
                                        _openGameWithRandomMode();
                                      },
                              ),
                              const SizedBox(height: 8),
                              _buildSessionBadge(),
                              const SizedBox(height: 12),

                              // Shop button
                              NeonButton(
                                text: 'SHOP',
                                icon: Icons.storefront_rounded,
                                color: EC.sunYellow,
                                width: 180,
                                height: 48,
                                fontSize: 16,
                                onPressed: () {
                                  AudioManager().playUiClick();
                                  Navigator.of(context).push(
                                    PageRouteBuilder(
                                      pageBuilder: (context, animation, secondaryAnimation) =>
                                          const ShopScreen(),
                                      transitionDuration: const Duration(milliseconds: 400),
                                      transitionsBuilder: (context, animation, secondaryAnimation, child) {
                                        return FadeTransition(opacity: animation, child: child);
                                      },
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 12),

                              // Inventory button
                              NeonButton(
                                text: 'INVENTORY',
                                icon: Icons.backpack_rounded,
                                color: EC.leafGreen,
                                width: 180,
                                height: 48,
                                fontSize: 16,
                                onPressed: () {
                                  AudioManager().playUiClick();
                                  Navigator.of(context).push(
                                    PageRouteBuilder(
                                      pageBuilder: (context, animation, secondaryAnimation) =>
                                          const InventoryScreen(),
                                      transitionDuration: const Duration(milliseconds: 400),
                                      transitionsBuilder: (context, animation, secondaryAnimation, child) {
                                        return FadeTransition(opacity: animation, child: child);
                                      },
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 12),

                              // Leaderboard button
                              NeonButton(
                                text: 'LEADERBOARD',
                                icon: Icons.emoji_events_rounded,
                                color: EC.skyBlue,
                                width: 220,
                                height: 48,
                                fontSize: 15,
                                onPressed: () {
                                  AudioManager().playUiClick();
                                  Navigator.of(context).push(
                                    PageRouteBuilder(
                                      pageBuilder: (context, animation, secondaryAnimation) =>
                                          const LeaderboardScreen(),
                                      transitionDuration: const Duration(milliseconds: 400),
                                      transitionsBuilder: (context, animation, secondaryAnimation, child) {
                                        return FadeTransition(opacity: animation, child: child);
                                      },
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 24),

                              // Settings & Info buttons
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _buildIconButton(
                                    Icons.settings_rounded,
                                    'Settings',
                                    EC.textMed,
                                    onTap: () {
                                      AudioManager().playUiClick();
                                      Navigator.of(context).push(
                                        PageRouteBuilder(
                                          pageBuilder: (context, animation, secondaryAnimation) =>
                                              const SettingsScreen(),
                                          transitionDuration: const Duration(milliseconds: 400),
                                          transitionsBuilder: (context, animation, secondaryAnimation, child) {
                                            return FadeTransition(opacity: animation, child: child);
                                          },
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(width: 24),
                                  _buildIconButton(
                                    Icons.info_outline_rounded,
                                    'About',
                                    EC.textMed,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: SafeArea(
                bottom: false,
                child: DemoBannerAd(
                  placement: AdPlacement.mainMenuBanner,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIconButton(
    IconData icon,
    String label,
    Color color, {
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap ?? () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$label — Coming soon!'),
            backgroundColor: EC.cardBg,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              shape: BoxShape.circle,
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(color: color.withValues(alpha: 0.7), fontSize: 10),
          ),
        ],
      ),
    );
  }

  void _openGameWithRandomMode() {
    if (_session?.isOnCooldown == true) return;

    // Guard: leaderboard writes require a valid user identity.
    if (!AuthService.instance.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sign in to play and earn VRcoins!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Randomly pick one of the 3 game modes (equal 33.3% chance each)
    final modes = [GameMode.classic, GameMode.timed, GameMode.hardcore];
    final selectedMode = modes[Random().nextInt(modes.length)];

    AudioManager().stopBackgroundMusic();
    AudioManager().playGameStart();
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            PowerUpSelectionScreen(
              mode: selectedMode,
              timedDurationSeconds: _timedModeDurationSeconds,
            ),
        transitionDuration: const Duration(milliseconds: 400),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  Widget _buildSessionBadge() {
    if (!AuthService.instance.isAuthenticated) return const SizedBox.shrink();
    if (_sessionLoading) return const SizedBox.shrink();
    if (_session == null) return const SizedBox.shrink();

    if (_session!.isOnCooldown) {
      final remaining = _session!.cooldownRemaining;
      final h = remaining.inHours;
      final m = remaining.inMinutes % 60;
      final s = remaining.inSeconds % 60;
      final label = h > 0 ? '${h}h ${m}m' : '${m}m ${s}s';

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('⏳', style: TextStyle(fontSize: 13)),
            const SizedBox(width: 6),
            Text(
              'Next session in $label',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    final plays = _session!.playsRemaining;
    final total = GameSession.maxPlaysPerSession;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🎮', style: TextStyle(fontSize: 13)),
          const SizedBox(width: 6),
          Text(
            '$plays / $total plays left',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuAnimatedBuilder extends AnimatedWidget {
  final Widget Function(BuildContext, Widget?) builder;

  const _MenuAnimatedBuilder({
    required super.listenable,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) => builder(context, null);
}

/// Leaf that continuously falls from top to bottom.
class FallingLeaf extends StatefulWidget {
  final double leftPosition;
  final double fontSize;
  final Duration duration;

  const FallingLeaf({
    required this.leftPosition,
    required this.fontSize,
    this.duration = const Duration(seconds: 5),
    super.key,
  });

  @override
  State<FallingLeaf> createState() => _FallingLeafState();
}

class _FallingLeafState extends State<FallingLeaf>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _positionAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.duration,
      vsync: this,
    )..repeat();

    // Animate from -50 (above screen) to 850 (below screen)
    _positionAnimation = Tween<double>(begin: -50, end: 850).animate(
      CurvedAnimation(parent: _controller, curve: Curves.linear),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _positionAnimation,
      builder: (context, child) {
        final position = _positionAnimation.value;
        // Fade in at top, fade out at bottom
        final opacity = _getOpacity(position);

        return Positioned(
          top: position,
          left: widget.leftPosition,
          child: Opacity(
            opacity: opacity,
            child: Text(
              '🍃',
              style: TextStyle(fontSize: widget.fontSize),
            ),
          ),
        );
      },
    );
  }

  double _getOpacity(double position) {
    // Fade in over first 100px
    if (position < 100) return (position / 100).clamp(0.0, 1.0);
    // Fade out over last 100px
    if (position > 750) return ((850 - position) / 100).clamp(0.0, 1.0);
    // Full opacity in the middle
    return 1.0;
  }
}
