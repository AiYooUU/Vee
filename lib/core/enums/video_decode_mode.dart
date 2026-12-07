/// 视频解码模式（Android ExoPlayer / MediaCodec）
enum VideoDecodeMode {
  /// 默认硬解，失败后再软解重试
  auto,

  /// 强制硬解，失败直接报错
  hardware,

  /// 强制软解
  software;

  String get label => switch (this) {
    VideoDecodeMode.auto => '自动(推荐)',
    VideoDecodeMode.hardware => '硬解',
    VideoDecodeMode.software => '软解',
  };

  static VideoDecodeMode fromStorage(String? value) {
    return VideoDecodeMode.values.firstWhere(
      (e) => e.name == value,
      orElse: () => VideoDecodeMode.auto,
    );
  }
}
