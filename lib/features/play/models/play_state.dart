import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';

part 'play_state.freezed.dart';

@freezed
abstract class PlayState with _$PlayState {
  const factory PlayState({
    Site? siteForSave,
    Video? videoForSave,
    @Default({}) Map<String, List<PlayUrl>> playUrlsMap,
    @Default([]) List<PlayUrl> playUrlList,
    PlayUrl? currentUrl,
    @Default(0) int currentVendorIndex,
    @Default(0) int currentVideoIndex,
    @Default(false) bool isPlaying,
    @Default(1.0) double playbackSpeed,
    @Default(Duration.zero) Duration position,
    @Default(Duration.zero) Duration duration,
    @Default(Duration.zero) Duration buffered,
    @Default(Duration.zero) Duration historyPosition,
    @Default(false) bool isBuffering,
    @Default(false) bool isFullScreen,

    /// 视频原始宽高比（来自播放器回调）；未知时按 16:9
    @Default(16 / 9) double videoAspectRatio,
    @Default(false) bool isLoading,
    @Default('') String errorMessage,
    @Default(false) bool isFastForwarding,
    @Default(false) bool showSeekPreview,
    @Default(false) bool showRefresh,
    @Default(false) bool showVideoLoading,
    @Default(false) bool isPreloading,
    @Default(false) bool preloadComplete,
    @Default(-1.0) double seekPos,

    /// controller 对象已创建（可挂载 NativeVideoPlayer），不等于 initialize 完成
    @Default(false) bool hasController,
  }) = _PlayState;
}
