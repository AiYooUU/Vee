import 'package:vee/core/utils/app_storage.dart';
import 'package:vee/core/utils/image_cache_manager.dart';
import 'package:vee/core/utils/m3u8_cache_manager.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'user_provider.g.dart';

// 1. 获取版本号
@riverpod
Future<String> appVersion(Ref ref) async {
  final packageInfo = await PackageInfo.fromPlatform();
  return packageInfo.version;
}

// 2. 获取缓存大小（图片缓存 + 切片缓存 + 下载内容）
@riverpod
Future<double> cacheSize(Ref ref) async {
  final imageSize = await ImageCacheManager().getCacheSize();
  final videoSize = await M3u8CacheManager().getCacheSize();
  final downloadSize = await AppStorage.videoDownloadsSizeMb();
  return double.parse(
    ((imageSize + videoSize + downloadSize) / 1024).toStringAsFixed(2),
  );
}

// 3. 清理缓存（不含用户下载，下载请在下载管理中删除）
@riverpod
Future<void> clearAllCache(Ref ref) async {
  await M3u8CacheManager().clearAllCache();
  await ImageCacheManager().clearAllCache();
}
