import 'package:flutter/material.dart';
import '../widgets/neon_button.dart';

/// Static design showcase screen showing all updated UI components.
class DesignShowcaseScreen extends StatelessWidget {
  const DesignShowcaseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Design Showcase'),
        backgroundColor: const Color(0xFF42A5F5),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── BUTTONS ──────────────────────────────────────────────
            _SectionHeader(title: '🔘 UI Buttons'),
            const SizedBox(height: 16),
            Center(
              child: Column(
                children: [
                  NeonButton(
                    text: 'PLAY',
                    icon: Icons.play_arrow_rounded,
                    color: const Color(0xFFA8E6A3),
                    width: 200,
                    height: 56,
                    onPressed: () {},
                  ),
                  const SizedBox(height: 12),
                  NeonButton(
                    text: 'SHOP',
                    icon: Icons.storefront_rounded,
                    color: const Color(0xFFFFD89A),
                    width: 180,
                    height: 48,
                    fontSize: 16,
                    onPressed: () {},
                  ),
                  const SizedBox(height: 12),
                  NeonButton(
                    text: 'SETTINGS',
                    icon: Icons.settings_rounded,
                    color: const Color(0xFF8FD3FF),
                    width: 160,
                    height: 44,
                    fontSize: 14,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),

            // ── COLOR PALETTE ────────────────────────────────────────
            _SectionHeader(title: '🎨 Color Palette'),
            const SizedBox(height: 16),
            _ColorRow('Recyclable Blue', 0xFF42A5F5),
            const SizedBox(height: 8),
            _ColorRow('Organic Green', 0xFF66BB6A),
            const SizedBox(height: 8),
            _ColorRow('Hazardous Red', 0xFFFF7043),
            const SizedBox(height: 8),
            _ColorRow('Landfill Grey', 0xFF78909C),
            const SizedBox(height: 8),
            _ColorRow('Background Game', 0xFFE1F5FE),
            const SizedBox(height: 8),
            _ColorRow('Background Menu', 0xFFE8F5E9),
            const SizedBox(height: 8),
            _ColorRow('Score Display', 0xFF42A5F5),
            const SizedBox(height: 8),
            _ColorRow('Timer Badge', 0xFFFFD54F),
            const SizedBox(height: 40),

            // ── HUD ELEMENTS ─────────────────────────────────────────
            _SectionHeader(title: '📊 HUD Elements'),
            const SizedBox(height: 16),
            _HudPreview(),
            const SizedBox(height: 40),

            // ── DESIGN NOTES ─────────────────────────────────────────
            _SectionHeader(title: '📝 Design Notes'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '✅ Cartoony aesthetic',
                    style: TextStyle(fontSize: 13, height: 1.6),
                  ),
                  Text(
                    '✅ Rounded shapes (bins, items, buttons)',
                    style: TextStyle(fontSize: 13, height: 1.6),
                  ),
                  Text(
                    '✅ Bright, vibrant colors (kid-friendly)',
                    style: TextStyle(fontSize: 13, height: 1.6),
                  ),
                  Text(
                    '✅ 3D shading with gradients',
                    style: TextStyle(fontSize: 13, height: 1.6),
                  ),
                  Text(
                    '✅ Solid, chunky buttons with press feedback',
                    style: TextStyle(fontSize: 13, height: 1.6),
                  ),
                  Text(
                    '✅ Idle animations (breathing, pulsing)',
                    style: TextStyle(fontSize: 13, height: 1.6),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Color(0xFF2E7D32),
      ),
    );
  }
}

class _ColorRow extends StatelessWidget {
  final String label;
  final int colorValue;

  const _ColorRow(this.label, this.colorValue);

  @override
  Widget build(BuildContext context) {
    final color = Color(colorValue);
    return Row(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.grey[300]!),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              Text(
                '#${colorValue.toRadixString(16).toUpperCase().padLeft(8, '0')}',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HudPreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE1F5FE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        children: [
          // Score display
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFF42A5F5),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1565C0).withValues(alpha: 0.3),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text('⭐', style: TextStyle(fontSize: 14)),
                SizedBox(width: 4),
                Text(
                  '2450',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Timer display
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFFFD54F),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFFD54F).withValues(alpha: 0.5),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text('⏱️', style: TextStyle(fontSize: 16)),
                SizedBox(width: 6),
                Text(
                  '45s',
                  style: TextStyle(
                    color: Color(0xFF5D4037),
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Lives display
          Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.favorite, color: Color(0xFFFF8FB0), size: 22),
              SizedBox(width: 2),
              Icon(Icons.favorite, color: Color(0xFFFF8FB0), size: 22),
              SizedBox(width: 2),
              Icon(Icons.favorite, color: Color(0xFFFF8FB0), size: 22),
              SizedBox(width: 2),
              Icon(Icons.favorite_border, color: Color(0xFFFF8FB0), size: 22),
              SizedBox(width: 2),
              Icon(Icons.favorite_border, color: Color(0xFFFF8FB0), size: 22),
            ],
          ),
        ],
      ),
    );
  }
}
