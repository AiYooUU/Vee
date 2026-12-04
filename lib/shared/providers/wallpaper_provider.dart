import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/utils/tv_form.dart';
import 'package:vee/features/app/providers/app_state_provider.dart';
import 'package:vee/features/user/providers/user_settings_provider.dart';

/// 生效中的移动端背景图 URL。
///
/// 优先级：用户自定义 > 线路 JSON `wallpaper` > 空（不显示）。
/// 图片加载失败由 [AppWallpaper] 自行回退为无图。
final effectiveWallpaperUrlProvider = Provider<String>((ref) {
  if (TvForm.active.value) return '';

  final custom =
      (ref.watch(userSettingsProvider).value?.wallpaperUrl ?? '').trim();
  if (custom.isNotEmpty) return custom;

  final catalog =
      (ref.watch(appStateProvider).value?.catalogWallpaperUrl ?? '').trim();
  if (catalog.isNotEmpty) return catalog;

  return '';
});
