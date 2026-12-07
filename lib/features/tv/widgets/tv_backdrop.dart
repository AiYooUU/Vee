import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/features/tv/providers/tv_artwork_provider.dart';
import 'package:vee/features/tv/tv_tokens.dart';
import 'package:vee/features/tv/widgets/tv_poster.dart';

/// 全屏背景。有 TMDB 横版剧照时铺满；没有时用竖版海报模糊铺底，右侧放清晰海报。
/// 换片交叉淡入，左侧和底部压暗给文字留对比度。
class TvBackdrop extends ConsumerWidget {
  const TvBackdrop({super.key, required this.video, this.posterOnRight = true});

  final Video? video;

  /// 首页回退时右侧放清晰海报；详情页海报单独排版，不需要。
  final bool posterOnRight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final video = this.video;
    final artwork = video == null
        ? null
        : ref.watch(tvArtworkProvider(tvArtworkKey(video))).value;
    final backdrop = artwork?.backdrop;
    final Widget layer;
    final Object layerKey;
    if (video == null) {
      layer = const ColoredBox(color: TvTokens.background);
      layerKey = 'empty';
    } else if (backdrop != null && backdrop.isNotEmpty) {
      layer = CachedNetworkImage(
        imageUrl: backdrop,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        width: double.infinity,
        height: double.infinity,
        fadeInDuration: Duration.zero,
        placeholder: (_, _) => _PosterFallback(video: video, showPoster: false),
        errorWidget: (_, _, _) =>
            _PosterFallback(video: video, showPoster: posterOnRight),
      );
      layerKey = backdrop;
    } else {
      layer = _PosterFallback(video: video, showPoster: posterOnRight);
      layerKey = 'poster:${video.vodPic}:${video.vodPicCache}';
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: TvTokens.background),
        AnimatedSwitcher(
          duration: TvTokens.backdropFade,
          layoutBuilder: (current, previous) => Stack(
            fit: StackFit.expand,
            children: [...previous, ?current],
          ),
          child: KeyedSubtree(key: ValueKey(layerKey), child: layer),
        ),
        const _Scrims(),
      ],
    );
  }
}

class _PosterFallback extends StatelessWidget {
  const _PosterFallback({required this.video, required this.showPoster});

  final Video video;
  final bool showPoster;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final posterHeight = size.height * 0.62;
    return Stack(
      fit: StackFit.expand,
      children: [
        // 小尺寸解码再放大模糊，省内存也更柔和
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Opacity(
            opacity: 0.55,
            child: TvCover(
              imageUrl: video.vodPic,
              cachePath: video.vodPicCache,
              decodeWidth: 120,
              fallback: false,
            ),
          ),
        ),
        if (showPoster)
          Positioned(
            right: context.tvs(64),
            top: context.tvs(TvTokens.navHeight + 18),
            height: posterHeight,
            width: posterHeight * 2 / 3,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                  context.tvs(TvTokens.radiusPoster),
                ),
                boxShadow: const [
                  BoxShadow(color: Colors.black54, blurRadius: 30),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  context.tvs(TvTokens.radiusPoster),
                ),
                child: TvCover(
                  imageUrl: video.vodPic,
                  cachePath: video.vodPicCache,
                  decodeWidth: 300,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Scrims extends StatelessWidget {
  const _Scrims();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xF207070B), Color(0x9907070B), Color(0x1A07070B)],
              stops: [0, 0.42, 0.8],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x8C000000),
                Color(0x00000000),
                Color(0xB307070B),
                TvTokens.background,
              ],
              stops: [0, 0.2, 0.62, 1],
            ),
          ),
        ),
      ],
    );
  }
}
