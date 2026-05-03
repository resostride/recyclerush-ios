import 'waste_category.dart';

/// Data definition for a waste item type.
class ItemData {
  final String name;
  final WasteCategory category;
  final String spritePath;

  const ItemData({
    required this.name,
    required this.category,
    required this.spritePath,
  });
}

/// Master list of all waste items in the game.
/// Grouped by category, 5 items each (20 total).
class ItemDatabase {
  static const List<ItemData> allItems = [
    // Recyclable items
    ItemData(name: 'Plastic Bottle', category: WasteCategory.recyclable, spritePath: 'items/plastic_bottle.png'),
    ItemData(name: 'Aluminum Can', category: WasteCategory.recyclable, spritePath: 'items/aluminum_can.png'),
    ItemData(name: 'Newspaper', category: WasteCategory.recyclable, spritePath: 'items/newspaper.png'),
    ItemData(name: 'Cardboard Box', category: WasteCategory.recyclable, spritePath: 'items/cardboard_box.png'),
    ItemData(name: 'Glass Jar', category: WasteCategory.recyclable, spritePath: 'items/glass_jar.png'),

    // Organic items
    ItemData(name: 'Banana Peel', category: WasteCategory.organic, spritePath: 'items/banana_peel.png'),
    ItemData(name: 'Apple Core', category: WasteCategory.organic, spritePath: 'items/apple_core.png'),
    ItemData(name: 'Eggshell', category: WasteCategory.organic, spritePath: 'items/eggshell.png'),
    ItemData(name: 'Coffee Grounds', category: WasteCategory.organic, spritePath: 'items/coffee_grounds.png'),
    ItemData(name: 'Leaf', category: WasteCategory.organic, spritePath: 'items/leaf.png'),

    // Hazardous items
    ItemData(name: 'Battery', category: WasteCategory.hazardous, spritePath: 'items/battery.png'),
    ItemData(name: 'Paint Can', category: WasteCategory.hazardous, spritePath: 'items/paint_can.png'),
    ItemData(name: 'Light Bulb', category: WasteCategory.hazardous, spritePath: 'items/light_bulb.png'),
    ItemData(name: 'Spray Can', category: WasteCategory.hazardous, spritePath: 'items/spray_can.png'),
    ItemData(name: 'Motor Oil', category: WasteCategory.hazardous, spritePath: 'items/motor_oil.png'),

    // Landfill items
    ItemData(name: 'Styrofoam', category: WasteCategory.landfill, spritePath: 'items/styrofoam.png'),
    ItemData(name: 'Chip Bag', category: WasteCategory.landfill, spritePath: 'items/chip_bag.png'),
    ItemData(name: 'Diaper', category: WasteCategory.landfill, spritePath: 'items/diaper.png'),
    ItemData(name: 'Broken Ceramic', category: WasteCategory.landfill, spritePath: 'items/broken_ceramic.png'),
    ItemData(name: 'Rubber Band', category: WasteCategory.landfill, spritePath: 'items/rubber_band.png'),
  ];

  /// Get items filtered by complexity level for difficulty scaling.
  /// Level 0: first 3 items per category (12 items - easy to distinguish)
  /// Level 1: all 5 items per category (20 items)
  /// Level 2: all items + trick items can appear (future expansion)
  static List<ItemData> getItemsForDifficulty(int level) {
    if (level <= 0) {
      return allItems.where((item) {
        final categoryItems = allItems.where((i) => i.category == item.category).toList();
        return categoryItems.indexOf(item) < 3;
      }).toList();
    }
    return allItems;
  }
}
