import 'dart:convert';
import 'dart:math';
import 'package:vee/core/config/app_config.dart';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/constants/const.dart';
import 'package:vee/core/models/app_update.dart';
import 'package:vee/core/models/favorite.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/site_catalog.dart';
import 'package:vee/core/models/notice.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/utils/db.dart';
import 'package:vee/core/utils/http.dart';
import 'package:vee/core/utils/resource_lines.dart';
import 'package:vee/core/utils/site_catalog_store.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// 工具类
class Vee {
  Vee._();

  /// 加载当前资源线路的站源列表：远程地址拉取，或读取本地 JSON。
  static Future<List<Site>> loadSelectedLineSites() async {
    return (await loadSelectedLineCatalog()).sites;
  }

  /// 加载当前线路完整目录（站源 + 可选 wallpaper）。
  static Future<SiteCatalog> loadSelectedLineCatalog() {
    return ResourceLines.readSelectedCatalog(
      DB().get<String>(CacheKeys.resourceLine),
    );
  }

  /// 是否已选中一条可用线路。
  static bool get hasSelectedLine {
    final key = DB().get<String>(CacheKeys.resourceLine);
    return ResourceLines.isCustom(key) && ResourceLines.findByKey(key!) != null;
  }

  /// 缓存站源列表。正文写在应用支持目录，不再放进 SharedPreferences。
  /// [wallpaperUrl] 非 null 时写入线路默认背景（通常来自线路 JSON）。
  static Future<void> saveSites(
    String key,
    List<Site> sites, {
    String? wallpaperUrl,
  }) {
    return SiteCatalogStore.instance.save(sites, wallpaperUrl: wallpaperUrl);
  }

  static List<Site> cachedSites() => SiteCatalogStore.instance.read();

  /// 当前缓存线路的默认背景图。
  static String catalogWallpaperUrl() =>
      SiteCatalogStore.instance.wallpaperUrl;

  /// 检查通知（远程 JSON）；未配置地址时不弹。
  static Future<Notice> checkNotice() async {
    if (AppConfig.noticeUrl.isEmpty) return _emptyNotice();
    try {
      final response = await Http().get(path: AppConfig.noticeUrl);
      dynamic data = response.data;
      if (data is String) {
        data = jsonDecode(data);
      }
      if (data is! Map) {
        return _emptyNotice();
      }
      return Notice.fromJson(Map<String, dynamic>.from(data));
    } catch (e) {
      return _emptyNotice();
    }
  }

  static Notice _emptyNotice() => Notice(
    shouldNotice: false,
    needUnlock: false,
    noticeTitle: '',
    noticeContent: '',
    buttonCount: 1,
  );

  /// 当前通知是否已被用户「确认」过（内容变更后会重新弹出）
  static bool isNoticeDismissed(Notice notice) {
    if (notice.fingerprint.trim().isEmpty) return false;
    final saved = DB().get<String>(CacheKeys.noticeDismissedFingerprint) ?? '';
    return saved == notice.fingerprint;
  }

  /// 标记通知已确认，下次不再弹出
  static Future<void> dismissNotice(Notice notice) async {
    await DB().save(CacheKeys.noticeDismissedFingerprint, notice.fingerprint);
  }

  /// 检查App版本信息；未配置地址时不检查。
  static Future<AppUpdate?> checkAppVersion() async {
    if (AppConfig.appUpdateUrl.isEmpty) return null;
    try {
      // 从服务端获取版本信息并对比版本，服务端为新版本则返回版本信息，否则返回空
      final response = await Http().get(path: AppConfig.appUpdateUrl);

      dynamic data = response.data;
      if (data is String) {
        data = jsonDecode(data);
      }

      // 服务端版本
      final version = AppUpdate.fromJson(data);
      // 当前App版本
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;
      // 如果任一版本为空则返回空
      if (version.latestVersion.isEmpty || currentVersion.isEmpty) {
        return null;
      } else {
        return _compareVersions(version.latestVersion, currentVersion) > 0
            ? version
            : null;
      }
    } catch (e) {
      return null;
    }
  }

  /// 解码站源 JSON 里的地址（base64；兼容旧的 `url|…` 截断，只取 `|` 前第一段）。
  static String decodeSiteUrl(String? encodeUrl) {
    if (encodeUrl == null || encodeUrl.isEmpty) return "";
    return utf8.decode(base64.decode(encodeUrl.split('|').first));
  }

  /// 把明文地址编回站源 JSON 用的 base64（只保留第一段）。
  static String encodeSiteUrl(String url) {
    final value = url.trim();
    if (value.isEmpty) return '';
    return base64.encode(utf8.encode(value));
  }

  /// 获取随机的User-Agent
  static String getRandomUA() {
    final random = Random();
    return Const.userAgentsList[random.nextInt(Const.userAgentsList.length)];
  }

  /// 格式化视频时间显示
  /// [duration]
  static String formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return hours != '00' ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }

  /// 系统时间格式化
  /// [time] 系统时间
  static String formatTime(DateTime time) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return '${twoDigits(time.hour)}:${twoDigits(time.minute)}';
  }

  /// 添加收藏
  static void addToFavorites(Site site, Video video) {
    final favorite = Favorite(
      site: site,
      video: video,
      updateTime: DateTime.now(),
    );
    final key = '${site.key}_${video.vodId}';

    DB().save(key, jsonEncode(favorite.toJson()));

    final favorites = DB().get<List<String>>(CacheKeys.favorites) ?? [];
    if (!favorites.contains(key)) {
      favorites.insert(0, key);
      DB().save(CacheKeys.favorites, favorites);
    }
  }

  // ------------------------------------------------private-------------------------------------------
  /// 比较两个版本号
  /// [latestVersion] 最新版本
  /// [currentVersion] 当前版本
  /// 返回值: 1 表示最新版本更大，-1 表示当前版本更大，0 表示版本相等
  static int _compareVersions(String latestVersion, String currentVersion) {
    List<String> latestParts = latestVersion.split('.');
    List<String> currentParts = currentVersion.split('.');

    int minLength = latestParts.length < currentParts.length
        ? latestParts.length
        : currentParts.length;

    // 逐个比较各部分版本号
    for (int i = 0; i < minLength; i++) {
      int latestNum = int.parse(latestParts[i]);
      int currentNum = int.parse(currentParts[i]);

      if (latestNum > currentNum) {
        return 1;
      } else if (latestNum < currentNum) {
        return -1;
      }
    }

    // 如果前面部分都相等，长度更长的版本更新
    if (latestParts.length > currentParts.length) {
      return 1;
    } else if (latestParts.length < currentParts.length) {
      return -1;
    }

    // 版本完全相等
    return 0;
  }
}
