import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'firebase_options.dart';
import 'game/managers/audio_manager.dart';
import 'screens/splash_screen.dart';
import 'services/ads_service.dart';
import 'services/offline_queue.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AudioManager.init(); // register lifecycle observer once

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Non-blocking flush: retry any runs queued during the previous offline session.
  unawaited(OfflineQueue.flush());

  await AdsService.instance.initialize();

  // Lock portrait orientation
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  // Set system UI overlay style for eco theme
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Color(0xFFF1F8E9),
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const RecycleRushApp());
}

class RecycleRushApp extends StatelessWidget {
  const RecycleRushApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Recycle Rush',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF1F8E9),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF2E7D32),
          secondary: Color(0xFF43A047),
          surface: Color(0xFFFAFDF7),
          error: Color(0xFFE53935),
        ),
        fontFamily: 'Roboto',
        snackBarTheme: SnackBarThemeData(
          backgroundColor: const Color(0xFFFAFDF7),
          contentTextStyle: const TextStyle(color: Color(0xFF1A2E1A)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          behavior: SnackBarBehavior.floating,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
