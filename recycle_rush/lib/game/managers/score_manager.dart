import 'combo_tracker.dart';

/// Tracks score, accuracy, and total sorts.
class ScoreManager {
  final ComboTracker comboTracker;

  int _totalScore = 0;
  int _correctSorts = 0;
  int _totalSorts = 0;

  static const int _basePoints = 100;

  ScoreManager({required this.comboTracker});

  int get totalScore => _totalScore;
  int get correctSorts => _correctSorts;
  int get totalSorts => _totalSorts;
  int get wrongSorts => _totalSorts - _correctSorts;

  double get accuracy {
    if (_totalSorts == 0) return 100.0;
    return (_correctSorts / _totalSorts) * 100.0;
  }

  /// Called on a correct sort. Returns the points awarded for this sort.
  /// [modeMultiplier] applies a mode-specific bonus (e.g. 1.5x for hardcore).
  int onCorrectSort({double modeMultiplier = 1.0}) {
    _correctSorts++;
    _totalSorts++;
    final points = (_basePoints * comboTracker.currentMultiplier * modeMultiplier).floor();
    _totalScore += points;
    return points;
  }

  void onWrongSort() {
    _totalSorts++;
  }

  void reset() {
    _totalScore = 0;
    _correctSorts = 0;
    _totalSorts = 0;
  }
}
