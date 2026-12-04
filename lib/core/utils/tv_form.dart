import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/themes/theme.dart';
import 'package:vee/core/utils/db.dart';

enum UiMode {
  auto('自动'),
  tv('电视'),
  phone('手机');

  const UiMode(this.label);

  final String label;

  static UiMode fromStorage(String? raw) =>
      UiMode.values.where((mode) => mode.name == raw).firstOrNull ?? UiMode.auto;
}

/// 当前是否在用电视壳。播放器据此不去改横竖屏、不开画中画。
abstract final class TvForm {
  static final active = ValueNotifier<bool>(false);

  static UiMode get mode => UiMode.fromStorage(DB().get<String>(CacheKeys.uiMode));

  static Future<void> setMode(UiMode mode) =>
      DB().save<String>(CacheKeys.uiMode, mode.name);
}

/// 电视壳入口。优先级：`--dart-define=VEE_UI=tv|phone` > 设置里的界面模式 >
/// 自动检测（Android TV 的 `UI_MODE_TYPE_TELEVISION`、无触屏、投影品牌）。
Future<bool> shouldUseTvUi() async {
  const forced = String.fromEnvironment('VEE_UI');
  if (forced == 'tv') return true;
  if (forced == 'phone') return false;
  switch (TvForm.mode) {
    case UiMode.tv:
      return true;
    case UiMode.phone:
      return false;
    case UiMode.auto:
      return isTelevisionDevice();
  }
}

Future<bool> isTelevisionDevice() async {
  if (!Platform.isAndroid) return false;
  try {
    final television = await const MethodChannel(
      'com.zero.vee/form',
    ).invokeMethod<bool>('isTelevision');
    return television ?? false;
  } catch (_) {
    return false;
  }
}

/// 切换界面模式，根组件跟着 [TvForm.active] 换壳。离开电视壳时放开横屏锁，
/// 恢复手机端的系统栏。
Future<void> applyUiMode(UiMode mode) async {
  await TvForm.setMode(mode);
  final television = await shouldUseTvUi();
  if (!television) {
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
    ]);
    VeeTheme.syncSystemUi(
      mode: SystemUiMode.edgeToEdge,
      brightness: WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
  }
  TvForm.active.value = television;
}

Future<void> lockTvChrome() async {
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.immersiveSticky,
    overlays: const [],
  );
}
