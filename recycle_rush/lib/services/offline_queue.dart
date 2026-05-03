import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/game_stats.dart';
import 'coin_service.dart';

/// Queues game results locally when offline and syncs when online.
class OfflineQueue {
  static const String _queueKey = 'offline_game_results_queue';

  /// Save a game result to the offline queue.
  /// Silently skips if a result with the same run_id is already queued.
  static Future<void> enqueue(GameStats stats) async {
    final prefs = await SharedPreferences.getInstance();
    final queue = prefs.getStringList(_queueKey) ?? [];

    // Deduplicate: skip if this run is already in the queue.
    final encoded = jsonEncode(stats.toJson());
    for (final item in queue) {
      try {
        final existing = jsonDecode(item) as Map<String, dynamic>;
        if (existing['run_id'] == stats.runId) {
          debugPrint('Skipping duplicate offline enqueue for run ${stats.runId}');
          return;
        }
      } catch (_) {}
    }

    queue.add(encoded);
    await prefs.setStringList(_queueKey, queue);
    debugPrint('Queued game result offline. Queue size: ${queue.length}');
  }

  /// Try to flush all queued game results to the server.
  /// Returns the number of successfully synced results.
  static Future<int> flush() async {
    final prefs = await SharedPreferences.getInstance();
    final queue = prefs.getStringList(_queueKey) ?? [];

    if (queue.isEmpty) return 0;

    int synced = 0;
    final remaining = <String>[];

    for (final item in queue) {
      try {
        final json = jsonDecode(item) as Map<String, dynamic>;
        // Use fromJson so runId and coinMultiplier are preserved for dedupe + reward.
        final stats = GameStats.fromJson(json);

        // submitGameResultOnce ensures no duplicate Firestore write if this run
        // was already submitted while online before the flush ran.
        final result = await CoinService.instance.submitGameResultOnce(stats);
        if (result != null) {
          synced++;
        } else {
          remaining.add(item);
        }
      } catch (e) {
        // Keep failed items in queue for the next flush attempt.
        remaining.add(item);
        debugPrint('Failed to sync queued result: $e');
      }
    }

    await prefs.setStringList(_queueKey, remaining);
    debugPrint('Synced $synced queued results. Remaining: ${remaining.length}');
    return synced;
  }

  /// Get the number of queued results.
  static Future<int> get pendingCount async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_queueKey) ?? []).length;
  }

  /// Clear the queue.
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_queueKey);
  }
}
