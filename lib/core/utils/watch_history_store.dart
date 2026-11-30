import 'dart:convert';
import 'dart:io';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/models/history.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/utils/db.dart';
import 'package:vee/core/utils/image_cache_manager.dart';

/// 观看历史写入（播放页 / 投屏共用）
class WatchHistoryStore {
  WatchHistoryStore._();

  static Future<void> save({
    required Site site,
    required Video video,
    required Map<String, List<PlayUrl>> playUrls,
    required int videoIndex,
    String? vendorName,
    int vendorIndex = 0,
    required Duration position,
    bool allowZeroPosition = false,
    bool cacheCover = true,
  }) async {
    final useHistory = DB().get<bool>(CacheKeys.useHistory) ?? true;
    if (!useHistory) return;
    if (position < Duration.zero) return;
    if (!allowZeroPosition && position <= Duration.zero) return;

    var videoToSave = video;
    if (cacheCover) {
      final pic = video.vodPic ?? '';
      final cache = video.vodPicCache ?? '';
      final cacheOk = cache.isNotEmpty && await File(cache).exists();
      if (pic.isNotEmpty && !pic.startsWith('file:') && !cacheOk) {
        final path = await ImageCacheManager().cacheNetworkImage(
          siteKey: site.key,
          url: pic,
        );
        if (path.isNotEmpty) {
          videoToSave = video.copyWith(vodPicCache: path);
        }
      }
    }

    final history = History(
      site: site,
      video: videoToSave,
      playUrls: playUrls,
      videoIndex: '$videoIndex',
      vendorName: vendorName,
      vendorIndex: vendorIndex,
      position: '${position.inMilliseconds}',
      updateTime: DateTime.now(),
    );

    final key = '${site.key}-${video.vodId}';
    await DB().save(key, jsonEncode(history.toJson()));

    final cacheHistories = DB().get<List<String>>(CacheKeys.watchHistory) ?? [];
    if (!cacheHistories.contains(key)) {
      cacheHistories.add(key);
      await DB().save(CacheKeys.watchHistory, cacheHistories);
    }
  }
}
