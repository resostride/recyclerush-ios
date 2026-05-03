import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'first_launch_login_screen.dart';
import 'main_menu_screen.dart';

/// EcoPlay Studios splash screen — shows logo, then navigates to MainMenuScreen.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeIn;
  late Animation<double> _scale;
  late Animation<double> _fadeOut;

  Future<Widget> _resolveInitialScreen() async {
    final auth = AuthService.instance;

    // Check if the user is already authenticated.
    if (auth.isAuthenticated) {
      // Ensure the first-launch flag is marked as done if they are signed in.
      await auth.markFirstLaunchLoginCompleted();
      return const MainMenuScreen();
    }

    // If not authenticated, always show the login screen (not just on the "first" launch)
    // to ensure the user is signed in with Google before entering the game.
    return const FirstLaunchLoginScreen();
  }

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );

    // Fade + scale in over first 800ms
    _fadeIn = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.28, curve: Curves.easeIn),
      ),
    );
    _scale = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
      ),
    );
    // Fade out over last 400ms
    _fadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.82, 1.0, curve: Curves.easeIn),
      ),
    );

    _controller.forward().then((_) async {
      final nextScreen = await _resolveInitialScreen();
      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => nextScreen,
          transitionDuration: const Duration(milliseconds: 400),
          transitionsBuilder:
              (context, animation, secondaryAnimation, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final opacity = _fadeIn.value * _fadeOut.value;
          return Center(
            child: Opacity(
              opacity: opacity,
              child: Transform.scale(
                scale: _scale.value,
                child: SizedBox(
                  width: 240,
                  height: 240,
                  child: Image.asset(
                    'assets/images/ui/ecoplay_logo.png.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
