import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../models/game_stats.dart';
import 'auth_service.dart';
import 'session_service.dart';

/// Manages VRcoin balance, game result submission, and shop purchases.
class CoinService {
  static CoinService? _instance;
  static CoinService get instance => _instance ??= CoinService._();
  CoinService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  // Per-run dedupe: prevents double-writing the same run from multiple UI paths.
  final Map<String, Future<Map<String, dynamic>?>> _inFlight = {};
  final Map<String, Map<String, dynamic>?> _completed = {};

  /// Score-tier coin reward: <1000=0, 1000-1999=2, 2000-2999=4, 3000+=5
  /// [multiplier] applies any active reward bonus.
  int calculateCoinReward(int score, {double multiplier = 1.0}) {
    final int base;
    if (score < 1000) {
      base = 0;
    } else if (score < 2000) {
      base = 2;
    } else if (score < 3000) {
      base = 4;
    } else {
      base = 5;
    }
    return (base * multiplier).floor();
  }

  /// Fetch the current user's VRcoin balance.
  Future<int> getBalance() async {
    try {
      final userId = AuthService.instance.userId;
      if (userId == null) return 0;

      final doc = await _firestore.collection('profiles').doc(userId).get();
      final data = doc.data();
      if (data == null) return 0;

      return (data['vrcoin_balance'] as num?)?.toInt() ?? 0;
    } catch (e) {
      debugPrint('Error fetching balance: $e');
      return 0;
    }
  }

  /// Submit game results, award tier-based coins, and increment session play count.
  /// Returns {coins_earned, new_balance} or null on failure.
  Future<Map<String, dynamic>?> submitGameResult(GameStats stats) async {
    final userId = AuthService.instance.userId;
    if (userId == null) return null;

    final coinsEarned = calculateCoinReward(stats.score, multiplier: stats.coinMultiplier);

    final result = await _fallbackSubmitResult(stats, coinsEarned);
    if (result != null) {
      final gameResultId = result['game_result_id'] as String?;
      // Only increment the session play count for the first game-over of a run.
      // If the player used a rewarded-ad revive, the first game-over already
      // counted this as one play — the post-revive submission must not count again.
      if (!stats.wasRevived) {
        await SessionService.instance.incrementPlayCount(
          gameResultId: gameResultId,
          coinsEarned: coinsEarned,
        );
      }
      // Consume power-up after successful submission (only once, on first game-over)
      if (stats.selectedPowerUpId != null && !stats.wasRevived) {
        await _consumePowerUp(stats.selectedPowerUpId!);
      }
    }
    return result;
  }

  /// Submit a game result at most once per user-run pair.
  /// Safe to call from game-over overlay and results screen simultaneously —
  /// only one Firestore write will occur regardless of call order.
  Future<Map<String, dynamic>?> submitGameResultOnce(GameStats stats) async {
    final userId = AuthService.instance.userId;
    if (userId == null) return null;

    final key = '${userId}_${stats.runId}';

    if (_completed.containsKey(key)) return _completed[key];
    if (_inFlight.containsKey(key)) return await _inFlight[key]!;

    final future = submitGameResult(stats);
    _inFlight[key] = future;
    final result = await future;
    _completed[key] = result;
    _inFlight.remove(key);
    return result;
  }

