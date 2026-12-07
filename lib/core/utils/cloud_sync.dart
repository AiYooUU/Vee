import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:vee/core/config/vee_backend.dart';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/models/favorite.dart';
import 'package:vee/core/models/history.dart';
import 'package:vee/core/utils/db.dart';
import 'package:vee/core/utils/device_id.dart';
import 'package:vee/core/utils/http.dart';
import 'package:vee/core/utils/image_cache_manager.dart';

class CloudSyncException implements Exception {
  CloudSyncException(this.message);

  final String message;

  @override
  String toString() => message;
}

class _CloudSnapshot {
  const _CloudSnapshot({
    required this.updatedAt,
    required this.histories,
    required this.favorites,
  });

  final String? updatedAt;
  final List<History> histories;
  final List<Favorite> favorites;
}

class _CloudConflict implements Exception {
  _CloudConflict(this.snapshot);

  final _CloudSnapshot snapshot;
}

/// 按设备把观看历史和收藏与自建服务端的 `/api/sync` 对齐。
///
/// 先下载云端快照，再按条目更新时间做三方合并，最后带上云端的
/// `updatedAt` 整包上传。时间对不上时服务端返回 409 和最新快照，合并后再传一次。
class CloudSyncService {
  static const _timeout = Duration(seconds: 90);

  static bool get isAvailable => VeeBackend.isConfigured;

  Future<bool> run() async {
    if (!isAvailable) throw CloudSyncException('未配置同步服务');
    final deviceId = await DeviceId.current();
    var remote = await _download(deviceId);

    for (var attempt = 0; attempt < 2; attempt++) {
      final baseline = _baseline();
      final mergedHistories = _mergeHistories(
        local: _readHistories(),
        remote: remote.histories,
        baseKeys: baseline.histories,
      );
      final mergedFavorites = _mergeFavorites(
        local: _readFavorites(),
        remote: remote.favorites,
        baseKeys: baseline.favorites,
      );

      try {
        final saved = await _upload(
          deviceId: deviceId,
          baseUpdatedAt: remote.updatedAt,
          histories: mergedHistories,
          favorites: mergedFavorites,
        );
        return await _persist(
          histories: mergedHistories,
          favorites: mergedFavorites,
          updatedAt: saved.updatedAt ?? remote.updatedAt,
        );
      } on _CloudConflict catch (error) {
        remote = error.snapshot;
      }
    }

    throw CloudSyncException('云端记录刚被更新，请再试一次');
  }

  Future<_CloudSnapshot> _download(String deviceId) async {
    try {
      final response = await Http().get(
        path: VeeBackend.endpoint('/api/sync/download'),
        param: {'deviceId': deviceId, ...VeeBackend.auth},
        options: Options(
          receiveTimeout: _timeout,
          sendTimeout: _timeout,
          headers: {'X-Device-Id': deviceId},
        ),
      );
      return _parseSnapshot(response.data);
    } on DioException catch (error) {
      throw _wrap(error);
    }
  }

  Future<_CloudSnapshot> _upload({
    required String deviceId,
    required String? baseUpdatedAt,
    required List<History> histories,
    required List<Favorite> favorites,
  }) async {
    try {
      final response = await Http().post(
        path: VeeBackend.endpoint('/api/sync/upload'),
        queryParameters: VeeBackend.auth,
        data: {
          'deviceId': deviceId,
          'baseUpdatedAt': baseUpdatedAt,
          'histories': histories.map(_historyPayload).toList(),
          'favorites': favorites.map(_favoritePayload).toList(),
        },
        options: Options(
          receiveTimeout: _timeout,
          sendTimeout: _timeout,
          headers: {'X-Device-Id': deviceId},
        ),
      );
      return _parseSnapshot(response.data);
    } on DioException catch (error) {
      throw _wrap(error);
    }
  }

  Exception _wrap(DioException error) {
    final data = error.response?.data;
    if (error.response?.statusCode == 409 && data is Map) {
      return _CloudConflict(_parseSnapshot(data));
    }

    final message = data is Map ? data['message'] : null;
    if (message is String && message.trim().isNotEmpty) {
      return CloudSyncException(message.trim());
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return CloudSyncException('网络不可用');
      default:
        return CloudSyncException('同步失败');
    }
  }

  _CloudSnapshot _parseSnapshot(dynamic data) {
    if (data is! Map) {
      throw CloudSyncException('同步响应无效');
    }
    final updatedAt = data['updatedAt'];
    return _CloudSnapshot(
      updatedAt: updatedAt is String && updatedAt.trim().isNotEmpty
          ? updatedAt.trim()
          : null,
      histories: _parseHistories(data['histories']),
      favorites: _parseFavorites(data['favorites']),
    );
  }

