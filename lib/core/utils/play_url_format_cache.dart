import 'dart:async';
import 'dart:collection';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/spiders/spider.dart';
import 'package:vee/core/utils/video_url_resolver.dart';

/// 播放列表格式化：内存 LRU + 进行中 Future 去重。
///
/// 主页点击时可 [prefetch]，播放页再 [obtain] 同一 Future，
/// 把 rule3/rule4 等耗时叠进页面转场，而不拖慢主页封面加载。
class PlayUrlFormatCache {
  PlayUrlFormatCache._();
  static final PlayUrlFormatCache instance = PlayUrlFormatCache._();

  static const int maxEntries = 40;

  final LinkedHashMap<String, Map<String, List<PlayUrl>>> _cache =
      LinkedHashMap();
  final Map<String, Future<Map<String, List<PlayUrl>>>> _inflight = {};

  String keyFor(Site site, Video video, {bool updatePlayUrl = false}) =>
      '${site.key}|${video.vodId}|${video.vodPlayUrl ?? ''}'
      '${updatePlayUrl ? '|detail' : ''}';

  /// 点击时 fire-and-forget，与导航并行。
  void prefetch(Site site, Video video) {
    unawaited(obtain(site, video));
  }

  /// 历史进播放：强制走详情接口拉最新选集，与转场并行。
  void prefetchLatest(Site site, Video video) {
    unawaited(obtain(site, video, updatePlayUrl: true));
  }

  /// 取缓存 / 复用进行中请求 / 发起新格式化。
  Future<Map<String, List<PlayUrl>>> obtain(
    Site site,
    Video video, {
    bool forceRefresh = false,
    bool updatePlayUrl = false,
    SpiderCancelToken? cancel,
  }) {
    // 只有 CMS 有详情接口；其余站源退化为强制重格式化本地已有 playUrl
    final wantDetail = updatePlayUrl && site.isCms;
    final key = keyFor(site, video, updatePlayUrl: wantDetail);

    if (forceRefresh || wantDetail) {
      _cache.remove(key);
      // 顺带清掉不含 detail 的旧键，避免合并后仍看到旧缓存
      if (wantDetail) {
        _cache.remove(keyFor(site, video));
      }
    }

    if (!forceRefresh && !wantDetail) {
      final cached = _cache[key];
      if (cached != null) {
        _touch(key, cached);
        return Future.value(cached);
      }
    }

    final pending = _inflight[key];
    if (pending != null) return pending;

    late final Future<Map<String, List<PlayUrl>>> future;
    future =
        _runFormat(
          key,
          site,
          video,
          updatePlayUrl: wantDetail,
          cancel: cancel,
        ).whenComplete(() {
          if (identical(_inflight[key], future)) {
            _inflight.remove(key);
          }
        });

    _inflight[key] = future;
    return future;
  }

  Future<Map<String, List<PlayUrl>>> _runFormat(
    String key,
    Site site,
    Video video, {
    required bool updatePlayUrl,
    SpiderCancelToken? cancel,
  }) async {
    final result = await VideoUrlResolver.formatPlayUrlList(
      site,
      video,
      updatePlayUrl: updatePlayUrl,
      cancel: cancel,
    );
    if (result.isNotEmpty) {
      _put(key, result);
      // detail 成功后同步写入普通 key，供后续非 detail obtain 命中
      if (updatePlayUrl) {
        _put(keyFor(site, video), result);
      }
    }
    return result;
  }

  void invalidate(Site site, Video video) {
    _cache.remove(keyFor(site, video));
    _cache.remove(keyFor(site, video, updatePlayUrl: true));
    _inflight.remove(keyFor(site, video));
    _inflight.remove(keyFor(site, video, updatePlayUrl: true));
  }

  void _touch(String key, Map<String, List<PlayUrl>> value) {
    _cache.remove(key);
    _cache[key] = value;
  }

  void _put(String key, Map<String, List<PlayUrl>> value) {
    _cache.remove(key);
    _cache[key] = value;
    while (_cache.length > maxEntries) {
      _cache.remove(_cache.keys.first);
    }
  }
}
