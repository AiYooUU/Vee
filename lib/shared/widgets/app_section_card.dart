import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/themes/vee_colors.dart';
import 'package:vee/shared/providers/wallpaper_provider.dart';

/// Grouped surface card for settings / profile / search sections.
///
/// 有全局背景图时用半透明玻璃 tint（背景已在壳层模糊，不再叠 BackdropFilter）。
class AppSectionCard extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final vee = VeeColors.of(context);
    final borderRadius = radius ?? AppTokens.borderCard;
    final wallpaperOn = ref.watch(effectiveWallpaperUrlProvider).isNotEmpty;

    final fill = color ??
        (wallpaperOn
            ? (Theme.of(context).brightness == Brightness.dark
                ? const Color(0x992C2C3A)
                : const Color(0x99FFFFFF))
            : scheme.surfaceContainerLow);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: borderRadius,
        border: wallpaperOn
            ? Border.all(color: vee.glassBorder, width: 0.6)
            : null,
        boxShadow: shadow && !wallpaperOn
            ? AppTokens.softShadowSm(scheme)
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
