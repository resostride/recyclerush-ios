/// Manages the 5-life system.
class LivesManager {
  int _currentLives = 5;
  static const int maxLives = 5;

  int get currentLives => _currentLives;
  bool get isGameOver => _currentLives <= 0;

  /// Lose a life. Returns true if game over.
  bool loseLife() {
    _currentLives--;
    if (_currentLives < 0) _currentLives = 0;
    return isGameOver;
  }

  /// Add extra life (from shop power-up).
  void addLife([int count = 1]) {
    _currentLives += count;
  }

  void reset() {
    _currentLives = maxLives;
  }

  /// Override lives to a specific value (e.g., hardcore mode = 1 life).
  void setLives(int lives) {
    _currentLives = lives;
  }

  /// Start with extra lives (from shop item).
  void resetWithBonus(int bonusLives) {
    _currentLives = maxLives + bonusLives;
  }
}
