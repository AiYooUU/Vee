import 'package:flutter/material.dart';
import 'package:vee/core/themes/app_tokens.dart';

/// Rounded poster shell with soft elevation and press scale feedback.
class AppPosterCard extends StatefulWidget {
  const AppPosterCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.radius,
    this.elevation = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius? radius;
  final bool elevation;

  @override
  State<AppPosterCard> createState() => _AppPosterCardState();
}

class _AppPosterCardState extends State<AppPosterCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final borderRadius = widget.radius ?? AppTokens.borderCard;
    final interactive = widget.onTap != null || widget.onLongPress != null;

    return AnimatedScale(
      scale: _pressed ? 0.97 : 1,
      duration: AppTokens.durationFast,
      curve: AppTokens.curveStandard,
      child: AnimatedContainer(
        duration: AppTokens.durationFast,
        curve: AppTokens.curveStandard,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: widget.elevation
              ? AppTokens.softShadow(scheme, alpha: _pressed ? 0.05 : 0.12)
              : null,
        ),
        child: Material(
          color: scheme.surfaceContainerLow,
          borderRadius: borderRadius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            onLongPress: widget.onLongPress,
            onTapDown: interactive ? (_) => _setPressed(true) : null,
            onTapUp: interactive ? (_) => _setPressed(false) : null,
            onTapCancel: interactive ? () => _setPressed(false) : null,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
