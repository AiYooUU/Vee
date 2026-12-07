import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/themes/vee_colors.dart';

/// Frosted glass strip for floating nav / immersive app bars.
class VGlassBar extends StatelessWidget {
  const VGlassBar({
    super.key,
    required this.child,
    this.height,
    this.borderRadius,
    this.blur = AppTokens.blurMd,
    this.padding,
    this.tint,
  });

  final Widget child;
  final double? height;
  final BorderRadius? borderRadius;
  final double blur;
  final EdgeInsetsGeometry? padding;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final vee = VeeColors.of(context);
    final radius = borderRadius ?? AppTokens.borderCapsule;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppTokens.softShadow(
          Theme.of(context).colorScheme,
          alpha: 0.18,
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            height: height,
            padding: padding,
            decoration: BoxDecoration(
              color: tint ?? vee.glassFill,
              borderRadius: radius,
              border: Border.all(color: vee.glassBorder, width: 0.6),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
