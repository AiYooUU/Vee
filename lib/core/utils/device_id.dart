import 'dart:math';
import 'package:android_id/android_id.dart';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/utils/db.dart';

/// 同步主键。服务端要求 8 到 64 位小写字母、数字或连字符。
class DeviceId {
  DeviceId._();

  /// Android 8 以前部分机型会返回同一个 ANDROID_ID，服务端拒绝把它当主键。
  static const _brokenAndroidId = '9774d56d682e549c';
  static final _pattern = RegExp(r'^[a-z0-9-]{8,64}$');

  static Future<String> current() async {
    final platformId = _normalize(await const AndroidId().getId());
    if (platformId != null) {
      await DB().save(CacheKeys.deviceId, platformId);
      return platformId;
    }

    final saved = _normalize(DB().get<String>(CacheKeys.deviceId));
    if (saved != null) return saved;

    final created = _randomId();
    await DB().save(CacheKeys.deviceId, created);
    return created;
  }

  static String? _normalize(String? raw) {
    final id = (raw ?? '').trim().toLowerCase();
    if (id.isEmpty || id == _brokenAndroidId || !_pattern.hasMatch(id)) {
      return null;
    }
    return id;
  }

  static String _randomId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}
