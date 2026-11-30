import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/utils/db.dart';

/// 按「站源 + 视频 ID」持久化「跳过片头」时长。
class IntroSkipStore {
  IntroSkipStore._();

  static String _key(String siteKey, String videoId) =>
      '${CacheKeys.introSkipPrefix}${siteKey}_$videoId';

  static Duration? get(String siteKey, String videoId) {
    if (videoId.isEmpty) return null;
    final ms = DB().get<int>(_key(siteKey, videoId));
    if (ms == null || ms <= 0) return null;
    return Duration(milliseconds: ms);
  }

  static Future<void> set(
    String siteKey,
    String videoId,
    Duration duration,
  ) async {
    if (videoId.isEmpty) return;
    if (duration <= Duration.zero) {
      await clear(siteKey, videoId);
      return;
    }
    await DB().save<int>(_key(siteKey, videoId), duration.inMilliseconds);
  }

  static Future<void> clear(String siteKey, String videoId) {
    if (videoId.isEmpty) return Future.value();
    return DB().remove(_key(siteKey, videoId));
  }

  /// 解析 `mm:ss` / `hh:mm:ss`；非法返回 null。
  static Duration? parseTimestamp(String input) {
    final raw = input.trim();
    if (raw.isEmpty) return null;
    final parts = raw.split(':');
    int? h;
    int? m;
    int? s;
    if (parts.length == 2) {
      m = int.tryParse(parts[0]);
      s = int.tryParse(parts[1]);
      h = 0;
    } else if (parts.length == 3) {
      h = int.tryParse(parts[0]);
      m = int.tryParse(parts[1]);
      s = int.tryParse(parts[2]);
    } else {
      return null;
    }
    if (h == null || m == null || s == null) return null;
    if (h < 0 || m < 0 || m >= 60 || s < 0 || s >= 60) return null;
    return Duration(hours: h, minutes: m, seconds: s);
  }

  /// 续播 / 片头：有明确进度且已过片头用进度；否则用片头。
  static Duration resolveStart({Duration? pending, Duration? intro}) {
    final skip = intro ?? Duration.zero;
    if (pending != null && pending > Duration.zero) {
      return pending >= skip ? pending : skip;
    }
    return skip;
  }
}
