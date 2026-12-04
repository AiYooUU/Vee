import 'dart:convert';
import 'dart:io';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/models/custom_resource_line.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/site_catalog.dart';
import 'package:vee/core/models/css_config.dart';
import 'package:vee/core/utils/catalog_paths.dart';
import 'package:vee/core/utils/db.dart';
import 'package:vee/core/utils/http.dart';

/// 用户资源线路的持久化与站源读取。App 不内置任何线路。
class ResourceLines {
  ResourceLines._();

  static const supportedSchema = 1;
  static const _fileName = 'custom_lines.json';

  static List<CustomResourceLine> _lines = const [];
  static JsonDocumentStore? _store;
  static Future<void> _tail = Future<void>.value();
  static bool _ready = false;

  static bool isCustom(String? key) =>
      key != null && key.startsWith(CustomResourceLine.keyPrefix);

  static bool isHttpUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  /// 无效或已删除的线路回落到第一条线路；一条都没有时返回空串。
  static String normalizeKey(String? key) {
    if (isCustom(key) && findByKey(key!) != null) return key;
    final first = _lines.firstOrNull;
    return first?.key ?? '';
  }

  static String label(String? key) {
    if (!isCustom(key)) return '未选择线路';
    final line = findByKey(key!);
    if (line == null) return '未选择线路';
    final name = line.name.trim();
    return name.isEmpty ? '自定义线路' : name;
  }

  /// 读取当前选中线路的站源。未选择任何线路时抛 [ResourceLineException]。
  static Future<List<Site>> readSelected(String? key) async {
    return (await readSelectedCatalog(key)).sites;
  }

  /// 读取当前选中线路完整目录（站源 + 可选 wallpaper）。
  static Future<SiteCatalog> readSelectedCatalog(String? key) {
    final line = isCustom(key) ? findByKey(key!) : null;
    if (line == null) {
      throw ResourceLineException('还没有资源线路，请先在「资源线路」中添加');
    }
    return readCatalog(line);
  }

  static Future<void> init() async {
    if (_ready) return;
    final file = await CatalogPaths.file(_fileName);
    _store = JsonDocumentStore(file);
    if (await file.exists()) {
      _lines = _decodeLineFile(await file.readAsString());
    } else {
      _lines = _readLegacyPrefs();
      if (_lines.isNotEmpty) {
        await _persist();
        await DB().remove(CacheKeys.customResourceLines);
      }
    }
    _ready = true;
  }

  static List<CustomResourceLine> loadAll() => List.of(_lines);

  static CustomResourceLine? findByKey(String key) {
    if (!isCustom(key)) return null;
    final id = key.substring(CustomResourceLine.keyPrefix.length);
    for (final line in loadAll()) {
      if (line.id == id) return line;
    }
    return null;
  }

  static Future<void> upsert(CustomResourceLine line) async {
    final lines = loadAll();
    final index = lines.indexWhere((e) => e.id == line.id);
    if (index >= 0) {
      lines[index] = line;
    } else {
      lines.add(line);
    }
    await _saveAll(lines);
  }

  static Future<void> delete(String id) async {
    final lines = loadAll();
    CustomResourceLine? removed;
    lines.removeWhere((line) {
      if (line.id != id) return false;
      removed = line;
      return true;
    });
    await _saveAll(lines);
    await deleteSnapshot(removed?.snapshotPath);
  }

  static Future<void> deleteSnapshot(String? path) async {
    if (path == null || path.isEmpty) return;
    final file = File(path);
    if (!await file.exists()) return;
    try {
      await file.delete();
    } catch (_) {}
  }

  /// 把本地 JSON 复制到应用目录并校验站源格式。
  static Future<CustomResourceLine> prepareLocal({
    required CustomResourceLine line,
    List<int>? bytes,
  }) async {
    final root = await CatalogPaths.lineSnapshots();
    final dest = File('${root.path}/${_safeId(line.id)}.json');
    final sourcePath = normalizeFilePath(line.location);
    final source = sourcePath.isEmpty ? null : File(sourcePath);
    final File snapshot;

    if (bytes != null && bytes.isNotEmpty) {
      await dest.writeAsBytes(bytes, flush: true);
      snapshot = dest;
    } else if (source != null && await source.exists()) {
      if (source.path != dest.path) {
        await dest.writeAsBytes(await source.readAsBytes(), flush: true);
      }
      snapshot = dest;
    } else if (line.snapshotPath != null &&
        await File(line.snapshotPath!).exists()) {
      // 原路径已失效时，继续使用上次成功读取的副本。
      snapshot = File(line.snapshotPath!);
    } else {
      throw ResourceLineException('找不到本地 JSON 文件');
    }

    final catalog = decodeCatalog(await _readTextFile(snapshot));
    if (catalog.sites.isEmpty) {
      throw ResourceLineException('JSON 中没有可用站源（isUsing 需为 1）');
    }

    var location = sourcePath;
    if (location.isEmpty) location = snapshot.path;
    return line.copyWith(location: location, snapshotPath: snapshot.path);
  }

  static Future<List<Site>> readSites(CustomResourceLine line) async {
    return (await readCatalog(line)).sites;
  }

