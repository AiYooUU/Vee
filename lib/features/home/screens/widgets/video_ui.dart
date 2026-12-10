import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:vee/core/constants/const.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/utils/encrypted_cover.dart';
import 'package:vee/core/utils/play_url_format_cache.dart';
import 'package:vee/route.dart';
import 'package:vee/shared/widgets/adaptive_aspect_cover.dart';
import 'package:vee/shared/widgets/app_poster_card.dart';
import 'dart:io';

class VideoUI extends StatelessWidget {
  final Video video;
  final Site site;
  final List<Site> sites;
  final void Function(Site site, Video video)? onLongPress;

  /// 瀑布流：按真实封面比例显示；固定网格仍填满单元格。
  final bool waterfall;
  const VideoUI({
    super.key,
    required this.video,
    required this.site,
    required this.sites,
    this.onLongPress,
    this.waterfall = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDouban = site.key == 'douban';
    final bool wideCover = site.wideCover;
    final scheme = Theme.of(context).colorScheme;

    void onTap() {
      if (isDouban) {
        Navigator.pushNamed(
          context,
          AppRoute.result,
          arguments: {'sites': sites, 'content': video.vodName},
        );
        return;
      }
      PlayUrlFormatCache.instance.prefetch(site, video);
      Navigator.pushNamed(
        context,
        AppRoute.play,
        arguments: {'site': site, 'video': video},
      );
    }

    void onLongPressCb() {
      onLongPress?.call(site, video);
    }

    if (wideCover || waterfall) {
      final year = video.vodYear ?? '';
      final topRight = video.displayScore ??
          (wideCover ? site.displayName : null);
      final fadeAlpha = wideCover ? 0.72 : 0.82;

      return AppPosterCard(
        onTap: onTap,
        onLongPress: onLongPress != null && !isDouban ? onLongPressCb : null,
        child: AdaptiveAspectCover(
          cachePath: video.vodPicCache,
          imageUrl: video.vodPic,
          httpHeaders: isDouban ? Const.doubanHeader : null,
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
                    scheme.primaryContainer.withValues(alpha: 0.82),
                    scheme.onPrimaryContainer,
                  ),
                ),
              if (topRight != null && topRight.isNotEmpty)
                Positioned(
                  top: AppTokens.spaceXs,
                  right: AppTokens.spaceXs,
                  child: _badge(
                    context,
                    topRight,
                    scheme.primaryContainer.withValues(alpha: 0.82),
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
                        Colors.black.withValues(alpha: fadeAlpha),
                      ],
                    ),
                  ),
                  child: _nameRow(context, onLongPressCb),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return AppPosterCard(
      onTap: onTap,
      onLongPress: onLongPress != null && !isDouban ? onLongPressCb : null,
      child: Stack(
        alignment: Alignment.center,
        fit: StackFit.expand,
        children: [
          video.vodPicCache != null && video.vodPicCache!.isNotEmpty
              ? Image.file(
                  File(video.vodPicCache!),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      Image.asset('assets/images/404.png'),
                )
              : CachedNetworkImage(
                  imageUrl: video.vodPic ?? '',
                  fit: BoxFit.cover,
                  httpHeaders: isDouban ? Const.doubanHeader : null,
                  cacheManager: coverCacheManager(video.vodPic),
                  errorWidget: (context, url, error) =>
                      Image.asset('assets/images/404.png'),
                ),
          if ((video.vodYear ?? '').isNotEmpty)
            Positioned(
              top: AppTokens.spaceXs,
              left: AppTokens.spaceXs,
              child: _badge(
                context,
                video.vodYear!,
                scheme.primaryContainer.withValues(alpha: 0.82),
                scheme.onPrimaryContainer,
              ),
            ),
          if (video.displayScore != null)
            Positioned(
              top: AppTokens.spaceXs,
              right: AppTokens.spaceXs,
              child: _badge(
                context,
                video.displayScore!,
                scheme.primaryContainer.withValues(alpha: 0.82),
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
                    Colors.black.withValues(alpha: 0.82),
                  ],
                ),
              ),
              child: _nameRow(context, onLongPressCb),
            ),
          ),
        ],
      ),
    );
  }

  Widget _nameRow(BuildContext context, VoidCallback onMore) {
    final showMore = site.key != 'douban' && onLongPress != null;
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(
      color: Colors.white,
      fontWeight: FontWeight.w600,
    );
    final title = Text(
      video.vodName ?? '',
      textAlign: TextAlign.center,
      maxLines: 1,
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
            foregroundColor: Colors.white,
          ),
          onPressed: onMore,
          icon: const Icon(Icons.more_horiz_rounded, size: 20),
        ),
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
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
