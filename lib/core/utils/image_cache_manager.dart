import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:vee/core/utils/app_storage.dart';
import 'package:vee/core/utils/encrypted_cover.dart';
import 'package:vee/core/utils/http.dart';
import 'package:vee/core/utils/vee.dart';

class ImageCacheManager {
  static final ImageCacheManager _instance = ImageCacheManager._internal();
  factory ImageCacheManager() => _instance;
  ImageCacheManager._internal();

  String _fileName(String url) => '${md5.convert(utf8.encode(url))}.dat';

  Future<String> _pathFor(String siteKey, String url) async {
    final dir = await AppStorage.imageCacheDir(siteKey);
    return '${dir.path}/${_fileName(url)}';
  }

  Future<bool> isImageCached(String siteKey, String url) async {
    return File(await _pathFor(siteKey, url)).exists();
  }

  Future<String> saveBytesImageToCache(
    String siteKey,
    String url,
    Uint8List imageData,
  ) async {
    final filePath = await _pathFor(siteKey, url);
    await File(filePath).writeAsBytes(imageData);
    return filePath;
  }

  Future<String> saveStringImageToCache(
    String siteKey,
    String url,
    String vodPic,
  ) async {
    final filePath = await _pathFor(siteKey, url);
    await File(filePath).writeAsString(vodPic);
    return filePath;
  }

  Future<String> getCachedImagePath(String siteKey, String url) async {
    final filePath = await _pathFor(siteKey, url);
    if (await File(filePath).exists()) return filePath;
    return '';
  }

  /// 下载网络封面并缓存；失败返回空字符串
  Future<String> cacheNetworkImage({
    required String siteKey,
    required String url,
    Map<String, dynamic>? headers,
  }) async {
    if (url.isEmpty || url.startsWith('file:')) return '';
    final existing = await getCachedImagePath(siteKey, url);
    if (existing.isNotEmpty) return existing;
    if (isEncryptedCover(url)) {
      final bytes = await loadEncryptedCoverBytes(url);
      if (bytes == null || bytes.isEmpty) return '';
      return saveBytesImageToCache(siteKey, url, bytes);
    }
    try {
      final resp = await Http().createDio().get<List<int>>(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          headers: {'user-agent': Vee.getRandomUA(), ...?headers},
          receiveTimeout: const Duration(seconds: 20),
        ),
      );
      final bytes = resp.data;
      if (bytes == null || bytes.isEmpty) return '';
      return await saveBytesImageToCache(
        siteKey,
        url,
        Uint8List.fromList(bytes),
      );
    } catch (_) {
      return '';
    }
  }

  Future<void> deleteCachedFile(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  Future<void> clearAllCache() async {
    final dir = await AppStorage.imageCacheDir();
    if (await dir.exists()) {
      await dir.delete(recursive: true);
      await dir.create(recursive: true);
    }
  }

  Future<void> clearExpiredCache({
    Duration maxAge = const Duration(days: 7),
  }) async {
    final directory = await AppStorage.imageCacheDir();
    if (!await directory.exists()) return;
    final now = DateTime.now();
    await for (final entity in directory.list(recursive: true)) {
      if (entity is! File) continue;
      final modified = (await entity.stat()).modified;
      if (now.difference(modified) > maxAge) {
        try {
          await entity.delete();
        } catch (_) {}
      }
    }
  }

  Future<double> getCacheSize() async {
    final directory = await AppStorage.imageCacheDir();
    var totalSize = 0;
    if (await directory.exists()) {
      await for (final entity in directory.list(recursive: true)) {
        if (entity is File) {
          totalSize += (await entity.stat()).size;
        }
      }
    }
    return totalSize / (1024 * 1024);
  }
}
