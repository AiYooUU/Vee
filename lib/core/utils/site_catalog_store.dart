import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/utils/catalog_paths.dart';
import 'package:vee/core/utils/db.dart';

/// 当前线路的站源列表。正文在应用支持目录的 `catalog/sites.json`。
///
/// 偏好（是否启用、哪一个是主页）和站源正文存在同一份文件里。
/// 写入串行进行，后一次保存不会被前一次的落盘盖掉。
class SiteCatalogStore {
  SiteCatalogStore._();

  static final SiteCatalogStore instance = SiteCatalogStore._();

  static const fileName = 'sites.json';
  static const schema = 1;

  List<Site> _sites = const [];
  String _wallpaperUrl = '';
  JsonDocumentStore? _store;
  Future<void> _tail = Future<void>.value();
  int _generation = 0;
  bool _ready = false;

  bool get isReady => _ready;

  /// 线路 JSON 根级 `wallpaper` / `wallpaperUrl`。
  String get wallpaperUrl => _wallpaperUrl;

  Future<void> init() async {
    if (_ready) return;
    final file = await CatalogPaths.file(fileName);
    _store = JsonDocumentStore(file);
    if (await file.exists()) {
      final parsed = _decode(await file.readAsString());
      _sites = parsed.sites;
      _wallpaperUrl = parsed.wallpaperUrl;
      _ready = true;
      return;
    }

    final legacy = DB().get<List<String>>(CacheKeys.allSites) ?? const [];
    final migrated = <Site>[];
    for (final raw in legacy) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is! Map) continue;
        migrated.add(Site.fromJson(Map<String, dynamic>.from(decoded)));
      } catch (error) {
        debugPrint('[catalog] skip legacy site: $error');
      }
    }
    _sites = migrated;
    _wallpaperUrl = '';
    _ready = true;
    if (migrated.isNotEmpty) {
      await _write(migrated, _wallpaperUrl);
      await DB().remove(CacheKeys.allSites);
    }
  }

  List<Site> read() => List<Site>.of(_sites);

  /// 内存立刻换成 [sites]；[wallpaperUrl] 非 null 时同步更新线路背景。
  Future<void> save(List<Site> sites, {String? wallpaperUrl}) {
    final next = List<Site>.of(sites);
    if (wallpaperUrl != null) {
      _wallpaperUrl = wallpaperUrl.trim();
    }
    final generation = ++_generation;
    _sites = next;
    final encoded = _encode(next, _wallpaperUrl);
    final store = _store;
    final result = _tail.then((_) async {
      if (generation != _generation || store == null) return;
      try {
        await store.write(encoded);
      } catch (error, stack) {
        debugPrint('[catalog] save failed: $error\n$stack');
        rethrow;
      }
    });
    _tail = result.then((_) {}, onError: (_, _) {});
    return result;
  }

  Future<void> _write(List<Site> sites, String wallpaperUrl) {
    final store = _store;
    if (store == null) return Future<void>.value();
    return store.write(_encode(sites, wallpaperUrl));
  }

  String _encode(List<Site> sites, String wallpaperUrl) {
    final map = <String, dynamic>{
      'schema': schema,
      'sites': sites.map((site) => site.toJson()).toList(),
    };
    final wallpaper = wallpaperUrl.trim();
    if (wallpaper.isNotEmpty) {
      map['wallpaper'] = wallpaper;
    }
    return jsonEncode(map);
  }

  ({List<Site> sites, String wallpaperUrl}) _decode(String raw) {
    if (raw.trim().isEmpty) {
      return (sites: const <Site>[], wallpaperUrl: '');
    }
    final decoded = jsonDecode(raw);
    if (decoded is List) {
      return (sites: _sitesFromList(decoded), wallpaperUrl: '');
    }
    if (decoded is! Map) {
      return (sites: const <Site>[], wallpaperUrl: '');
    }
    final schemaValue = decoded['schema'];
    if (schemaValue is num && schemaValue.toInt() > schema) {
      debugPrint(
        '[catalog] sites.json schema $schemaValue is newer than $schema',
      );
    }
    final list = decoded['sites'];
    if (list is! List) {
      return (sites: const <Site>[], wallpaperUrl: '');
    }
    return (
      sites: _sitesFromList(list),
      wallpaperUrl: _readWallpaper(decoded),
    );
  }

  static String _readWallpaper(Map<dynamic, dynamic> data) {
    final raw = data['wallpaper'] ?? data['wallpaperUrl'] ?? '';
    return raw.toString().trim();
  }

  List<Site> _sitesFromList(List<dynamic> list) {
    final sites = <Site>[];
    for (final item in list) {
      if (item is! Map) continue;
      try {
        final map = Map<String, dynamic>.from(item);
        sites.add(Site.fromJson(map));
      } catch (error) {
        debugPrint('[catalog] skip site: $error');
      }
    }
    return sites;
  }
}
