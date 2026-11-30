import 'dart:io';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/video.dart';
import 'package:path_provider/path_provider.dart';

class M3u8CacheManager {
  static final M3u8CacheManager _instance = M3u8CacheManager._internal();
  factory M3u8CacheManager() => _instance;
  M3u8CacheManager._internal();

  // 缓存目录路径
  String? _rootPath;

  // m3u8文件缓存路径
  String? _m3u8CachePath;

  /// 初始化根目录
  Future<void> init() async {
    if (_rootPath != null) return;

    final directory =
        await getExternalStorageDirectory() ??
        await getApplicationDocumentsDirectory();

    final cacheDir = Directory('${directory.path}/video_cache');

    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
    // 根目录
    _rootPath = cacheDir.path;
  }

  /// 获取根目录
  Future<String> getRootPath() async {
    await init();
    return _rootPath!;
  }

  /// 带签名 KEY（auth_key 等）的 playlist 只能短时复用，过期后 crypt.key 会 403。
  static const signedKeyTtl = Duration(minutes: 8);
  static const plainTtl = Duration(hours: 12);

  /// 获取index.m3u8缓存路径
  ///  如果已经存在且未过期则直接返回本地缓存路径
  ///  如果不存在 / 签名 KEY 已过期则返回空（调用方会重新拉 playlist）
  /// [video] 视频单位
  /// [videoUrl] 原始播放地址
  Future<String> getM3u8CachePath(Video video, PlayUrl videoUrl) async {
    await init();

    _m3u8CachePath = '$_rootPath/${video.vodName}(${video.vodId})';

    final path = _getM3u8CacheName(videoUrl.name);
    final file = File(path);

    if (!await file.exists()) return '';

    try {
      final stat = await file.stat();
      final age = DateTime.now().difference(stat.modified);
      final text = await _readHead(file, 8192);
      // 相对 KEY（enc.key）在本地播放时会去缓存目录找文件，这份缓存不能用。
      if (_hasRelativeKey(text)) {
        await file.delete();
        return '';
      }
      final ttl = _hasSignedKey(text) ? signedKeyTtl : plainTtl;
      if (age > ttl) {
        await file.delete();
        return '';
      }
      return path;
    } catch (_) {
      try {
        await file.delete();
      } catch (_) {}
      return '';
    }
  }

  /// 播放 403 / crypt.key 失败时删掉该集本地 m3u8，强制下次重拉。
  Future<void> invalidate(Video video, PlayUrl videoUrl) async {
    await init();
    _m3u8CachePath = '$_rootPath/${video.vodName}(${video.vodId})';
    final file = File(_getM3u8CacheName(videoUrl.name));
    if (await file.exists()) {
      try {
        await file.delete();
      } catch (_) {}
    }
  }

  static final RegExp _keyUriRe = RegExp(r'#EXT-X-KEY[^\n]*URI="([^"]+)"');

  /// playlist 里还有没写成 http(s) 的 AES KEY。
  static bool _hasRelativeKey(String content) {
    for (final match in _keyUriRe.allMatches(content)) {
      final uri = match.group(1) ?? '';
      if (uri.isEmpty) continue;
      if (uri.startsWith('http://') || uri.startsWith('https://')) continue;
      return true;
    }
    return false;
  }

  static bool _hasSignedKey(String content) {
    if (!content.contains('#EXT-X-KEY')) return false;
    final lower = content.toLowerCase();
    return lower.contains('auth_key=') ||
        lower.contains('crypt.key') ||
        lower.contains('token=') ||
        lower.contains('expires=') ||
        lower.contains('signature=');
  }

  static Future<String> _readHead(File file, int maxBytes) async {
    final raf = await file.open();
    try {
      final length = await raf.length();
      final n = length < maxBytes ? length : maxBytes;
      final bytes = await raf.read(n);
      return String.fromCharCodes(bytes);
    } finally {
      await raf.close();
    }
  }

  /// 获取m3u8缓存完整路径
  /// [name] 播放地址名称
  String _getM3u8CacheName(String name) {
    return '$_m3u8CachePath/$name.m3u8';
  }

  /// 获取key存储路径
  /// [video] 视频单位
  /// [videoUrl] 原始播放地址
  Future<String> getM3u8KeySavePath(Video video, PlayUrl videoUrl) async {
    await init();

    _m3u8CachePath = '$_rootPath/${video.vodId}';

    final dir = Directory('$_m3u8CachePath/key');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    return dir.path;
  }

  /// 获取片段保存目录
  /// [video] 视频单位
  /// [videoUrl] 原始播放地址
  Future<String> getSegmentDir(Video video, PlayUrl videoUrl) async {
    await init();

    _m3u8CachePath = '$_rootPath/${video.vodName}(${video.vodId})';

    final dir = Directory('$_m3u8CachePath/${videoUrl.name}');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    return dir.path;
  }

  /// 获取片段保存目录
  /// [video] 视频单位
  /// [videoUrl] 原始播放地址
  Future<String> getSegmentRootDir() async {
    await init();

    final dir = Directory('$_rootPath/segments');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    return dir.path;
  }

  /// 获取某个片段的完整路径
  /// [segmentDir] 片段保存目录
  /// [segmentName] 片段名称
  String getSegmentFilePath(String segmentDir, String segmentName) {
    return '$segmentDir/$segmentName';
  }

  /// 保存出力过切片广告后的ts片段信息到本地缓存
  /// [video] 视频单位
  /// [videoUrl] 原始播放地址
  /// [content] m3u8内容
  Future<String> saveM3u8File(
    Video video,
    PlayUrl videoUrl,
    String content,
  ) async {
    await init();

    final saveDir = Directory('$_rootPath/${video.vodName}(${video.vodId})');

    if (!await saveDir.exists()) {
      await saveDir.create(recursive: true);
    }

    _m3u8CachePath = saveDir.path;

    final savePath = _getM3u8CacheName(videoUrl.name);

    final file = File(savePath);

    await file.writeAsString(content);

    return savePath;
  }

  /// 清理所有缓存
  Future<void> clearAllCache() async {
    await init();

    final cacheDir = Directory(_rootPath!);

    if (await cacheDir.exists()) {
      await cacheDir.delete(recursive: true);
      await cacheDir.create(recursive: true);
    }
  }

  /// 获取缓存大小（mb）
  Future<double> getCacheSize() async {
    await init();

    final directory = Directory(_rootPath!);

    int totalSize = 0;

    if (await directory.exists()) {
      final stream = directory.list(recursive: true);

      await for (final entity in stream) {
        if (entity is File) {
          try {
            final stat = await entity.stat();
            totalSize += stat.size;
          } catch (e) {
            totalSize += 0;
          }
        }
      }
    }

    return totalSize / (1024 * 1024);
  }
}
