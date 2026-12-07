import 'package:local_auth/local_auth.dart';

/// 设备锁屏认证（指纹 / Face ID 优先；可用锁屏密码/图案兜底）
class DeviceAuth {
  DeviceAuth._();

  static final LocalAuthentication _auth = LocalAuthentication();

  static Future<bool> isSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  /// 验证通过返回 true；取消或失败返回 false。
  /// [biometricOnly] 为 false 时：有生物识别优先用，否则/备用为锁屏密码。
  static Future<bool> authenticate({
    String reason = '请验证身份后继续',
    bool biometricOnly = false,
  }) async {
    try {
      final supported = await _auth.isDeviceSupported();
      if (!supported) return false;

      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: biometricOnly,
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException {
      return false;
    } catch (_) {
      return false;
    }
  }
}
