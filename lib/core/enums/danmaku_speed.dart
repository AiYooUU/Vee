/// 弹幕滚动速度
enum DanmakuSpeed {
  slow,
  standard,
  fast;

  String get label => switch (this) {
    DanmakuSpeed.slow => '慢',
    DanmakuSpeed.standard => '标准',
    DanmakuSpeed.fast => '快速',
  };

  String get subtitle => switch (this) {
    DanmakuSpeed.slow => '约 13 秒穿过画面',
    DanmakuSpeed.standard => '约 10 秒穿过画面',
    DanmakuSpeed.fast => '约 7 秒穿过画面',
  };

  /// 从右侧出现到完全离开左侧的秒数（与 canvas_danmaku 的 duration 同口径）
  double get crossSeconds => switch (this) {
    DanmakuSpeed.slow => 13.0,
    DanmakuSpeed.standard => 10.0,
    DanmakuSpeed.fast => 7.0,
  };

  static DanmakuSpeed fromStorage(String? value) {
    return switch (value) {
      'slow' => slow,
      'fast' => fast,
      _ => standard,
    };
  }
}