  static Future<SiteCatalog> readCatalog(CustomResourceLine line) async {
    if (line.kind == CustomLineKind.remote) {
      if (!isHttpUrl(line.location)) {
        throw ResourceLineException('线路地址需为 http 或 https');
      }
      try {
        final response = await Http().get(path: line.location.trim());
        final catalog = decodeCatalog(response.data);
        if (catalog.sites.isEmpty) {
          throw ResourceLineException('线路中没有可用站源');
        }
        return catalog;
      } on ResourceLineException {
        rethrow;
      } catch (_) {
        throw ResourceLineException('线路拉取失败，请检查地址或网络');
      }
    }

    final catalog = decodeCatalog(await _readLocalText(line));
    if (catalog.sites.isEmpty) {
      throw ResourceLineException('JSON 中没有可用站源（isUsing 需为 1）');
    }
    return catalog;
  }

  /// 解析站源 JSON。支持 `{ "sites": [...] }`，也支持直接的站源数组。
  static List<Site> decodeSites(dynamic data) => decodeCatalog(data).sites;

  /// 解析站源 JSON。支持 `{ "sites": [...], "wallpaper": "https://..." }`。
  ///
  /// 某一条站源解析失败、声明了更高的 schema，或不认识的线路模式时跳过该条。
  /// 整份文件的 schema 高于当前客户端时直接拒绝。
  static SiteCatalog decodeCatalog(dynamic data) {
    try {
      if (data is String) {
        var text = data.trim();
        if (text.startsWith('\uFEFF')) text = text.substring(1);
        data = jsonDecode(text);
      }
      if (data is List) {
        data = <String, dynamic>{'sites': data};
      }
      if (data is! Map) {
        throw ResourceLineException('站源 JSON 格式不正确');
      }
      final schema = data['schema'];
      if (schema is num && schema.toInt() > supportedSchema) {
        throw ResourceLineException('这条线路需要更新 App 后才能读取');
      }
      final wallpaperRaw = data['wallpaper'] ?? data['wallpaperUrl'] ?? '';
      final wallpaperUrl = wallpaperRaw.toString().trim();
      final rawSites = data['sites'];
      if (rawSites == null) {
        return SiteCatalog(sites: const [], wallpaperUrl: wallpaperUrl);
      }
      if (rawSites is! List) {
        throw ResourceLineException('站源 JSON 格式不正确');
      }

      final sites = <Site>[];
      var skipped = 0;
      for (final item in rawSites) {
        if (item is! Map) {
          skipped++;
          continue;
        }
        final map = Map<String, dynamic>.from(item);
        final siteSchema = map['schema'];
        if (siteSchema is num && siteSchema.toInt() > supportedSchema) {
          skipped++;
          continue;
        }
        if (!_playlistModeSupported(map)) {
          skipped++;
          continue;
        }
        try {
          final site = Site.fromJson(map);
          if (site.isUsing != 1) continue;
          sites.add(site);
        } catch (_) {
          skipped++;
        }
      }
      if (rawSites.isNotEmpty && sites.isEmpty && skipped == rawSites.length) {
        throw ResourceLineException('站源 JSON 无法解析');
      }
      return SiteCatalog(sites: sites, wallpaperUrl: wallpaperUrl);
    } on ResourceLineException {
      rethrow;
    } catch (_) {
      throw ResourceLineException('站源 JSON 无法解析');
    }
  }

  static bool _playlistModeSupported(Map<String, dynamic> map) {
    final css = map['css'];
    if (css is! Map) return true;
    final playlist = css['playlist'];
    if (playlist is! Map) return true;
    final mode = playlist['mode']?.toString() ?? '';
    return PlaylistMode.values.any((item) => item.name == mode);
  }

  static Future<void> _saveAll(List<CustomResourceLine> lines) {
    _lines = List.of(lines);
    return _persist();
  }

  static List<CustomResourceLine> _readLegacyPrefs() {
    final raw = DB().get<List<String>>(CacheKeys.customResourceLines) ?? [];
    return _linesFromJsonList(
      raw.map((item) {
        try {
          return jsonDecode(item);
        } catch (_) {
          return null;
        }
      }),
    );
  }

  static List<CustomResourceLine> _decodeLineFile(String raw) {
    if (raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return _linesFromJsonList(decoded);
      if (decoded is Map && decoded['lines'] is List) {
        return _linesFromJsonList(decoded['lines'] as List);
      }
    } catch (_) {}
    return const [];
  }

  static List<CustomResourceLine> _linesFromJsonList(Iterable<dynamic> raw) {
    final lines = <CustomResourceLine>[];
    for (final item in raw) {
      try {
        if (item is! Map) continue;
        final line = CustomResourceLine.fromJson(
          Map<String, dynamic>.from(item),
        );
        if (line.id.isEmpty || line.name.trim().isEmpty) continue;
        lines.add(line);
      } catch (_) {}
    }
    return lines;
  }

  static Future<void> _persist() {
    final store = _store;
    final encoded = jsonEncode(_lines.map((line) => line.toJson()).toList());
    if (store == null) return Future<void>.value();
    final result = _tail.then((_) => store.write(encoded));
    _tail = result.then((_) {}, onError: (_, _) {});
    return result;
  }

  static String normalizeFilePath(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return '';
    if (value.startsWith('file://')) {
      return Uri.parse(value).toFilePath();
    }
    return value;
  }

  static Future<String> _readLocalText(CustomResourceLine line) async {
    final candidates = <String>[
      normalizeFilePath(line.location),
      line.snapshotPath ?? '',
    ];
    for (final path in candidates) {
      if (path.isEmpty) continue;
      final file = File(path);
      if (await file.exists()) return _readTextFile(file);
    }
    throw ResourceLineException('找不到本地 JSON 文件');
  }

  static Future<String> _readTextFile(File file) async {
    var text = await file.readAsString();
    if (text.startsWith('\uFEFF')) text = text.substring(1);
    return text;
  }

  static String _safeId(String id) =>
      id.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
}
