/// Represents a user profile from the profiles table.
class Profile {
  final String id;
  final String? displayName;
  final int vrcoinBalance;
  final DateTime createdAt;

  const Profile({
    required this.id,
    this.displayName,
    this.vrcoinBalance = 0,
    required this.createdAt,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String,
      displayName: json['display_name'] as String?,
      vrcoinBalance: json['vrcoin_balance'] as int? ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
