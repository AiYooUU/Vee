import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// 应用外部存储根目录（与图片缓存同级，文件管理器可见）
/// Android: `…/Android/data/<package>/files`
class AppStorage {
  AppStorage._();

  static Directory? _root;

  static Future<Directory> root() async {
    if (_root != null) return _root!;
    _root =
        await getExternalStorageDirectory() ??
        await getApplicationDocumentsDirectory();
    return _root!;
  }

  static Future<Directory> imageCacheDir([String siteKey = '']) async {
    final base = await root();
    final dir = siteKey.isEmpty
        ? Directory('${base.path}/image_cache')
        : Directory('${base.path}/image_cache/$siteKey');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<Directory> videoDownloadDir({
    String? siteKey,
    String? vodId,
    String? episodeName,
  }) async {
    final base = await root();
    var path = '${base.path}/video_downloads';
    if (siteKey != null && vodId != null) {
      path = '$path/${siteKey}_$vodId';
      if (episodeName != null && episodeName.isNotEmpty) {
        path = '$path/${_safe(episodeName)}';
      }
    }
    final dir = Directory(path);
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// 下载内容总大小（MB），不含图片/切片缓存
  static Future<double> videoDownloadsSizeMb() async {
    final base = await root();
    final dir = Directory('${base.path}/video_downloads');
    if (!await dir.exists()) return 0;
    var totalSize = 0;
    await for (final entity in dir.list(recursive: true)) {
      if (entity is File) {
        try {
          totalSize += (await entity.stat()).size;
        } catch (_) {}
      }
    }
    return totalSize / (1024 * 1024);
  }

  static String _safe(String name) =>
      name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
}
