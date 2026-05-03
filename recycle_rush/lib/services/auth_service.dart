import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef SignInOutcome = ({bool success, String? message});

/// Manages Firebase Auth: Google Sign-In + anonymous auth.
class AuthService {
  static AuthService? _instance;
  static AuthService get instance => _instance ??= AuthService._();
  AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  static const String _firstLoginDoneKey = 'first_login_completed';
  bool _googleSignInInitialized = false;

  /// Current authenticated user (null if not signed in).
  User? get currentUser => _auth.currentUser;

  /// Whether the user is currently authenticated.
  bool get isAuthenticated => currentUser != null;

  /// Get the current user's ID.
  String? get userId => currentUser?.uid;

  /// Get the current access token for API calls.
  Future<String?> getAccessToken() async {
    final user = currentUser;
    if (user == null) {
      return null;
    }
    return user.getIdToken();
  }

  String _getServerClientId() {
    const fromEnv = String.fromEnvironment(
      'GOOGLE_SIGN_IN_SERVER_CLIENT_ID',
      defaultValue: '',
    );
    if (fromEnv.isNotEmpty) return fromEnv;

    // Fallback to project's Web Client ID (from google-services.json)
    return '919392784726-rheurkj9skcv6gnhpc5d70bof7a6h4r0.apps.googleusercontent.com';
  }

  /// Sign in with Google using native Firebase flow.
  /// Requires GOOGLE_SIGN_IN_SERVER_CLIENT_ID dart-define on Android.
  Future<SignInOutcome> signInWithGoogle() async {
    try {
      final serverClientId = _getServerClientId();

      if (!_googleSignInInitialized) {
        await _googleSignIn.initialize(serverClientId: serverClientId);
        _googleSignInInitialized = true;
      }

      final account = await _googleSignIn.authenticate();

      final auth = account.authentication;

      final credential = GoogleAuthProvider.credential(
        idToken: auth.idToken,
      );

      await _auth.signInWithCredential(credential);
      await _ensureProfileDocument();
      return (success: _auth.currentUser != null, message: null);
    } on GoogleSignInException catch (e) {
      // Credential Manager can fail reauth on stale emulator/device sessions.
      // Clear local Google state and retry once.
      if (e.toString().contains('Account reauth failed')) {
        try {
          await _googleSignIn.signOut();
          await _googleSignIn.disconnect();
        } catch (_) {
          // Ignore cleanup errors and continue with retry.
        }

        try {
          final serverClientId = _getServerClientId();
          await _googleSignIn.initialize(serverClientId: serverClientId);
          final account = await _googleSignIn.authenticate();

          final auth = account.authentication;

          final credential = GoogleAuthProvider.credential(
            idToken: auth.idToken,
          );

          await _auth.signInWithCredential(credential);
          await _ensureProfileDocument();
          return (success: _auth.currentUser != null, message: null);
        } catch (retryError) {
          debugPrint('Google Sign-In retry error: $retryError');
          return (
            success: false,
            message: 'Google sign-in could not complete. Please try again.',
          );
        }
      }

      debugPrint('Google Sign-In error: $e');
      final errorText = e.toString().toLowerCase();
      if (errorText.contains('cancel') || errorText.contains('dismiss')) {
        return (success: false, message: null);
      }
      return (
        success: false,
        message: 'Google sign-in failed. Check your connection and try again.',
      );
    } catch (e) {
      debugPrint('Google Sign-In error: $e');
      return (
        success: false,
        message: 'Google sign-in failed. Check your connection and try again.',
      );
    }
  }

  /// Sign out the current user.
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _auth.signOut();
    } catch (e) {
      debugPrint('Sign-Out error: $e');
    }
  }

  /// Sign out and clear local auth gate state so the login flow runs again.
  Future<void> signOutAndClearLocalState() async {
    try {
      await _googleSignIn.signOut();
    } catch (e) {
      debugPrint('Google sign-out error: $e');
    }

    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint('Firebase sign-out error: $e');
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_firstLoginDoneKey);
    } catch (e) {
      debugPrint('Failed to clear first-launch gate: $e');
    }
  }

  /// Listen to auth state changes.
  Stream<User?> get onAuthStateChange => _auth.authStateChanges();

  /// Returns true only until first successful authenticated login is completed.
  Future<bool> isFirstLaunchLoginRequired() async {
    final prefs = await SharedPreferences.getInstance();
    final completed = prefs.getBool(_firstLoginDoneKey) ?? false;
    return !completed;
  }

  /// Marks first-launch login gate as completed.
  Future<void> markFirstLaunchLoginCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_firstLoginDoneKey, true);
  }

  /// Ensures a profile document exists immediately after sign-in.
  ///
  /// This improves first-run Firestore visibility and allows subsequent
  /// profile/session-dependent features to work predictably.
  Future<void> _ensureProfileDocument() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final displayName =
        (user.displayName?.trim().isNotEmpty ?? false)
            ? user.displayName!.trim()
            : (user.email?.split('@').first ?? 'Eco Player');

    try {
      await _firestore.collection('profiles').doc(user.uid).set({
        'display_name': displayName,
        'email': user.email,
        'updated_at': FieldValue.serverTimestamp(),
        'last_login_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      // Never block authentication success on profile bootstrap failure.
      debugPrint('AuthService: failed to ensure profile document: $e');
    }
  }
}
