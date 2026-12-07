import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/features/tv/tv_tokens.dart';

/// 毛玻璃底。设置里关掉后退回不透明的深色底，弱盒子上不跑 BackdropFilter。
class TvGlass extends ConsumerWidget {
  const TvGlass({
    super.key,
    required this.child,
    this.borderRadius,
    this.padding,
    this.tint,
    this.border = true,
  });

  final Widget child;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final Color? tint;
  final bool border;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glass = ref.watch(tvGlassEnabledProvider);
    final radius =
        borderRadius ?? BorderRadius.circular(context.tvs(TvTokens.radiusPanel));
    final box = DecoratedBox(
      decoration: BoxDecoration(
        color: tint ?? (glass ? TvTokens.glassTint : TvTokens.glassTintSolid),
        borderRadius: radius,
        border: border ? Border.all(color: TvTokens.glassBorder) : null,
      ),
      child: padding == null ? child : Padding(padding: padding!, child: child),
    );
    if (!glass) return box;
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: TvTokens.glassSigma,
          sigmaY: TvTokens.glassSigma,
        ),
        child: box,
      ),
    );
  }
}
