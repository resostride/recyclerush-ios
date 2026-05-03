import 'package:flutter/material.dart';

/// Eco-awareness design tokens — Recycle Rush theme.
/// Palette: forest greens, sky blues, earthy browns, warm gold.
class EC {
  EC._();

  // ── Backgrounds ─────────────────────────────────────────────────────────────
  static const splashTop      = Color(0xFF1A3C2A); // deep forest night
  static const splashMid      = Color(0xFF2E7D32); // forest green
  static const splashBottom   = Color(0xFF4FC3F7); // morning sky
  static const menuBg         = Color(0xFFF1F8E9); // soft mint
  static const gameSky        = Color(0xFFB3E5FC); // sky blue
  static const gameGrass      = Color(0xFF66BB6A); // grass green
  static const gameGrassDark  = Color(0xFF2E7D32); // deep grass
  static const overlayGreen   = Color(0xDD1B5E20); // forest overlay (87% opaque)
  static const cardBg         = Color(0xFFFAFDF7); // warm paper white
  static const resultsBg      = Color(0xFFF1F8E9); // same as menu
  static const scaffoldBg     = Color(0xFFF1F8E9); // eco scaffold base

  // ── Recyclable bin (Blue / Teal) ─────────────────────────────────────────────
  static const recyclableLight  = Color(0xFF42A5F5);
  static const recyclableDark   = Color(0xFF1565C0);
  static const recyclableLid    = Color(0xFF00ACC1); // teal/cyan

  // ── Organic bin (Forest Green / Lime) ────────────────────────────────────────
  static const organicLight     = Color(0xFF66BB6A);
  static const organicDark      = Color(0xFF2E7D32);
  static const organicLid       = Color(0xFF7CB342); // lime green

  // ── Hazardous bin (Deep Orange) ──────────────────────────────────────────────
  static const hazardousLight   = Color(0xFFFF7043);
  static const hazardousDark    = Color(0xFFBF360C);
  static const hazardousLid     = Color(0xFFE64A19);

  // ── Landfill bin (Blue-Grey / Earthy) ────────────────────────────────────────
  static const landfillLight    = Color(0xFF90A4AE);
  static const landfillDark     = Color(0xFF455A64);
  static const landfillLid      = Color(0xFF607D8B);

  // ── UI Accents ───────────────────────────────────────────────────────────────
  static const forestGreen  = Color(0xFF2E7D32);
  static const leafGreen    = Color(0xFF43A047);
  static const limeGreen    = Color(0xFF8BC34A);
  static const grassLight   = Color(0xFF81C784);
  static const sunYellow    = Color(0xFFFFD54F);
  static const sunGlow      = Color(0xFFFF8F00);
  static const skyBlue      = Color(0xFF29B6F6);
  static const oceanBlue    = Color(0xFF1565C0);
  static const earthBrown   = Color(0xFF795548);
  static const sandBeige    = Color(0xFFD7CCC8);
  static const coinGold     = Color(0xFFFFB300);
  static const heartRed     = Color(0xFFE53935);
  static const comboOrange  = Color(0xFFFF7043);
  static const textDark     = Color(0xFF1A2E1A);
  static const textMed      = Color(0xFF4A6741);
  static const textLight    = Color(0xFF78909C);

  /// Returns the bin light/dark/lid colors for a given category name.
  static (Color light, Color dark, Color lid) binColorsFor(String category) {
    switch (category) {
      case 'recyclable':
        return (recyclableLight, recyclableDark, recyclableLid);
      case 'organic':
        return (organicLight, organicDark, organicLid);
      case 'hazardous':
        return (hazardousLight, hazardousDark, hazardousLid);
      case 'landfill':
        return (landfillLight, landfillDark, landfillLid);
      default:
        return (landfillLight, landfillDark, landfillLid);
    }
  }
}
