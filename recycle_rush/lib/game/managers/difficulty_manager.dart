import 'dart:ui';

/// Controls difficulty escalation over time.
/// Spawn interval: 2.0s → 0.5s over 120 seconds
/// Fall speed: 2.0 → 6.0 units/s over 120 seconds
/// Item complexity increases at 30s and 60s thresholds.
class DifficultyManager {
  double _elapsedTime = 0.0;

  // Spawn interval parameters
  static const double _startSpawnInterval = 2.0;
  static const double _minSpawnInterval = 0.5;

  // Fall speed parameters (in logical pixels per second)
  static const double _startFallSpeed = 120.0;
  static const double _maxFallSpeed = 360.0;

  // Time over which difficulty ramps up (seconds)
  static const double _rampDuration = 120.0;

  // Complexity thresholds
  static const double _complexity1Threshold = 30.0;
  static const double _complexity2Threshold = 60.0;

  double get elapsedTime => _elapsedTime;

  /// Current spawn interval in seconds.
  double get spawnInterval {
    final t = (_elapsedTime / _rampDuration).clamp(0.0, 1.0);
    return lerpDouble(_startSpawnInterval, _minSpawnInterval, t)!;
  }

  /// Current fall speed in logical pixels per second.
  double get fallSpeed {
    final t = (_elapsedTime / _rampDuration).clamp(0.0, 1.0);
    return lerpDouble(_startFallSpeed, _maxFallSpeed, t)!;
  }

  /// Item pool complexity level (0, 1, or 2).
  int get itemComplexity {
    if (_elapsedTime >= _complexity2Threshold) return 2;
    if (_elapsedTime >= _complexity1Threshold) return 1;
    return 0;
  }

  void update(double dt) {
    _elapsedTime += dt;
  }

  void reset() {
    _elapsedTime = 0.0;
  }
}
