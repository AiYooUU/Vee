import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/utils/db.dart';

/// 电视端视觉常量，对齐 CatTV：深色影院底、红色强调、毛玻璃胶囊。
/// 尺寸都按 960x540dp 设计，用 [TvMetrics] 换算到实际屏幕。
abstract final class TvTokens {
  static const accent = Color(0xFFD02020);
  static const background = Color(0xFF07070B);
  static const surface = Color(0xFF15151C);
  static const surfaceHigh = Color(0xFF1F1F28);

  static const glassTint = Color(0x1AFFFFFF);
  static const glassTintSolid = Color(0xD91A1A22);
  static const glassBorder = Color(0x29FFFFFF);
  static const glassSigma = 20.0;

  static const textPrimary = Colors.white;
  static const textSecondary = Color(0xB3FFFFFF);
  static const textTertiary = Color(0x80FFFFFF);

  static const radiusPoster = 10.0;
  static const radiusChip = 18.0;
  static const radiusButton = 10.0;
  static const radiusPanel = 18.0;

  static const focusScale = 1.08;
  static const focusBorder = 3.0;
  static const focusDuration = Duration(milliseconds: 140);
  static const backdropFade = Duration(milliseconds: 450);
  static const backdropDebounce = Duration(milliseconds: 350);

  /// 设计稿宽度对应的顶栏高度，非首页内容从这里往下排。
  static const navHeight = 64.0;
}

/// 以 540dp 高为基准的缩放。盒子 density 1.0 / 1.5 / 2.0 时同一套布局等比放大。
abstract final class TvMetrics {
  static const designHeight = 540.0;

  static double scaleOf(Size size) {
    final shortest = size.shortestSide;
    if (shortest <= 0) return 1;
    return (shortest / designHeight).clamp(0.85, 2.4);
  }
}

extension TvScaleContext on BuildContext {
  double get tvScale => TvMetrics.scaleOf(MediaQuery.sizeOf(this));

  /// 设计稿尺寸换算成当前屏幕尺寸。字号不需要换算，textScaler 已统一缩放。
  double tvs(double value) => value * tvScale;
}

class TvGlassEnabled extends Notifier<bool> {
  @override
  bool build() => DB().get<bool>(CacheKeys.tvGlass) ?? true;

  void set(bool value) {
    state = value;
    DB().save<bool>(CacheKeys.tvGlass, value);
  }
}

final tvGlassEnabledProvider = NotifierProvider<TvGlassEnabled, bool>(
  TvGlassEnabled.new,
);

/// 把站点里带标签的简介压成一行纯文本。
String tvPlainText(String? html) {
  return (html ?? '')
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// 「年份 · 类型 · 地区」，空的和「不详」不显示。
String tvMetaLine(List<String?> parts) {
  return parts
      .map((item) => (item ?? '').trim())
      .where((item) => item.isNotEmpty && item != '不详' && item != '未知')
      .join(' · ');
}
