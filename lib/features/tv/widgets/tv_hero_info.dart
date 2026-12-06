import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/features/tv/providers/tv_artwork_provider.dart';
import 'package:vee/features/tv/tv_tokens.dart';
import 'package:vee/features/tv/widgets/tv_poster.dart';
import 'package:vee_core/vee_core.dart';

/// 背景左下角的影片信息：片名 Logo（没有就用大字标题）、元信息、评分、两行简介。
class TvHeroInfo extends ConsumerWidget {
  const TvHeroInfo({
    super.key,
    required this.video,
    this.extraScores,
    this.synopsisLines = 2,
    this.titleSize = 40,
  });

  final Video video;

  /// 详情页补查到的评分；首页只用列表里已有的。
  final List<MediaScore>? extraScores;
  final int synopsisLines;
  final double titleSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artwork = ref.watch(tvArtworkProvider(tvArtworkKey(video))).value;
    final genres = artwork?.genres ?? const <String>[];
    final meta = tvMetaLine([
      video.vodYear,
      genres.isEmpty ? video.typeName : genres.take(3).join(' / '),
      video.vodArea,
      video.vodRemarks,
    ]);
    // 站源简介优先，避免 OMDB/TMDB 英文 Plot 盖住中文简介
    var synopsis = tvPlainText(video.vodContent);
    if (synopsis.isEmpty) synopsis = tvPlainText(video.scores?.synopsis);
    if (synopsis.isEmpty) synopsis = (artwork?.overview ?? '').trim();
    final scores = extraScores ?? video.scores?.scores ?? const <MediaScore>[];
    final logo = artwork?.logo;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSwitcher(
          duration: TvTokens.backdropFade,
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.bottomLeft,
            children: [...previous, ?current],
          ),
          child: logo != null && logo.isNotEmpty
              ? ConstrainedBox(
                  key: ValueKey(logo),
                  constraints: BoxConstraints(
                    maxWidth: context.tvs(360),
                    maxHeight: context.tvs(titleSize * 2.2),
                  ),
                  child: CachedNetworkImage(
                    imageUrl: logo,
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomLeft,
                    fadeInDuration: Duration.zero,
                    placeholder: (_, _) => _title(context),
                    errorWidget: (_, _, _) => _title(context),
                  ),
                )
              : KeyedSubtree(
                  key: ValueKey('t:${video.vodName}'),
                  child: _title(context),
                ),
        ),
        SizedBox(height: context.tvs(12)),
        if (meta.isNotEmpty)
          Text(
            meta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: TvTokens.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        if (scores.isNotEmpty || (video.displayScore ?? '').isNotEmpty) ...[
          SizedBox(height: context.tvs(10)),
          TvScoreBadges(scores: scores, fallback: video.displayScore),
        ],
        if (synopsis.isNotEmpty) ...[
          SizedBox(height: context.tvs(10)),
          Text(
            synopsis,
            maxLines: synopsisLines,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: TvTokens.textSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ],
    );
  }

  Widget _title(BuildContext context) {
    return Text(
      video.vodName ?? '',
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: TvTokens.textPrimary,
        fontSize: titleSize,
        fontWeight: FontWeight.w900,
        height: 1.1,
        shadows: const [Shadow(color: Colors.black54, blurRadius: 12)],
      ),
    );
  }
}
