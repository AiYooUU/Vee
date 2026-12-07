import 'package:pool/pool.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/spiders/spider.dart';
import 'package:vee_core/vee_core.dart';

/// 列表用的评分补全。只打 WMDB（一次请求拿豆瓣 / IMDb / 番茄），不烧 OMDB/TMDB 额度。
abstract final class MediaEnrichment {
  static const listKinds = {
    ScoreKind.douban,
    ScoreKind.imdb,
    ScoreKind.rotten,
  };

  /// 已有站点分或已补过远程分的跳过。
  static bool needsLookup(Video video) {
    if (video.scores?.primary != null) return false;
    return video.displayScore == null;
  }

  static Future<Video> fill(
    Video video, {
    Set<ScoreKind>? kinds,
    SpiderCancelToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    if (!needsLookup(video)) return video;

    final profile = await MediaScorebook.lookup(
      title: video.vodName ?? '',
      year: video.vodYear,
      kinds: kinds ?? listKinds,
    );
    cancel?.throwIfCancelled();
    return video.mergeMedia(profile);
  }

  /// 并发补分；[onProgress] 每补完一条回调一次，方便首页逐步刷新角标。
  static Future<List<Video>> fillAll(
    List<Video> videos, {
    Set<ScoreKind>? kinds,
    int concurrency = 4,
    SpiderCancelToken? cancel,
    void Function(int index, Video video)? onProgress,
  }) async {
    if (videos.isEmpty) return videos;
    final out = List<Video>.from(videos);
    final pool = Pool(concurrency);
    try {
      await Future.wait([
        for (var i = 0; i < videos.length; i++)
          pool.withResource(() async {
            cancel?.throwIfCancelled();
            final current = out[i];
            if (!needsLookup(current)) return;
            final next = await fill(current, kinds: kinds, cancel: cancel);
            out[i] = next;
            onProgress?.call(i, next);
          }),
      ]);
    } on SpiderCancelled {
      // 保留已补到的
    } finally {
      await pool.close();
    }
    return out;
  }
}
