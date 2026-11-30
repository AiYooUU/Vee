import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/utils/custom_menu.dart';
import 'package:vee/core/utils/encrypted_cover.dart';
import 'package:vee/core/utils/play_url_format_cache.dart';
import 'package:vee/features/search/models/result_state.dart';
import 'package:vee/route.dart';
import 'package:vee/shared/widgets/adaptive_aspect_cover.dart';
import 'package:vee/shared/widgets/app_poster_card.dart';
import 'package:vee/shared/widgets/app_section_card.dart';

class ImageUI extends StatelessWidget {
  final SearchItem item;
  const ImageUI({super.key, required this.item});

  void _openPlay(BuildContext context) {
    PlayUrlFormatCache.instance.prefetch(item.site, item.video);
    Navigator.pushNamed(
      context,
      AppRoute.play,
      arguments: {'site': item.site, 'video': item.video},
    );
  }

  String _meta(String? value) =>
      (value == null || value.isEmpty) ? '未知' : value;

  Widget _wideLayout(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final year = item.video.vodYear ?? '';

    final canMenu = item.site.key != 'douban';
    return AppPosterCard(
      onTap: () => _openPlay(context),
      onLongPress: canMenu
          ? () => showCustomMenu(context, item.site, item.video)
          : null,
      child: AdaptiveAspectCover(
        cachePath: item.video.vodPicCache,
        imageUrl: item.video.vodPic,
        overlay: Stack(
          fit: StackFit.expand,
          children: [
            if (year.isNotEmpty)
              Positioned(
                top: AppTokens.spaceXs,
                left: AppTokens.spaceXs,
                child: _badge(
                  context,
                  year,
                  scheme.primaryContainer.withValues(alpha: 0.78),
                  scheme.onPrimaryContainer,
                ),
              ),
            Positioned(
              top: AppTokens.spaceXs,
              right: AppTokens.spaceXs,
              child: _badge(
                context,
                item.site.displayName,
                scheme.primaryContainer.withValues(alpha: 0.78),
                scheme.onPrimaryContainer,
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.spaceSm,
                  AppTokens.spaceXl,
                  AppTokens.spaceXs,
                  AppTokens.spaceXs,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.72),
                    ],
                  ),
                ),
                child: _nameRow(
                  context,
                  item.video.vodName ?? '',
                  showMore: canMenu,
                  onMore: () => showCustomMenu(context, item.site, item.video),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _standardLayout(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final posterHeight = 112 * AppTokens.uiScale(context);
    return AppSectionCard(
      padding: const EdgeInsets.all(AppTokens.spaceSm),
      child: InkWell(
        borderRadius: AppTokens.borderPanel,
        onTap: () => _openPlay(context),
        onLongPress: item.site.key == 'douban'
            ? null
            : () => showCustomMenu(context, item.site, item.video),
        child: SizedBox(
          height: posterHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: AppTokens.borderCard,
                child: SizedBox(
                  width: posterHeight * 3 / 4,
                  child: ColoredBox(
                    color: scheme.surfaceContainerHighest,
                    child: _standardCover(),
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.spaceXl),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _nameRow(
                      context,
                      item.video.vodName ?? '',
                      showMore: item.site.key != 'douban',
                      onMore: () =>
                          showCustomMenu(context, item.site, item.video),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                      iconColor: scheme.onSurfaceVariant,
                      align: TextAlign.start,
                    ),
                    const SizedBox(height: AppTokens.spaceXs),
                    Text(
                      item.site.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    Text(
                      '年份：${_meta(item.video.vodYear)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '语言：${_meta(item.video.vodLang)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '演员：${_meta(item.video.vodActor)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _standardCover() {
    final cache = item.video.vodPicCache ?? '';
    if (cache.isNotEmpty) {
      return Image.file(
        File(cache),
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        alignment: Alignment.center,
        errorBuilder: (_, _, _) => _coverFallback(),
      );
    }
    final url = item.video.vodPic ?? '';
    if (url.isEmpty) return _coverFallback();
    return CachedNetworkImage(
      imageUrl: url,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      alignment: Alignment.center,
      cacheManager: coverCacheManager(url),
      errorWidget: (_, _, _) => _coverFallback(),
    );
  }

  Widget _coverFallback() {
    return Image.asset(
      'assets/images/404.png',
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
    );
  }

  Widget _nameRow(
    BuildContext context,
    String name, {
    required bool showMore,
    required VoidCallback onMore,
    required TextStyle? style,
    Color iconColor = Colors.white,
    int maxLines = 1,
    TextAlign align = TextAlign.center,
  }) {
    final title = Text(
      name,
      textAlign: align,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
    if (!showMore) return title;
    return Row(
      children: [
        Expanded(child: title),
        IconButton(
          tooltip: '更多',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 28, height: 28),
          style: IconButton.styleFrom(
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            foregroundColor: iconColor,
          ),
          onPressed: onMore,
          icon: const Icon(Icons.more_horiz_rounded, size: 20),
        ),
        const SizedBox(width: AppTokens.spaceMd,)
      ],
    );
  }

  Widget _badge(
    BuildContext context,
    String text,
    Color background,
    Color foreground,
  ) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 140),
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceXs + 2,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (item.site.wideCover) {
      return _wideLayout(context);
    }
    return _standardLayout(context);
  }
}
