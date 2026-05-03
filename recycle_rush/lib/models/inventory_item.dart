import 'shop_item.dart';

/// Represents a player's owned item (from user_inventory table).
class InventoryItem {
  final int id;
  final String userId;
  final int itemId;
  final int quantity;
  final ShopItem? shopItem;

  const InventoryItem({
    required this.id,
    required this.userId,
    required this.itemId,
    required this.quantity,
    this.shopItem,
  });

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    return InventoryItem(
      id: json['id'] as int,
      userId: json['user_id'] as String,
      itemId: json['item_id'] as int,
      quantity: json['quantity'] as int? ?? 0,
      shopItem: json['shop_items'] != null
          ? ShopItem.fromJson(json['shop_items'] as Map<String, dynamic>)
          : null,
    );
  }
}
