/// Represents a purchasable item in the VRcoin shop.
class ShopItem {
  final int id;
  final String name;
  final String description;
  final int price;
  final String effectType;
  final double effectValue;
  final String gameType;
  final String? iconName;
  final bool isActive;

  const ShopItem({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.effectType,
    this.effectValue = 1.0,
    this.gameType = 'recycle_rush',
    this.iconName,
    this.isActive = true,
  });

  factory ShopItem.fromJson(Map<String, dynamic> json) {
    return ShopItem(
      id: json['id'] as int,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      price: json['price'] as int,
      effectType: json['effect_type'] as String,
      effectValue: (json['effect_value'] as num?)?.toDouble() ?? 1.0,
      gameType: json['game_type'] as String? ?? 'recycle_rush',
      iconName: json['icon_name'] as String?,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  /// Get the emoji icon for display based on effect type.
  String get displayIcon {
    switch (effectType) {
      case 'extra_life':
        return '❤️';
      case 'time_freeze':
        return '⏱️';
      case 'magnet':
        return '🧲';
      case 'shield':
        return '🛡️';
      default:
        return '🎁';
    }
  }
}