  Future<Map<String, dynamic>?> _fallbackSubmitResult(GameStats stats, int coinsEarned) async {
    try {
      final userId = AuthService.instance.userId;
      if (userId == null) return null;

      final profileRef = _firestore.collection('profiles').doc(userId);
      final resultRef = profileRef.collection('game_results').doc();

      int newBalance = 0;
      await _firestore.runTransaction((txn) async {
        final profileSnap = await txn.get(profileRef);
        final current = (profileSnap.data()?['vrcoin_balance'] as num?)?.toInt() ?? 0;
        newBalance = current + coinsEarned;

        txn.set(profileRef, {
          'vrcoin_balance': newBalance,
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        txn.set(resultRef, {
          ...stats.toJson(),
          'coins_earned': coinsEarned,
          'created_at': FieldValue.serverTimestamp(),
        });
      });

      await _updateProfileAndLeaderboardStats(
        userId: userId,
        stats: stats,
        coinsEarned: coinsEarned,
        newBalance: newBalance,
      );

      return {
        'coins_earned': coinsEarned,
        'new_balance': newBalance,
        'game_result_id': resultRef.id,
      };
    } catch (e) {
      debugPrint('submitGameResult error: $e');
      return null;
    }
  }

  Future<void> _updateProfileAndLeaderboardStats({
    required String userId,
    required GameStats stats,
    required int coinsEarned,
    int? newBalance,
  }) async {
    final profileRef = _firestore.collection('profiles').doc(userId);
    final modeDoc = switch (stats.gameType) {
      'recycle_rush_timed' => 'timed',
      'recycle_rush_hardcore' => 'hardcore',
      _ => 'classic',
    };
    final leaderboardRef = _firestore
        .collection('leaderboards')
        .doc(modeDoc)
        .collection('entries')
        .doc(userId);

    final user = AuthService.instance.currentUser;
    final displayName =
        (user?.displayName?.trim().isNotEmpty ?? false)
            ? user!.displayName!.trim()
            : (user?.email?.split('@').first ?? 'Eco Player');

    await _firestore.runTransaction((txn) async {
      final profileSnap = await txn.get(profileRef);
      final leaderboardSnap = await txn.get(leaderboardRef);
      final profileData = profileSnap.data() ?? {};
      final leaderboardData = leaderboardSnap.data() ?? {};

      final currentClassic =
          (profileData['leaderboard_best_score_recycle_rush'] as num?)?.toInt() ?? 0;
      final currentTimed =
          (profileData['leaderboard_best_score_recycle_rush_timed'] as num?)?.toInt() ?? 0;
      final currentHardcore =
          (profileData['leaderboard_best_score_recycle_rush_hardcore'] as num?)?.toInt() ?? 0;
      final currentGames = (profileData['games_played'] as num?)?.toInt() ?? 0;
      final currentTotalScore =
          (profileData['lifetime_total_score'] as num?)?.toInt() ?? 0;
      final currentTotalItems =
          (profileData['lifetime_total_items_sorted'] as num?)?.toInt() ?? 0;
      final currentTotalCoins =
          (profileData['lifetime_total_coins_earned'] as num?)?.toInt() ?? 0;
      final currentBestCombo =
          (profileData['lifetime_best_combo'] as num?)?.toInt() ?? 0;

      final bestClassic = stats.gameType == 'recycle_rush'
          ? (stats.score > currentClassic ? stats.score : currentClassic)
          : currentClassic;
      final bestTimed = stats.gameType == 'recycle_rush_timed'
          ? (stats.score > currentTimed ? stats.score : currentTimed)
          : currentTimed;
      final bestHardcore = stats.gameType == 'recycle_rush_hardcore'
          ? (stats.score > currentHardcore ? stats.score : currentHardcore)
          : currentHardcore;

      final profilePatch = <String, dynamic>{
        'display_name': displayName,
        'games_played': currentGames + 1,
        'lifetime_total_score': currentTotalScore + stats.score,
        'lifetime_total_items_sorted': currentTotalItems + stats.itemsSorted,
        'lifetime_total_coins_earned': currentTotalCoins + coinsEarned,
        'lifetime_best_combo': stats.maxCombo > currentBestCombo ? stats.maxCombo : currentBestCombo,
        'leaderboard_best_score_recycle_rush': bestClassic,
        'leaderboard_best_score_recycle_rush_timed': bestTimed,
        'leaderboard_best_score_recycle_rush_hardcore': bestHardcore,
        'last_game_type': stats.gameType,
        'last_score': stats.score,
        'last_accuracy': stats.accuracy,
        'updated_at': FieldValue.serverTimestamp(),
      };
      if (!profileSnap.exists) {
        profilePatch['created_at'] = FieldValue.serverTimestamp();
      }
      if (newBalance != null) {
        profilePatch['vrcoin_balance'] = newBalance;
      }
      txn.set(profileRef, profilePatch, SetOptions(merge: true));

      final currentBoardBest = (leaderboardData['best_score'] as num?)?.toInt() ?? 0;
      final boardBest = stats.score > currentBoardBest ? stats.score : currentBoardBest;
      final leaderboardPatch = <String, dynamic>{
        'uid': userId,
        'display_name': displayName,
        'best_score': boardBest,
        'game_type': stats.gameType,
        'updated_at': FieldValue.serverTimestamp(),
      };
      if (!leaderboardSnap.exists) {
        leaderboardPatch['created_at'] = FieldValue.serverTimestamp();
      }
      txn.set(leaderboardRef, leaderboardPatch, SetOptions(merge: true));
    });
  }

  /// Purchase a shop item via edge function.
  /// Returns {success, new_balance} or null on failure.
  Future<Map<String, dynamic>?> purchaseItem(int itemId) async {
    try {
      final callable = _functions.httpsCallable('purchaseItem');
      final response = await callable.call({'item_id': itemId});
      final data = Map<String, dynamic>.from(response.data as Map);

      return {
        'success': data['success'] == true,
        'new_balance': (data['new_balance'] as num?)?.toInt() ?? await getBalance(),
      };
    } catch (e) {
      debugPrint('purchaseItem callable failed; using firestore fallback: $e');
      return _fallbackPurchaseItem(itemId);
    }
  }

  Future<Map<String, dynamic>?> _fallbackPurchaseItem(int itemId) async {
    try {
      final userId = AuthService.instance.userId;
      if (userId == null) return null;

      final itemQuery = await _firestore
          .collection('shop_items')
          .where('id', isEqualTo: itemId)
          .limit(1)
          .get();
      if (itemQuery.docs.isEmpty) return {'success': false};

      final itemDoc = itemQuery.docs.first;
      final itemData = itemDoc.data();
      final price = (itemData['price'] as num?)?.toInt() ?? 0;

      final profileRef = _firestore.collection('profiles').doc(userId);
      final inventoryRef = _firestore
          .collection('user_inventory')
          .doc(userId)
          .collection('items')
          .doc(itemDoc.id);

      int newBalance = 0;
      await _firestore.runTransaction((txn) async {
        final profileSnap = await txn.get(profileRef);
        final current = (profileSnap.data()?['vrcoin_balance'] as num?)?.toInt() ?? 0;
        if (current < price) {
          throw StateError('insufficient_balance');
        }

        newBalance = current - price;
        txn.set(profileRef, {
          'vrcoin_balance': newBalance,
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        txn.set(inventoryRef, {
          'item_id': itemId,
          'user_id': userId,
          'quantity': FieldValue.increment(1),
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });

      return {'success': true, 'new_balance': newBalance};
    } on StateError catch (_) {
      return {'success': false};
    } catch (e) {
      debugPrint('Error purchasing item: $e');
      return null;
    }
  }

  /// Fetch all active shop items.
  Future<List<Map<String, dynamic>>> getShopItems() async {
    try {
      final response = await _firestore
          .collection('shop_items')
          .where('is_active', isEqualTo: true)
          .orderBy('price')
          .get();

      return response.docs
          .map((doc) => <String, dynamic>{
                ...doc.data(),
                'id': (doc.data()['id'] as num?)?.toInt() ?? int.tryParse(doc.id) ?? 0,
              })
          .toList();
    } catch (e) {
      debugPrint('Error fetching shop items: $e');
      return [];
    }
  }

  /// Fetch the current user's inventory.
  Future<List<Map<String, dynamic>>> getInventory() async {
    try {
      final userId = AuthService.instance.userId;
      if (userId == null) return [];

      final inventorySnap = await _firestore
          .collection('user_inventory')
          .doc(userId)
          .collection('items')
          .get();

      final items = <Map<String, dynamic>>[];
      for (final doc in inventorySnap.docs) {
        final data = doc.data();
        items.add({
          ...data,
          'item_id': (data['item_id'] as num?)?.toInt() ?? int.tryParse(doc.id) ?? 0,
          'user_id': userId,
        });
      }

      return items;
    } catch (e) {
      debugPrint('Error fetching inventory: $e');
      return [];
    }
  }

  /// Consume a power-up by decrementing its quantity in inventory.
  Future<void> _consumePowerUp(String powerUpId) async {
    try {
      final userId = AuthService.instance.userId;
      if (userId == null) return;

      final inventoryRef = _firestore
          .collection('user_inventory')
          .doc(userId)
          .collection('items')
          .doc(powerUpId);

      await inventoryRef.update({
        'quantity': FieldValue.increment(-1),
        'updated_at': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error consuming power-up: $e');
    }
  }
}
