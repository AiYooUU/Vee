import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:vee/core/constants/const.dart';
import 'package:vee/core/utils/encrypted_cover.dart';
import 'package:vee/features/tv/tv_tokens.dart';
import 'package:vee/features/tv/widgets/tv_focus.dart';
import 'package:vee_core/vee_core.dart';

/// CatTV 海报卡：2:3 封面，聚焦放大加红框；标题在封面下方。
class TvPoster extends StatelessWidget {
  const TvPoster({
    super.key,
    required this.title,
    required this.onPressed,
    this.onLongPress,
    this.onFocusChange,
    this.imageUrl,
    this.cachePath,
    this.score,
    this.subtitle,
    this.badge,
    this.progress,
    this.autofocus = false,
    this.focusNode,
  });

  final String title;
  final VoidCallback onPressed;
  final VoidCallback? onLongPress;
  final ValueChanged<bool>? onFocusChange;
  final String? imageUrl;
  final String? cachePath;
  final String? score;
  final String? subtitle;

  /// 左上角小标，搜索结果用来标站源。
  final String? badge;

  /// 0..1 的观看进度，历史卡片底部画一条进度。
  final double? progress;
  final bool autofocus;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return _PosterFocusTitle(
      title: title,
      subtitle: subtitle,
      builder: (onFocus) => TvFocusable(
        autofocus: autofocus,
        focusNode: focusNode,
        onPressed: onPressed,
        onLongPress: onLongPress,
        scale: TvTokens.focusScale,
        onFocusChange: (focused) {
          onFocus(focused);
          onFocusChange?.call(focused);
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            TvCover(imageUrl: imageUrl, cachePath: cachePath, decodeWidth: 320),
            if (score != null && score!.isNotEmpty)
              Positioned(
                top: context.tvs(6),
                right: context.tvs(6),
                child: _Tag(text: score!, color: const Color(0xFFFFD54F)),
              ),
            if (badge != null && badge!.isNotEmpty)
              Positioned(
                top: context.tvs(6),
                left: context.tvs(6),
                right: context.tvs(40),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _Tag(text: badge!, color: Colors.white),
                ),
              ),
            if (progress != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: LinearProgressIndicator(
                  value: progress!.clamp(0.0, 1.0),
                  minHeight: context.tvs(3),
                  color: TvTokens.accent,
                  backgroundColor: Colors.black54,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 标题跟着聚焦状态变亮变粗。
class _PosterFocusTitle extends StatefulWidget {
  const _PosterFocusTitle({
    required this.title,
    required this.builder,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget Function(ValueChanged<bool> onFocus) builder;

  @override
  State<_PosterFocusTitle> createState() => _PosterFocusTitleState();
}

class _PosterFocusTitleState extends State<_PosterFocusTitle> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: widget.builder((focused) {
            if (focused != _focused) setState(() => _focused = focused);
          }),
        ),
        SizedBox(height: context.tvs(8)),
        Text(
          widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: _focused ? FontWeight.w800 : FontWeight.w500,
            color: _focused ? TvTokens.textPrimary : TvTokens.textSecondary,
          ),
        ),
        if (widget.subtitle != null && widget.subtitle!.isNotEmpty)
          Text(
            widget.subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: TvTokens.textTertiary),
          ),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(context.tvs(6)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: context.tvs(6),
          vertical: context.tvs(2),
        ),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _PosterFallback extends StatelessWidget {
  const _PosterFallback();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: TvTokens.surfaceHigh,
      child: Center(
        child: Icon(
          Icons.movie_outlined,
          color: Colors.white24,
          size: context.tvs(32),
        ),
      ),
    );
  }
}

/// 铺满的封面。[decodeWidth] 按设计稿宽度限制解码尺寸，避免大图反复解码。
class TvCover extends StatelessWidget {
  const TvCover({
    super.key,
    this.imageUrl,
    this.cachePath,
    this.decodeWidth,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.fallback = true,
  });

  final String? imageUrl;
  final String? cachePath;
  final double? decodeWidth;
  final BoxFit fit;
  final Alignment alignment;
  final bool fallback;

  @override
  Widget build(BuildContext context) {
    final cacheWidth = decodeWidth == null
        ? null
        : (context.tvs(decodeWidth!) * MediaQuery.devicePixelRatioOf(context))
              .round();
    final empty = fallback ? const _PosterFallback() : const SizedBox.expand();
    final cache = cachePath ?? '';
    if (cache.isNotEmpty) {
      return Image.file(
        File(cache),
        fit: fit,
        alignment: alignment,
        width: double.infinity,
        height: double.infinity,
        cacheWidth: cacheWidth,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => empty,
      );
    }
    final url = imageUrl ?? '';
    if (url.isEmpty) return empty;
    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      alignment: alignment,
      width: double.infinity,
      height: double.infinity,
      memCacheWidth: cacheWidth,
      httpHeaders: url.contains('doubanio.com') ? Const.doubanHeader : null,
      fadeInDuration: const Duration(milliseconds: 180),
      cacheManager: coverCacheManager(url),
      placeholder: (_, _) => fallback
          ? const ColoredBox(color: TvTokens.surface)
          : const SizedBox.expand(),
      errorWidget: (_, _, _) => empty,
    );
  }
}

/// CatTV 评分行：豆 / IMDb / TMDB / 番茄 / 观众 / MC 用彩色小标签。
class TvScoreBadges extends StatelessWidget {
  const TvScoreBadges({super.key, required this.scores, this.fallback});

