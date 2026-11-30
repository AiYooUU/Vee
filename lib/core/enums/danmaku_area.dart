/// 弹幕显示区域（画面顶部起算的高度占比）
enum DanmakuArea {
  p25,
  p50,
  p75,
  p100;

  String get label => '$percent%';

  String get subtitle => '弹幕显示在画面上方 $percent%';

  int get percent => switch (this) {
    DanmakuArea.p25 => 25,
    DanmakuArea.p50 => 50,
    DanmakuArea.p75 => 75,
    DanmakuArea.p100 => 100,
  };

  double get heightFactor => percent / 100.0;

  /// 该档位最多绘制的弹幕行数：25%→3、50%→6、75%→9、100%→12
  int get maxRows => switch (this) {
    DanmakuArea.p25 => 3,
    DanmakuArea.p50 => 6,
    DanmakuArea.p75 => 9,
    DanmakuArea.p100 => 12,
  };

  static DanmakuArea fromPercent(int percent) {
    if (percent <= 37) return p25;
    if (percent <= 62) return p50;
    if (percent <= 87) return p75;
    return p100;
  }

  static DanmakuArea fromStorage(String? value) {
    return switch (value) {
      'p25' || 'quarter' || '25' => p25,
      'p75' || 'threeQuarters' || '75' => p75,
      'full' || 'p100' || '100' => p100,
      _ => p50,
    };
  }
}
