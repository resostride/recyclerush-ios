import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/game_session.dart';
import 'auth_service.dart';

/// Manages the 3-play session system and 8-hour cooldown per account.
///
/// Session data lives at: profiles/{userId}/session/current
/// Cooldown starts only after the 3rd game is completed.
class SessionService {
  static SessionService? _instance;
  static SessionService get instance => _instance ??= SessionService._();
  SessionService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  DocumentReference _sessionRef(String userId) => _firestore
      .collection('profiles')
      .doc(userId)
      .collection('session')
      .doc('current');

  /// Fetch the current session for [userId].
  /// Returns null if no session exists yet (brand new user).
  Future<GameSession?> getCurrentSession(String userId) async {
    try {
      final doc = await _sessionRef(userId).get();
      if (!doc.exists || doc.data() == null) return null;
      return GameSession.fromJson(
        Map<String, dynamic>.from(doc.data() as Map),
        userId,
      );
    } catch (e) {
      debugPrint('SessionService: error fetching session: $e');
      return null;
    }
  }

  /// Returns true if the player is allowed to start a new game right now.
  /// Automatically creates a fresh session if the cooldown has expired.
  Future<bool> canPlayNow() async {
    final userId = AuthService.instance.userId;
    if (userId == null) return false;

    try {
      final session = await getCurrentSession(userId);

      // Brand new user — no session yet
      if (session == null) {
        await _createSession(userId);
        return true;
      }

      // Still has plays left in current session
      if (session.isActive) return true;

      // Cooldown still running
      if (session.isOnCooldown) return false;

      // Cooldown expired — start fresh session
      await _createSession(userId);
      return true;
    } catch (e) {
      debugPrint('SessionService: error checking canPlayNow: $e');
      return false;
    }
  }

  /// Returns the active session for the current user,
  /// creating one if it doesn't exist or cooldown has expired.
  Future<GameSession?> getOrCreateSession() async {
    final userId = AuthService.instance.userId;
    if (userId == null) return null;

    try {
      final session = await getCurrentSession(userId);

      if (session == null) {
        return await _createSession(userId);
      }

      // Cooldown expired — reset
      if (!session.isActive && !session.isOnCooldown) {
        return await _createSession(userId);
      }

      return session;
    } catch (e) {
      debugPrint('SessionService: error in getOrCreateSession: $e');
      return null;
    }
  }

  /// Call this after each game ends to record the play and
  /// trigger the cooldown after the 3rd game.
  Future<GameSession?> incrementPlayCount({
    String? gameResultId,
    int coinsEarned = 0,
  }) async {
    final userId = AuthService.instance.userId;
    if (userId == null) return null;

    try {
      final session = await getCurrentSession(userId);
      if (session == null || !session.isActive) return session;

      final updatedPlays = session.playsUsed + 1;
      final updatedResultIds = [
        ...session.gameResultIds,
        ...?gameResultId == null ? null : <String>[gameResultId],
      ];
      final updatedCoins = session.totalCoinsEarned + coinsEarned;
      final isLastPlay = updatedPlays >= GameSession.maxPlaysPerSession;

      final patch = <String, dynamic>{
        'playsUsed': updatedPlays,
        'gameResultIds': updatedResultIds,
        'totalCoinsEarned': updatedCoins,
        if (isLastPlay)
          'sessionEndedAt': DateTime.now().toUtc().toIso8601String(),
      };

      await _sessionRef(userId).update(patch);

      return session.copyWith(
        playsUsed: updatedPlays,
        gameResultIds: updatedResultIds,
        totalCoinsEarned: updatedCoins,
        sessionEndedAt: isLastPlay ? DateTime.now() : null,
      );
    } catch (e) {
      debugPrint('SessionService: error incrementing play count: $e');
      return null;
    }
  }

  /// Returns the cooldown time remaining for the current user.
  /// Duration.zero if not on cooldown.
  Future<Duration> getCooldownRemaining() async {
    final userId = AuthService.instance.userId;
    if (userId == null) return Duration.zero;

    final session = await getCurrentSession(userId);
    return session?.cooldownRemaining ?? Duration.zero;
  }

  Future<GameSession> _createSession(String userId) async {
    final session = GameSession(
      userId: userId,
      sessionStartedAt: DateTime.now(),
      playsUsed: 0,
      gameResultIds: [],
      totalCoinsEarned: 0,
    );

    await _sessionRef(userId).set(session.toJson());
    debugPrint('SessionService: created new session for $userId');
    return session;
  }
}
