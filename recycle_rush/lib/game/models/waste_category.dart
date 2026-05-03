/// Categories for waste items in Recycle Rush.
enum WasteCategory {
  recyclable,
  organic,
  hazardous,
  landfill,
}

/// Extension to get display properties for each category.
extension WasteCategoryExtension on WasteCategory {
  String get displayName {
    switch (this) {
      case WasteCategory.recyclable:
        return 'Recyclable';
      case WasteCategory.organic:
        return 'Organic';
      case WasteCategory.hazardous:
        return 'Hazardous';
      case WasteCategory.landfill:
        return 'Landfill';
    }
  }

  /// Neon color hex values for each bin category.
  int get colorValue {
    switch (this) {
      case WasteCategory.recyclable:
        return 0xFF2196F3; // Blue - Dry/Recyclable
      case WasteCategory.organic:
        return 0xFF2E7D32; // Green - Wet/Organic
      case WasteCategory.hazardous:
        return 0xFFC62828; // Red - Domestic hazardous
      case WasteCategory.landfill:
        return 0xFF424242; // Dark grey - Reject/Landfill
    }
  }
}
