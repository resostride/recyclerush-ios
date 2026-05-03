class LeaderboardEntry {
  const LeaderboardEntry({
    required this.uid,
    required this.displayName,
    required this.bestScore,
  });

  final String uid;
  final String displayName;
  final int bestScore;

  String get initials {
    if (displayName.isEmpty) return '??';
    final parts = displayName.trim().split(' ');
    if (parts.length > 1) {
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }
    return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }

  static const List<int> _avatarColors = [
    0xFF2E7D32, // Forest
    0xFF43A047, // Leaf
    0xFF1976D2, // Ocean
    0xFF0097A7, // Sky
    0xFFF57C00, // Orange
    0xFFE64A19, // Earth
    0xFF689F38, // Grass
    0xFF00796B, // Teal
  ];

  static int getColor(String uid) {
    return _avatarColors[uid.hashCode.abs() % _avatarColors.length];
  }
}
