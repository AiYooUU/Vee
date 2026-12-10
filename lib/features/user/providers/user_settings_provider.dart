import 'dart:async';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/enums/danmaku_area.dart';
import 'package:vee/core/enums/danmaku_speed.dart';
import 'package:vee/core/enums/video_decode_mode.dart';
import 'package:vee/core/utils/better_native_player_config.dart';
import 'package:vee/core/utils/db.dart';
import 'package:vee/core/utils/resource_lines.dart';
import 'package:vee/features/user/models/user_settings_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'user_settings_provider.g.dart';

int normalizeDanmakuFontSizeMin(int value) => value.clamp(8, 19);

int normalizeDanmakuFontSize(int size, int min) {
  final lo = normalizeDanmakuFontSizeMin(min);
  return size.clamp(lo, 20);
}

// keepAlive：门禁确认会在 await 后写线路；仅 ref.read 时 autoDispose 会拆掉 notifier。
@Riverpod(keepAlive: true)
class UserSettings extends _$UserSettings {
  @override
  Future<UserSettingsState> build() async {
    try {
      final useHistory = DB().get<bool>(CacheKeys.useHistory) ?? true;
      final useImageResult = DB().get<bool>(CacheKeys.useImageResult) ?? true;
      final skipAd = DB().get<bool>(CacheKeys.skipAd) ?? true;
      final autoPlay = DB().get<bool>(CacheKeys.autoPlay) ?? true;
      final picInPic = DB().get<bool>(CacheKeys.picInPic) ?? true;
      final homeWaterfall = DB().get<bool>(CacheKeys.homeWaterfall) ?? false;
      final decodeMode = VideoDecodeMode.fromStorage(
        DB().get<String>(CacheKeys.videoDecodeMode),
      );
      final storedLine = DB().get<String>(CacheKeys.resourceLine);
      final resourceLine = ResourceLines.normalizeKey(storedLine);
      if (resourceLine != storedLine && storedLine != null) {
        unawaited(DB().save<String>(CacheKeys.resourceLine, resourceLine));
      }
      final danmakuEnabled = DB().get<bool>(CacheKeys.danmakuEnabled) ?? false;
      final danmakuApiUrl = DB().get<String>(CacheKeys.danmakuApiUrl) ?? '';
      final danmakuArea = DanmakuArea.fromStorage(
        DB().get<String>(CacheKeys.danmakuArea),
      );
      final danmakuSpeed = DanmakuSpeed.fromStorage(
        DB().get<String>(CacheKeys.danmakuSpeed),
      );
      final danmakuFontSizeMin = normalizeDanmakuFontSizeMin(
        DB().get<int>(CacheKeys.danmakuFontSizeMin) ?? 10,
      );
      final danmakuFontSize = normalizeDanmakuFontSize(
        DB().get<int>(CacheKeys.danmakuFontSize) ?? 14,
        danmakuFontSizeMin,
      );
      final protectPrivateLists =
          DB().get<bool>(CacheKeys.protectPrivateLists) ?? false;
      final wallpaperUrl = DB().get<String>(CacheKeys.wallpaperUrl) ?? '';

      return UserSettingsState(
        useHistory: useHistory,
        useImageResult: useImageResult,
        skipAd: skipAd,
        autoPlay: autoPlay,
        picInPic: picInPic,
        homeWaterfall: homeWaterfall,
        decodeMode: decodeMode,
        resourceLine: resourceLine,
        danmakuEnabled: danmakuEnabled,
        danmakuApiUrl: danmakuApiUrl,
        danmakuArea: danmakuArea,
        danmakuSpeed: danmakuSpeed,
        danmakuFontSize: danmakuFontSize,
        danmakuFontSizeMin: danmakuFontSizeMin,
        protectPrivateLists: protectPrivateLists,
        wallpaperUrl: wallpaperUrl,
      );
    } catch (e) {
      return const UserSettingsState();
    }
  }

  void toggleHistory() {
    final newValue = !(state.value?.useHistory ?? true);
    state = AsyncValue.data(state.value!.copyWith(useHistory: newValue));
    DB().save<bool>(CacheKeys.useHistory, newValue);
  }

  void toggleSearchResultMode() {
    final newValue = !(state.value?.useImageResult ?? false);
    setSearchResultMode(newValue);
  }

  void setSearchResultMode(bool useImageResult) {
    state = AsyncValue.data(
      state.value!.copyWith(useImageResult: useImageResult),
    );
    DB().save<bool>(CacheKeys.useImageResult, useImageResult);
  }

