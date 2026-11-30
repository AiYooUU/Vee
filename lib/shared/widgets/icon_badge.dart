import 'package:flutter/material.dart';

/// Rounded color plate with a white glyph, used by settings-style rows.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.color,
    this.icon,
    this.child,
    this.size = 30,
  }) : assert(icon != null || child != null);

  final Color color;
  final IconData? icon;
  final Widget? child;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: child ?? Icon(icon, size: size * 0.58, color: Colors.white),
    );
  }
}
