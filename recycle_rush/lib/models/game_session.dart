/// Tracks a player's 3-play session and 8-hour cooldown state.
class GameSession {
  final String userId;
  final DateTime sessionStartedAt;
  final DateTime? sessionEndedAt;
  final int playsUsed;
  final List<String> gameResultIds;
  final int totalCoinsEarned;

  static const int maxPlaysPerSession = 3;
  static const int cooldownHours = 8;

  const GameSession({
    required this.userId,
    required this.sessionStartedAt,
    this.sessionEndedAt,
    required this.playsUsed,
    required this.gameResultIds,
    required this.totalCoinsEarned,
  });

  int get playsRemaining => (maxPlaysPerSession - playsUsed).clamp(0, maxPlaysPerSession);
  bool get isActive => playsUsed < maxPlaysPerSession;

  bool get isOnCooldown {
    if (playsUsed < maxPlaysPerSession || sessionEndedAt == null) return false;
    return cooldownRemaining > Duration.zero;
  }

  Duration get cooldownRemaining {
    if (sessionEndedAt == null) return Duration.zero;
    final unlockAt = sessionEndedAt!.add(const Duration(hours: cooldownHours));
    final remaining = unlockAt.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'sessionStartedAt': sessionStartedAt.toUtc().toIso8601String(),
    'sessionEndedAt': sessionEndedAt?.toUtc().toIso8601String(),
    'playsUsed': playsUsed,
    'gameResultIds': gameResultIds,
    'totalCoinsEarned': totalCoinsEarned,
  };

  factory GameSession.fromJson(Map<String, dynamic> json, String userId) {
    return GameSession(
      userId: userId,
      sessionStartedAt: DateTime.parse(json['sessionStartedAt'] as String).toLocal(),
      sessionEndedAt: json['sessionEndedAt'] != null
          ? DateTime.parse(json['sessionEndedAt'] as String).toLocal()
          : null,
      playsUsed: (json['playsUsed'] as num?)?.toInt() ?? 0,
      gameResultIds: List<String>.from(json['gameResultIds'] as List? ?? []),
      totalCoinsEarned: (json['totalCoinsEarned'] as num?)?.toInt() ?? 0,
    );
  }

  GameSession copyWith({
    int? playsUsed,
    DateTime? sessionEndedAt,
    List<String>? gameResultIds,
    int? totalCoinsEarned,
  }) {
    return GameSession(
      userId: userId,
      sessionStartedAt: sessionStartedAt,
      sessionEndedAt: sessionEndedAt ?? this.sessionEndedAt,
      playsUsed: playsUsed ?? this.playsUsed,
      gameResultIds: gameResultIds ?? this.gameResultIds,
      totalCoinsEarned: totalCoinsEarned ?? this.totalCoinsEarned,
    );
  }
}
