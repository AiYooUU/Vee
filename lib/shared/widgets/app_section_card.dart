import 'package:flutter/material.dart';
import 'package:vee/core/themes/app_tokens.dart';

/// Grouped surface card for settings / profile / search sections.
class AppSectionCard extends StatelessWidget {
  const AppSectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(vertical: AppTokens.spaceXs),
    this.margin = EdgeInsets.zero,
    this.color,
    this.radius,
    this.shadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? color;
  final BorderRadius? radius;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final borderRadius = radius ?? AppTokens.borderCard;

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? scheme.surfaceContainerLow,
        borderRadius: borderRadius,
        boxShadow: shadow ? AppTokens.softShadowSm(scheme) : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
