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
  JsonDocumentStore? _store;
  Future<void> _tail = Future<void>.value();
  int _generation = 0;
  bool _ready = false;

  bool get isReady => _ready;

  Future<void> init() async {
    if (_ready) return;
    final file = await CatalogPaths.file(fileName);
    _store = JsonDocumentStore(file);
    if (await file.exists()) {
      _sites = _decode(await file.readAsString());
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
    _ready = true;
    if (migrated.isNotEmpty) {
      await _write(migrated);
      await DB().remove(CacheKeys.allSites);
    }
  }

  List<Site> read() => List<Site>.of(_sites);

  /// 内存立刻换成 [sites]，磁盘按顺序写最新一份。
  Future<void> save(List<Site> sites) {
    final next = List<Site>.of(sites);
    final generation = ++_generation;
    _sites = next;
    final encoded = jsonEncode({
      'schema': schema,
      'sites': next.map((site) => site.toJson()).toList(),
    });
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

  Future<void> _write(List<Site> sites) {
    final store = _store;
    if (store == null) return Future<void>.value();
    return store.write(
      jsonEncode({
        'schema': schema,
        'sites': sites.map((site) => site.toJson()).toList(),
      }),
    );
  }

  List<Site> _decode(String raw) {
    if (raw.trim().isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is List) {
      return _sitesFromList(decoded);
    }
    if (decoded is! Map) return const [];
    final schemaValue = decoded['schema'];
    if (schemaValue is num && schemaValue.toInt() > schema) {
      debugPrint('[catalog] sites.json schema $schemaValue is newer than $schema');
    }
    final list = decoded['sites'];
    if (list is! List) return const [];
    return _sitesFromList(list);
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
