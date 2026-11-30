import 'package:better_native_video_player/better_native_video_player.dart';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/enums/video_decode_mode.dart';
import 'package:vee/core/utils/db.dart';

class BetterNativePlayerConfig {
  BetterNativePlayerConfig._();

  static bool _forceSoftwareDecoders = false;

  static bool get forceSoftwareDecoders => _forceSoftwareDecoders;

  static void ensureInitialized() {
    final mode = VideoDecodeMode.fromStorage(
      DB().get<String>(CacheKeys.videoDecodeMode),
    );
    applyDecodeMode(mode);
  }

  /// 按用户设置应用解码策略（立即影响后续新建的 ExoPlayer）。
  static void applyDecodeMode(VideoDecodeMode mode) {
    setForceSoftwareDecoders(mode == VideoDecodeMode.software);
  }

  /// 临时/持久切换是否强制软解（自动模式硬解失败重试时也会调用）。
  static void setForceSoftwareDecoders(bool enabled) {
    _forceSoftwareDecoders = enabled;
    _applyConfig();
  }

  static void _applyConfig() {
    NativeVideoPlayerConfig.global = NativeVideoPlayerConfig(
      maxConcurrentPlayingPlayers: 2,
      qualityForViewportSize: true,
      androidEnableDiskCache: true,
      androidDiskCacheMaxBytes: 200 * 1024 * 1024,
      androidPrecacheBytes: 4 * 1024 * 1024,
      prioritizeActivePlayback: true,
      androidForceSoftwareDecoders: _forceSoftwareDecoders,
    );
  }
}
