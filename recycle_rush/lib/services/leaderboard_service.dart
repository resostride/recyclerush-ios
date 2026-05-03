import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/leaderboard_entry.dart';
import 'auth_service.dart';

class _CacheEntry {
  final List<LeaderboardEntry> entries;
  final DateTime timestamp;

  _CacheEntry(this.entries) : timestamp = DateTime.now();

  bool get isExpired => DateTime.now().difference(timestamp).inMinutes >= 5;
}

class LeaderboardService {
  static LeaderboardService? _instance;
  static LeaderboardService get instance => _instance ??= LeaderboardService._();
  LeaderboardService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Map<String, _CacheEntry> _cache = {};
  static const String _storageKeyPrefix = 'cached_leaderboard_';
  bool _lastFetchFromDisk = false;

  /// Whether the last [getTopPlayers] call returned data from the disk cache.
  bool get isLastFetchFromDisk => _lastFetchFromDisk;

  /// Maps a game type string to the Firestore leaderboard document name.
  static String _modeDoc(String gameType) => switch (gameType) {
    'recycle_rush_timed' => 'timed',
    'recycle_rush_hardcore' => 'hardcore',
    _ => 'classic',
  };

  /// Returns top [limit] players for the requested mode, ordered by
  /// best_score DESC then updated_at ASC (First-come-first-served tie-breaking).
  Future<List<LeaderboardEntry>> getTopPlayers({
    required String gameType,
    int limit = 10,
    bool forceRefresh = false,
  }) async {
    final mode = _modeDoc(gameType);
    
    if (!forceRefresh && _cache.containsKey(mode) && !_cache[mode]!.isExpired) {
      _lastFetchFromDisk = false;
      return _cache[mode]!.entries;
    }

    try {
      final snap = await _firestore
          .collection('leaderboards')
          .doc(mode)
          .collection('entries')
          .orderBy('best_score', descending: true)
          .orderBy('updated_at', descending: false)
          .limit(limit)
          .get();

      final entries = snap.docs.map((doc) {
        final data = doc.data();
        final score = (data['best_score'] as num?)?.toInt() ?? 0;
        final name = (data['display_name'] as String?)?.trim();

        return LeaderboardEntry(
          uid: doc.id,
          displayName: (name == null || name.isEmpty) ? 'Eco Player' : name,
          bestScore: score,
        );
      }).toList();

      // Update both memory and disk cache
      _lastFetchFromDisk = false;
      _cache[mode] = _CacheEntry(entries);
      _saveToDisk(mode, entries);
      
      return entries;
    } catch (e) {
      // If network fails, try to load from disk cache
      final diskEntries = await _loadFromDisk(mode);
      if (diskEntries != null) {
        _lastFetchFromDisk = true;
        return diskEntries;
      }
      rethrow;
    }
  }

  Future<void> _saveToDisk(String mode, List<LeaderboardEntry> entries) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = entries.map((e) => {
        'uid': e.uid,
        'display_name': e.displayName,
        'best_score': e.bestScore,
      }).toList();
      await prefs.setString('$_storageKeyPrefix$mode', jsonEncode(data));
    } catch (_) {}
  }

  Future<List<LeaderboardEntry>?> _loadFromDisk(String mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_storageKeyPrefix$mode');
      if (raw == null) return null;
      
      final list = jsonDecode(raw) as List;
      return list.map((item) => LeaderboardEntry(
        uid: item['uid'],
        displayName: item['display_name'],
        bestScore: item['best_score'],
      )).toList();
    } catch (_) {
      return null;
    }
  }

  /// Updates the user's name across all leaderboard sub-collections.
  /// Should be called whenever a user updates their profile name.
  Future<void> updateDisplayNameOnLeaderboards(String newName) async {
    final uid = AuthService.instance.userId;
    if (uid == null) return;

    final batch = _firestore.batch();
    final modes = ['classic', 'timed', 'hardcore'];

    for (final mode in modes) {
      final ref = _firestore
          .collection('leaderboards')
          .doc(mode)
          .collection('entries')
          .doc(uid);
      
      // Use set with merge to avoid error if the doc doesn't exist for a specific mode
      batch.set(ref, {
        'display_name': newName,
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    await batch.commit();
  }

  /// Clears in-memory and disk leaderboard caches.
  Future<void> clearLocalCache() async {
    _cache.clear();
    _lastFetchFromDisk = false;

    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs.getKeys()) {
        if (key.startsWith(_storageKeyPrefix)) {
          await prefs.remove(key);
        }
      }
    } catch (_) {}
  }

  /// Calculates the rank of a specific score by counting how many entries
  /// have a higher best_score.
  Future<int> getUserRank({
    required String gameType,
    required int score,
  }) async {
    if (score <= 0) return 0;

    final mode = _modeDoc(gameType);
    final countSnap = await _firestore
        .collection('leaderboards')
        .doc(mode)
        .collection('entries')
        .where('best_score', isGreaterThan: score)
        .count()
        .get();

    // Rank is (number of people above you) + 1
    return (countSnap.count ?? 0) + 1;
  }

  /// Fetches the current user's best score for a specific game type.
  Future<int> getUserBestScore(String gameType) async {
    final uid = AuthService.instance.userId;
    if (uid == null) return 0;

    final snap = await _firestore.collection('profiles').doc(uid).get();
    final data = snap.data();
    if (data == null) return 0;

    final key = switch (gameType) {
      'recycle_rush_timed' => 'leaderboard_best_score_recycle_rush_timed',
      'recycle_rush_hardcore' => 'leaderboard_best_score_recycle_rush_hardcore',
      _ => 'leaderboard_best_score_recycle_rush',
    };

    return (data[key] as num?)?.toInt() ?? 0;
  }
}