  void toggleAutoPlay() {
    final newValue = !(state.value?.autoPlay ?? false);
    state = AsyncValue.data(state.value!.copyWith(autoPlay: newValue));
    DB().save<bool>(CacheKeys.autoPlay, newValue);
  }

  void toggleSkipAD() {
    setSkipAd(!(state.value?.skipAd ?? false));
  }

  void setSkipAd(bool skipAd) {
    state = AsyncValue.data(state.value!.copyWith(skipAd: skipAd));
    DB().save<bool>(CacheKeys.skipAd, skipAd);
  }

  void togglePicInPic() {
    final newValue = !(state.value?.picInPic ?? true);
    state = AsyncValue.data(state.value!.copyWith(picInPic: newValue));
    DB().save<bool>(CacheKeys.picInPic, newValue);
  }

  void setHomeWaterfall(bool enabled) {
    state = AsyncValue.data(state.value!.copyWith(homeWaterfall: enabled));
    DB().save<bool>(CacheKeys.homeWaterfall, enabled);
  }

  void setDecodeMode(VideoDecodeMode mode) {
    state = AsyncValue.data(state.value!.copyWith(decodeMode: mode));
    DB().save<String>(CacheKeys.videoDecodeMode, mode.name);
    BetterNativePlayerConfig.applyDecodeMode(mode);
  }

  /// 设置资源线路：已保存的 `custom:<id>`，空串表示未选择。
  void setResourceLine(String key) {
    final safe = ResourceLines.normalizeKey(key);
    state = AsyncValue.data(state.value!.copyWith(resourceLine: safe));
    DB().save<String>(CacheKeys.resourceLine, safe);
  }

  /// 弹幕总开关
  void setDanmakuEnabled(bool enabled) {
    state = AsyncValue.data(state.value!.copyWith(danmakuEnabled: enabled));
    DB().save<bool>(CacheKeys.danmakuEnabled, enabled);
  }

  /// 弹幕 API 根地址
  void setDanmakuApiUrl(String url) {
    final trimmed = url.trim();
    state = AsyncValue.data(state.value!.copyWith(danmakuApiUrl: trimmed));
    DB().save<String>(CacheKeys.danmakuApiUrl, trimmed);
  }

  /// 弹幕显示区域
  void setDanmakuArea(DanmakuArea area) {
    state = AsyncValue.data(state.value!.copyWith(danmakuArea: area));
    DB().save<String>(CacheKeys.danmakuArea, area.name);
  }

  /// 弹幕滚动速度
  void setDanmakuSpeed(DanmakuSpeed speed) {
    state = AsyncValue.data(state.value!.copyWith(danmakuSpeed: speed));
    DB().save<String>(CacheKeys.danmakuSpeed, speed.name);
  }

  /// 弹幕字体大小
  void setDanmakuFontSize(int size) {
    final min = state.value?.danmakuFontSizeMin ?? 10;
    final safe = normalizeDanmakuFontSize(size, min);
    state = AsyncValue.data(state.value!.copyWith(danmakuFontSize: safe));
    DB().save<int>(CacheKeys.danmakuFontSize, safe);
  }

  /// 弹幕字体最小值
  void setDanmakuFontSizeMin(int min) {
    final safeMin = normalizeDanmakuFontSizeMin(min);
    final size = normalizeDanmakuFontSize(
      state.value?.danmakuFontSize ?? 14,
      safeMin,
    );
    state = AsyncValue.data(
      state.value!.copyWith(danmakuFontSizeMin: safeMin, danmakuFontSize: size),
    );
    DB().save<int>(CacheKeys.danmakuFontSizeMin, safeMin);
    DB().save<int>(CacheKeys.danmakuFontSize, size);
  }

  /// 私密历史/收藏是否需要设备验证
  void setProtectPrivateLists(bool enabled) {
    state = AsyncValue.data(
      state.value!.copyWith(protectPrivateLists: enabled),
    );
    DB().save<bool>(CacheKeys.protectPrivateLists, enabled);
  }

  /// 移动端全局背景图；空串关闭，回退主题底色
  void setWallpaperUrl(String url) {
    final trimmed = url.trim();
    state = AsyncValue.data(state.value!.copyWith(wallpaperUrl: trimmed));
    DB().save<String>(CacheKeys.wallpaperUrl, trimmed);
  }
}
