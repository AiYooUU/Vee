import 'package:flutter/material.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/themes/vee_colors.dart';

/// Capsule chip / tab shell. Selected state uses [VeeColors.capsuleSelected].
class VCapsule extends StatelessWidget {
  const VCapsule({
    super.key,
    required this.child,
    this.selected = false,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppTokens.spaceLg,
      vertical: AppTokens.spaceSm,
    ),
    this.color,
    this.selectedColor,
  });

  final Widget child;
  final bool selected;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? selectedColor;

  @override
  Widget build(BuildContext context) {
    final vee = VeeColors.of(context);
    final bg = selected
        ? (selectedColor ?? vee.capsuleSelected)
        : (color ?? vee.capsuleIdle);

    return Material(
      color: bg,
      borderRadius: AppTokens.borderCapsule,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppTokens.borderCapsule,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
