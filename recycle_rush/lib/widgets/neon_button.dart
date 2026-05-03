import 'package:flutter/material.dart';

/// A chunky, cartoony button with a raised 3D shadow and bounce-on-press.
class NeonButton extends StatefulWidget {
  final String text;
  final VoidCallback onPressed;
  final Color color;
  final double width;
  final double height;
  final double fontSize;
  final IconData? icon;

  const NeonButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.color = const Color(0xFF64B5F6),
    this.width = 220,
    this.height = 56,
    this.fontSize = 18,
    this.icon,
  });

  @override
  State<NeonButton> createState() => _NeonButtonState();
}

class _NeonButtonState extends State<NeonButton>
    with SingleTickerProviderStateMixin {
  bool _isPressed = false;

  // Darken a color for the raised bottom edge
  Color get _shadowColor {
    final hsl = HSLColor.fromColor(widget.color);
    return hsl.withLightness((hsl.lightness - 0.20).clamp(0.0, 1.0)).toColor();
  }

  Color get _textColor {
    final hsl = HSLColor.fromColor(widget.color);
    return hsl.lightness > 0.6 ? const Color(0xFF2D2D2D) : Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    const raisedHeight = 5.0;

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        width: widget.width,
        height: widget.height + (_isPressed ? 0 : raisedHeight),
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            // Bottom shadow layer (creates 3D raised effect)
            if (!_isPressed)
              Positioned(
                bottom: 0,
                child: Container(
                  width: widget.width,
                  height: widget.height,
                  decoration: BoxDecoration(
                    color: _shadowColor,
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),

            // Top button face
            Positioned(
              top: 0,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 80),
                width: widget.width,
                height: widget.height,
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _shadowColor.withValues(alpha: 0.6),
                    width: 2,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (widget.icon != null) ...[
                          Icon(widget.icon, color: _textColor, size: 22),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                            widget.text,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _textColor,
                              fontSize: widget.fontSize,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
