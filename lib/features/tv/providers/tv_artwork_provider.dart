import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee_core/vee_core.dart';

typedef TvArtworkKey = ({String title, String year});

TvArtworkKey tvArtworkKey(Video video) =>
    (title: (video.vodName ?? '').trim(), year: (video.vodYear ?? '').trim());

/// TMDB 横版剧照、片名 Logo、类型。查不到或 TMDB 不通时是空的，界面退回竖版海报。
final tvArtworkProvider = FutureProvider.autoDispose
    .family<MediaArtwork, TvArtworkKey>((ref, key) async {
      final link = ref.keepAlive();
      final artwork = await TmdbArtwork.lookup(title: key.title, year: key.year);
      // 查不到的结果不长期占着 provider，TmdbArtwork 自己有缓存。
      if (artwork.isEmpty) link.close();
      return artwork;
    });

/// 评分、简介不全时补一次完整查询（含 MC / TMDB），首页列表只补了豆瓣 / IMDb / 番茄。
final tvMediaProfileProvider = FutureProvider.autoDispose
    .family<MediaProfile, TvArtworkKey>((ref, key) {
      return MediaScorebook.lookup(title: key.title, year: key.year);
    });

/// 页面已有的评分优先，缺的分数用完整查询补。
List<MediaScore> mergeScores(Video video, MediaProfile? extra) {
  final base = video.scores?.scores ?? const <MediaScore>[];
  if (extra == null || extra.scores.isEmpty) return base;
  final kinds = base.map((score) => score.kind).toSet();
  return [
    ...base,
    for (final score in extra.scores)
      if (!kinds.contains(score.kind)) score,
  ];
}
