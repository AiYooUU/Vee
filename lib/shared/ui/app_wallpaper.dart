import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/utils/encrypted_cover.dart';

/// 移动端沉浸底：网络背景图模糊铺满 + 主题色压暗；URL 空则纯主题底色。
class AppWallpaper extends StatelessWidget {
  const AppWallpaper({super.key, this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = scheme.surface;
    final url = (imageUrl ?? '').trim();
    final coverKey = url.isEmpty ? 'empty' : url;

    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: base),
        AnimatedSwitcher(
          duration: AppTokens.durationSlow,
          switchInCurve: AppTokens.curveStandard,
          switchOutCurve: AppTokens.curveStandard,
          layoutBuilder: (current, previous) => Stack(
            fit: StackFit.expand,
            children: [...previous, ?current],
          ),
          child: url.isEmpty
              ? SizedBox.expand(key: ValueKey(coverKey))
              : KeyedSubtree(
                  key: ValueKey(coverKey),
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 36, sigmaY: 36),
                    child: Opacity(
                      opacity: Theme.of(context).brightness == Brightness.dark
                          ? 0.72
                          : 0.58,
                      child: CachedNetworkImage(
                        imageUrl: url,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        alignment: Alignment.center,
                        cacheManager: coverCacheManager(url),
                        fadeInDuration: Duration.zero,
                        errorWidget: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
        ),
        if (url.isNotEmpty)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  base.withValues(alpha: 0.28),
                  base.withValues(alpha: 0.48),
                  base.withValues(alpha: 0.78),
                  base.withValues(alpha: 0.92),
                ],
                stops: const [0, 0.22, 0.68, 1],
              ),
            ),
          ),
      ],
    );
  }
}