  List<History> _parseHistories(dynamic raw) {
    if (raw is! List) throw CloudSyncException('云端历史格式不正确');
    return raw.map((item) {
      if (item is! Map) throw CloudSyncException('云端历史格式不正确');
      try {
        return History.fromJson(_jsonMap(item));
      } catch (_) {
        throw CloudSyncException('云端历史无法读取');
      }
    }).toList();
  }

  List<Favorite> _parseFavorites(dynamic raw) {
    if (raw is! List) throw CloudSyncException('云端收藏格式不正确');
    return raw.map((item) {
      if (item is! Map) throw CloudSyncException('云端收藏格式不正确');
      try {
        return Favorite.fromJson(_jsonMap(item));
      } catch (_) {
        throw CloudSyncException('云端收藏无法读取');
      }
    }).toList();
  }

  Map<String, dynamic> _jsonMap(Map raw) {
    return raw.map((key, value) => MapEntry('$key', _jsonValue(value)));
  }

  dynamic _jsonValue(dynamic value) {
    if (value is Map) return _jsonMap(value);
    if (value is List) return value.map(_jsonValue).toList();
    return value;
  }

  Map<String, dynamic> _historyPayload(History history) {
    final json = history.toJson();
    _stripLocalCover(json['video']);
    return json;
  }

  Map<String, dynamic> _favoritePayload(Favorite favorite) {
    final json = favorite.toJson();
    _stripLocalCover(json['video']);
    return json;
  }

  /// 本机封面路径换机后无效，服务端也会丢掉这些字段。
  void _stripLocalCover(dynamic video) {
    if (video is! Map) return;
    video.remove('vod_pic_cache');
    final pic = video['vodPic'];
    if (pic is String && pic.toLowerCase().startsWith('file:')) {
      video['vodPic'] = '';
    }
  }

  ({Set<String> histories, Set<String> favorites}) _baseline() {
    final ready = DB().get<bool>(CacheKeys.syncBaseline) ?? false;
    if (!ready) return (histories: <String>{}, favorites: <String>{});
    return (
      histories: (DB().get<List<String>>(CacheKeys.syncHistoryKeys) ?? const [])
          .toSet(),
      favorites:
          (DB().get<List<String>>(CacheKeys.syncFavoriteKeys) ?? const [])
              .toSet(),
    );
  }

  Map<String, History> _readHistories() {
    final keys = DB().get<List<String>>(CacheKeys.watchHistory) ?? const [];
    final result = <String, History>{};
    for (final key in keys) {
      final raw = DB().get<String>(key);
      if (raw == null || raw.isEmpty) continue;
      try {
        final history = History.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
        result[_historyKey(history)] = history;
      } catch (_) {}
    }
    return result;
  }

  Map<String, Favorite> _readFavorites() {
    final keys = DB().get<List<String>>(CacheKeys.favorites) ?? const [];
    final result = <String, Favorite>{};
    for (final key in keys) {
      final raw = DB().get<String>(key);
      if (raw == null || raw.isEmpty) continue;
      try {
        final favorite = Favorite.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
        result[_favoriteKey(favorite)] = favorite;
      } catch (_) {}
    }
    return result;
  }

  List<History> _mergeHistories({
    required Map<String, History> local,
    required List<History> remote,
    required Set<String> baseKeys,
  }) {
    final remoteMap = <String, History>{
      for (final item in remote) _historyKey(item): item,
    };
    final merged = <String, History>{};

    for (final entry in local.entries) {
      final remoteItem = remoteMap[entry.key];
      if (remoteItem == null) {
        if (baseKeys.contains(entry.key)) continue;
        merged[entry.key] = entry.value;
        continue;
      }
      final chosen = _isNewer(remoteItem.updateTime, entry.value.updateTime)
          ? remoteItem
          : entry.value;
      merged[entry.key] = _keepHistoryCover(chosen, entry.value);
    }

    for (final entry in remoteMap.entries) {
      if (local.containsKey(entry.key) || baseKeys.contains(entry.key)) {
        continue;
      }
      merged[entry.key] = entry.value;
    }

    final items = merged.values.toList()
      ..sort(
        (a, b) => _instant(b.updateTime).compareTo(_instant(a.updateTime)),
      );
    return items;
  }

  List<Favorite> _mergeFavorites({
    required Map<String, Favorite> local,
    required List<Favorite> remote,
    required Set<String> baseKeys,
  }) {
    final remoteMap = <String, Favorite>{
      for (final item in remote) _favoriteKey(item): item,
    };
    final merged = <String, Favorite>{};

    for (final entry in local.entries) {
      final remoteItem = remoteMap[entry.key];
      if (remoteItem == null) {
        if (baseKeys.contains(entry.key)) continue;
        merged[entry.key] = entry.value;
        continue;
      }
      final chosen = _isNewer(remoteItem.updateTime, entry.value.updateTime)
          ? remoteItem
          : entry.value;
      merged[entry.key] = _keepFavoriteCover(chosen, entry.value);
    }

    for (final entry in remoteMap.entries) {
      if (local.containsKey(entry.key) || baseKeys.contains(entry.key)) {
        continue;
      }
      merged[entry.key] = entry.value;
    }

    final items = merged.values.toList()
      ..sort(
        (a, b) => _instant(b.updateTime).compareTo(_instant(a.updateTime)),
      );
    return items;
  }