  final List<MediaScore> scores;

  /// 没有多来源评分时显示站点自己的分。
  final String? fallback;

  @override
  Widget build(BuildContext context) {
    if (scores.isEmpty) {
      final single = fallback;
      if (single == null || single.isEmpty) return const SizedBox.shrink();
      return _badge(context, '评分', const Color(0xFFF5C518), Colors.black, single);
    }
    return Wrap(
      spacing: context.tvs(10),
      runSpacing: context.tvs(4),
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final score in scores)
          switch (score.kind) {
            ScoreKind.douban => _badge(
              context,
              '豆',
              const Color(0xFF2E963D),
              Colors.white,
              score.compact,
            ),
            ScoreKind.imdb => _badge(
              context,
              'IMDb',
              const Color(0xFFF5C518),
              Colors.black,
              score.compact,
            ),
            ScoreKind.tmdb => _badge(
              context,
              'TMDB',
              const Color(0xFF01B4E4),
              Colors.white,
              score.compact,
            ),
            ScoreKind.rotten => _badge(
              context,
              '番茄',
              const Color(0xFFFA320A),
              Colors.white,
              score.compact,
            ),
            ScoreKind.rottenAudience => _badge(
              context,
              '观众',
              const Color(0xFFFFB400),
              Colors.black,
              score.compact,
            ),
            ScoreKind.metacritic => _badge(
              context,
              'MC',
              const Color(0xFF66CC33),
              Colors.white,
              score.compact,
            ),
          },
      ],
    );
  }

  Widget _badge(
    BuildContext context,
    String label,
    Color color,
    Color onColor,
    String value,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(context.tvs(4)),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.tvs(4),
              vertical: context.tvs(1),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: onColor,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                height: 1.2,
              ),
            ),
          ),
        ),
        SizedBox(width: context.tvs(4)),
        Text(
          value,
          style: const TextStyle(
            color: TvTokens.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

/// 海报网格：列数按宽度算，接近底部时回调加载更多。
class TvPosterGrid extends StatelessWidget {
  const TvPosterGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.onNearEnd,
    this.padding,
  });

  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final VoidCallback? onNearEnd;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final gap = context.tvs(18);
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = (constraints.maxWidth / context.tvs(124))
            .floor()
            .clamp(3, 9);
        return NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (onNearEnd == null) return false;
            final metrics = notification.metrics;
            if (metrics.pixels > metrics.maxScrollExtent - context.tvs(400)) {
              onNearEnd!();
            }
            return false;
          },
          child: GridView.builder(
            padding:
                padding ??
                EdgeInsets.fromLTRB(
                  context.tvs(36),
                  context.tvs(12),
                  context.tvs(36),
                  context.tvs(36),
                ),
            clipBehavior: Clip.none,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: gap,
              crossAxisSpacing: gap,
              // 2:3 封面 + 标题两行
              childAspectRatio: 0.56,
            ),
            itemCount: itemCount,
            itemBuilder: itemBuilder,
          ),
        );
      },
    );
  }
}
