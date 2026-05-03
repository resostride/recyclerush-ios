/// Holds the final stats from a completed game session.
class GameStats {
  /// Stable unique identifier for this run — used for submission deduplication.
  final String runId;
  final int score;
  final double accuracy;
  final int maxCombo;
  final int itemsSorted;
  final String gameType;
  final double coinMultiplier;
  final String? selectedPowerUpId;
  /// True when the player used a rewarded-ad revive during this run.
  /// When true, the session play count is NOT incremented a second time —
  /// the revive is a continuation of the same play, not a new one.
  final bool wasRevived;

  GameStats({
    required this.runId,
    required this.score,
    required this.accuracy,
    required this.maxCombo,
    required this.itemsSorted,
    this.gameType = 'recycle_rush',
    this.coinMultiplier = 1.0,
    this.selectedPowerUpId,
    this.wasRevived = false,
  });

  /// Generate a stable unique run identifier.
  static String newRunId() =>
      '${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecondsSinceEpoch % 9999}';

  Map<String, dynamic> toJson() => {
    'run_id': runId,
    'score': score,
    'accuracy': accuracy.roundToDouble(),
    'max_combo': maxCombo,
    'items_sorted': itemsSorted,
    'game_type': gameType,
    'coin_multiplier': coinMultiplier,
    'selected_power_up_id': selectedPowerUpId,
  };

  /// Reconstruct a GameStats from a stored JSON map (used by offline queue replay).
  factory GameStats.fromJson(Map<String, dynamic> json) => GameStats(
    runId: (json['run_id'] as String?) ?? newRunId(),
    score: (json['score'] as num).toInt(),
    accuracy: (json['accuracy'] as num).toDouble(),
    maxCombo: (json['max_combo'] as num).toInt(),
    itemsSorted: (json['items_sorted'] as num).toInt(),
    gameType: (json['game_type'] as String?) ?? 'recycle_rush',
    coinMultiplier: (json['coin_multiplier'] as num?)?.toDouble() ?? 1.0,
    selectedPowerUpId: json['selected_power_up_id'] as String?,
  );

  /// Calculate coins earned locally (for display; server recalculates).
  int get estimatedCoinsEarned {
    final baseCoins = score ~/ 100;
    final accuracyBonus = (accuracy * 0.5).floor();
    final comboBonus = maxCombo * 2;
    return baseCoins + accuracyBonus + comboBonus;
  }
}
