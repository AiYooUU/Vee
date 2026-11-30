import 'package:flutter/material.dart';
import 'package:vee/core/constants/const.dart';
import 'package:vee/core/utils/db.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'theme_provider.g.dart';

@riverpod
class AppTheme extends _$AppTheme {
  @override
  Future<ThemeMode> build() async {
    // 异步初始化：从本地缓存读取主题设置
    try {
      final cacheMode = DB().get<String>(Const.themeMode) ?? 'system';
      switch (cacheMode) {
        case 'light':
          return ThemeMode.light;
        case 'dark':
          return ThemeMode.dark;
        default:
          return ThemeMode.system;
      }
    } catch (e) {
      return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = AsyncValue.data(mode);
    await _saveTheme(mode);
  }

  /// 切换主题模式 (循环切换: system -> light -> dark -> system)
  Future<void> toggleTheme() async {
    // 注意：AsyncNotifier 的 state 是 AsyncValue<ThemeMode>
    // 我们需要通过 .value 获取当前真实的 ThemeMode
    final currentMode = state.value ?? ThemeMode.system;

    ThemeMode newMode;
    if (currentMode == ThemeMode.system) {
      newMode = ThemeMode.light;
    } else if (currentMode == ThemeMode.light) {
      newMode = ThemeMode.dark;
    } else {
      newMode = ThemeMode.system;
    }

    // 更新状态 (触发 UI 刷新)
    state = AsyncValue.data(newMode);

    // 异步持久化到本地 (不阻塞 UI)
    await _saveTheme(newMode);
  }

  Future<void> _saveTheme(ThemeMode mode) async {
    try {
      String themeValue = 'system';
      if (mode == ThemeMode.light) themeValue = 'light';
      if (mode == ThemeMode.dark) themeValue = 'dark';

      await DB().save(Const.themeMode, themeValue);
    } catch (e) {
      // 处理异常
    }
  }
}