  History _keepHistoryCover(History chosen, History local) {
    final cache = local.video.vodPicCache ?? '';
    if (cache.isEmpty || (chosen.video.vodPicCache ?? '').isNotEmpty) {
      return chosen;
    }
    return History(
      site: chosen.site,
      video: chosen.video.copyWith(vodPicCache: cache),
      playUrls: chosen.playUrls,
      videoIndex: chosen.videoIndex,
      vendorName: chosen.vendorName,
      vendorIndex: chosen.vendorIndex,
      position: chosen.position,
      updateTime: chosen.updateTime,
    );
  }

  Favorite _keepFavoriteCover(Favorite chosen, Favorite local) {
    final cache = local.video.vodPicCache ?? '';
    if (cache.isEmpty || (chosen.video.vodPicCache ?? '').isNotEmpty) {
      return chosen;
    }
    return Favorite(
      site: chosen.site,
      video: chosen.video.copyWith(vodPicCache: cache),
      updateTime: chosen.updateTime,
    );
  }

  Future<bool> _persist({
    required List<History> histories,
    required List<Favorite> favorites,
    required String? updatedAt,
  }) async {
    final historyChanged = await _writeHistories(histories);
    final favoriteChanged = await _writeFavorites(favorites);
    await DB().save(CacheKeys.syncBaseline, true);
    await DB().save(
      CacheKeys.syncHistoryKeys,
      histories.map(_historyKey).toSet().toList(),
    );
    await DB().save(
      CacheKeys.syncFavoriteKeys,
      favorites.map(_favoriteKey).toSet().toList(),
    );
    await DB().save(CacheKeys.syncBaseUpdatedAt, updatedAt ?? '');
    await DB().save(
      CacheKeys.lastSyncAt,
      DateTime.now().millisecondsSinceEpoch,
    );
    return historyChanged || favoriteChanged;
  }

  Future<bool> _writeHistories(List<History> items) async {
    var changed = false;
    final newKeys = <String>[];
    final seen = <String>{};
    for (final item in items) {
      final key = _historyKey(item);
      if (!seen.add(key)) continue;
      newKeys.add(key);
      final encoded = jsonEncode(item.toJson());
      if (DB().get<String>(key) != encoded) {
        await DB().save(key, encoded);
        changed = true;
      }
    }

    final oldKeys = DB().get<List<String>>(CacheKeys.watchHistory) ?? const [];
    for (final key in oldKeys) {
      if (seen.contains(key)) continue;
      await _dropHistory(key);
      changed = true;
    }
    if (!_sameList(oldKeys, newKeys)) {
      await DB().save(CacheKeys.watchHistory, newKeys);
      changed = true;
    }
    return changed;
  }

  Future<bool> _writeFavorites(List<Favorite> items) async {
    var changed = false;
    final newKeys = <String>[];
    final seen = <String>{};
    for (final item in items) {
      final key = _favoriteKey(item);
      if (!seen.add(key)) continue;
      newKeys.add(key);
      final encoded = jsonEncode(item.toJson());
      if (DB().get<String>(key) != encoded) {
        await DB().save(key, encoded);
        changed = true;
      }
    }

    final oldKeys = DB().get<List<String>>(CacheKeys.favorites) ?? const [];
    for (final key in oldKeys) {
      if (seen.contains(key)) continue;
      await DB().remove(key);
      changed = true;
    }
    if (!_sameList(oldKeys, newKeys)) {
      await DB().save(CacheKeys.favorites, newKeys);
      changed = true;
    }
    return changed;
  }

  Future<void> _dropHistory(String key) async {
    final raw = DB().get<String>(key);
    if (raw != null && raw.isNotEmpty) {
      try {
        final history = History.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
        await ImageCacheManager().deleteCachedFile(history.video.vodPicCache);
      } catch (_) {}
    }
    await DB().remove(key);
  }

  bool _sameList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  bool _isNewer(DateTime? remote, DateTime? local) {
    return _instant(remote).isAfter(_instant(local));
  }

  DateTime _instant(DateTime? value) {
    return value ?? DateTime.fromMillisecondsSinceEpoch(0);
  }

  String _historyKey(History history) {
    return '${history.site.key}-${history.video.vodId}';
  }

  String _favoriteKey(Favorite favorite) {
    return '${favorite.site.key}_${favorite.video.vodId}';
  }
}
