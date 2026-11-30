import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/models/history.dart';
import 'package:vee/core/utils/db.dart';
import 'package:vee/core/utils/image_cache_manager.dart';
import 'package:vee/features/history/models/history_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'history_provider.g.dart';

@riverpod
class HistoryNotifier extends _$HistoryNotifier {
  @override
  Future<HistoryState> build() async {
    try {
      final cacheHistories =
          DB().get<List<String>>(CacheKeys.watchHistory) ?? [];

      if (cacheHistories.isEmpty) {
        return const HistoryState(histories: []);
      }

      final histories =
          cacheHistories
              .map((history) {
                try {
                  final encodeHistory = DB().get<String>(history);
                  if (encodeHistory == null || encodeHistory.isEmpty) {
                    return null;
                  }
                  return History.fromJson(jsonDecode(encodeHistory));
                } catch (_) {
                  return null;
                }
              })
              .whereType<History>()
              .toList()
            ..sort((a, b) {
              final at = a.updateTime ?? DateTime.fromMillisecondsSinceEpoch(0);
              final bt = b.updateTime ?? DateTime.fromMillisecondsSinceEpoch(0);
              return bt.compareTo(at);
            });

      // 列表先出；缺封面后台补，避免打开历史页被串行网络下载卡住
      unawaited(_backfillMissingCovers(List<History>.from(histories)));

      return HistoryState(
        histories: histories,
        cacheHistories: cacheHistories,
      );
    } catch (e) {
      return const HistoryState(histories: [], cacheHistories: []);
    }
  }

  /// 旧记录可能没有本地封面；后台下载，不阻塞页面首屏。
  Future<void> _backfillMissingCovers(List<History> seed) async {
    final updated = List<History>.from(seed);
    var changed = false;

    for (var i = 0; i < updated.length; i++) {
      final h = updated[i];
      final pic = h.video.vodPic ?? '';
      final cache = h.video.vodPicCache ?? '';
      final cacheOk = cache.isNotEmpty && File(cache).existsSync();
      if (pic.isEmpty || pic.startsWith('file:') || cacheOk) continue;

      final path = await ImageCacheManager().cacheNetworkImage(
        siteKey: h.site.key,
        url: pic,
      );
      if (path.isEmpty) continue;

      final next = History(
        site: h.site,
        video: h.video.copyWith(vodPicCache: path),
        playUrls: h.playUrls,
        videoIndex: h.videoIndex,
        vendorName: h.vendorName,
        vendorIndex: h.vendorIndex,
        position: h.position,
        updateTime: h.updateTime,
      );
      updated[i] = next;
      changed = true;
      unawaited(
        DB().save('${h.site.key}-${h.video.vodId}', jsonEncode(next.toJson())),
      );
    }

    if (!changed) return;
    final current = state.asData?.value;
    if (current == null) return;
    state = AsyncValue.data(current.copyWith(histories: updated));
  }

  Future<void> _deleteCoverCache(History item) async {
    await ImageCacheManager().deleteCachedFile(item.video.vodPicCache);
    final pic = item.video.vodPic ?? '';
    if (pic.isNotEmpty) {
      final path = await ImageCacheManager().getCachedImagePath(
        item.site.key,
        pic,
      );
      if (path.isNotEmpty) {
        await ImageCacheManager().deleteCachedFile(path);
      }
    }
  }

  /// 删除选中历史记录（含封面缓存）
  Future<void> deleteHistory(History item) async {
    await deleteHistories([item]);
  }

  /// 删除多条历史记录（含封面缓存）
  Future<void> deleteHistories(List<History> items) async {
    final currentState = state.value;
    if (currentState == null) return;

    try {
      final keys = items
          .map((item) => '${item.site.key}-${item.video.vodId}')
          .toSet();

      final newHistories = List<History>.from(currentState.histories)
        ..removeWhere(
          (history) =>
              keys.contains('${history.site.key}-${history.video.vodId}'),
        );

      final newCacheHistories = List<String>.from(currentState.cacheHistories)
        ..removeWhere(keys.contains);

      state = AsyncValue.data(
        currentState.copyWith(
          histories: newHistories,
          cacheHistories: newCacheHistories,
        ),
      );

      for (final item in items) {
        await _deleteCoverCache(item);
      }

      for (final key in keys) {
        unawaited(DB().remove(key));
      }
      unawaited(DB().save(CacheKeys.watchHistory, newCacheHistories));
    } catch (_) {}
  }

  /// 删除所有历史记录（含封面缓存）
  Future<void> deleteAllHistories({bool isPrivate = false}) async {
    final currentState = state.value;
    if (currentState == null) return;

    final newHistories = <History>[];
    final newCacheHistories = List<String>.from(currentState.cacheHistories);

    for (final item in currentState.histories) {
      final match = isPrivate ? item.site.isPrivate : !item.site.isPrivate;
      if (match) {
        final key = '${item.site.key}-${item.video.vodId}';
        await _deleteCoverCache(item);
        unawaited(DB().remove(key));
        newCacheHistories.remove(key);
      } else {
        newHistories.add(item);
      }
    }

    state = AsyncValue.data(
      currentState.copyWith(
        histories: newHistories,
        cacheHistories: newCacheHistories,
      ),
    );

    unawaited(DB().save(CacheKeys.watchHistory, newCacheHistories));
  }
}
