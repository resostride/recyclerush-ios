/// Tracks the combo streak and calculates score multipliers.
class ComboTracker {
  int _currentStreak = 0;
  int _maxCombo = 0;

  int get currentStreak => _currentStreak;
  int get maxCombo => _maxCombo;

  double get currentMultiplier {
    if (_currentStreak >= 15) return 3.0;
    if (_currentStreak >= 10) return 2.0;
    if (_currentStreak >= 5) return 1.5;
    return 1.0;
  }

  /// Returns true if a milestone was just hit (5, 10, 15).
  bool onCorrectSort() {
    _currentStreak++;
    if (_currentStreak > _maxCombo) {
      _maxCombo = _currentStreak;
    }
    return _currentStreak == 5 || _currentStreak == 10 || _currentStreak == 15;
  }

  void onWrongSort() {
    _currentStreak = 0;
  }

  void reset() {
    _currentStreak = 0;
    _maxCombo = 0;
  }
}
