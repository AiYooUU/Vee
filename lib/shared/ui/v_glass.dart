import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/themes/vee_colors.dart';

/// Theme-aware frosted glass panel (play meta, actions, episode strip).
class VGlass extends StatelessWidget {
  const VGlass({
    super.key,
    required this.child,
    this.borderRadius,
    this.padding,
    this.blur = AppTokens.blurMd,
    this.tint,
    this.border = true,
  });

  final Widget child;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final double blur;
  final Color? tint;
  final bool border;

  @override
  Widget build(BuildContext context) {
    final vee = VeeColors.of(context);
    final radius = borderRadius ?? AppTokens.borderPanel;
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tint ?? vee.glassFill,
            borderRadius: radius,
            border: border
                ? Border.all(color: vee.glassBorder, width: 0.6)
                : null,
          ),
          child: padding == null
              ? child
              : Padding(padding: padding!, child: child),
        ),
      ),
    );
  }
}
