import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:better_native_video_player/better_native_video_player.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:vee/core/themes/theme.dart';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/enums/video_decode_mode.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/utils/better_native_player_config.dart';
import 'package:vee/core/utils/db.dart';
import 'package:vee/core/utils/intro_skip_store.dart';
import 'package:vee/core/utils/m3u8_cache_manager.dart';
import 'package:vee/core/utils/play_url_format_cache.dart';
import 'package:vee/core/utils/tv_form.dart';
import 'package:vee/core/spiders/spider.dart';
import 'package:vee/core/utils/video_url_resolver.dart';
import 'package:vee/core/utils/watch_history_store.dart';
import 'package:vee/features/cast/providers/cast_provider.dart';
import 'package:vee/features/play/models/play_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'play_provider.g.dart';

/// 播放页 Notifier —— 生命周期对齐 StatefulWidget 写法：
/// 1. [createController] 同步创建 controller，通知 UI 挂载 NativeVideoPlayer
/// 2. 等一帧后 [initializeController]（platform view 就绪）
/// 3. [onInitialization] 使用预取/缓存的播放列表并 [playVideo]
@Riverpod(keepAlive: false)
class PlayNotifier extends _$PlayNotifier {
  static const _speedSteps = [1.0, 1.25, 1.5, 1.75, 2.0];

  /// 每次进入播放页使用新 id，避免 SharedPlayerManager 复用上一支视频的 ExoPlayer
  static int _nextControllerId = 1;

  NativeVideoPlayerController? _controller;
  BackgroundPlaybackGuard? _backgroundGuard;
  PositionCheckpoints? _checkpoints;

  final List<StreamSubscription<dynamic>> _subscriptions = [];
  Timer? _messageHideTimer;
  Timer? _loadTimeoutTimer;

  /// 交给播放器后的开播等待（不含网页嗅探）。
  static const _loadTimeout = Duration(seconds: 30);

  /// CSS 等站源 WebView 嗅探 + 去广告可能远超 30s；与开播分段计时。
  static const _resolveTimeout = Duration(seconds: 75);

  bool _autoPlay = true;
  bool _skipAd = true;
  bool _useHistory = true;
  bool _usePicInPic = true;
  VideoDecodeMode _decodeMode = VideoDecodeMode.auto;

  int _preloadedVideoIndex = -1;
  bool _streamsBound = false;

  /// 下一集提前解析的结果。网页站源（剧踪、追影、简云等）每集都要开 WebView
  /// 嗅探，播完才解析要干等十几秒；这里只用一次，播放失败的重试会重新解析。
  _ResolveAhead? _resolveAhead;

  /// 已被当前集接管、可能还在解析中的提前解析；离开页面或再切集时作废。
  SpiderCancelToken? _takenAheadCancel;

  /// 当前这一集是否用了提前解析的地址；用它播放失败时自动重新解析一次。
  bool _playingResolvedAhead = false;

  /// 本地 m3u8 / 签名 KEY 过期导致 403 时，已为当前集重拉过一次。
  bool _staleMediaRetryTried = false;

  /// 递增以作废进行中的 [playVideo]（切集 / 离开页面时旧 resolve 可能仍在跑）
  int _playGeneration = 0;

  /// 新一次播放在真正 load 之前，忽略上一集迟到的播放器错误。
  bool _suppressPlayerError = false;
  SpiderCancelToken? _resolveCancel;

  /// 防止播放结束事件连发导致一次跳过多集
  bool _advancingEpisode = false;
  bool _isDisposed = false;

  /// 「自动」模式下是否已尝试过硬解失败 → 软解重试
  bool _softwareDecoderFallbackTried = false;

  /// 最近一次交给播放器的地址，失败日志用来对照页面地址。
  String _lastStreamUrl = '';

  /// 是否已从播放器拿到真实画面尺寸（默认 16:9 不能当真）
  bool _hasRealVideoSize = false;

  /// 用户是否希望画面在播。暂停后 native 仍可能报 buffering（缓冲区内
  /// seek / 预填充），那种情况不能出 ShapeLoading。
  bool _wantPlayback = true;

  Map<String, List<PlayUrl>> playUrlsMap = {};

  NativeVideoPlayerController? get controller => _controller;

  @override
  PlayState build() {
    _isDisposed = false;
    ref.onDispose(_dispose);
    _loadSettings();
    // 投屏中退后台不要 pause 本地播放器（通常已 pause，但避免误杀会话）
    ref.listen<bool>(castingActiveProvider, (prev, next) {
      _applyCastingBackgroundPolicy(next);
      if (next) {
        unawaited(() async {
          try {
            await _controller?.pause();
          } catch (_) {}
        }());
      }
    });
    return const PlayState();
  }

  void _loadSettings() {
    _autoPlay = DB().get<bool>(CacheKeys.autoPlay) ?? true;
    _skipAd = DB().get<bool>(CacheKeys.skipAd) ?? true;
    _useHistory = DB().get<bool>(CacheKeys.useHistory) ?? true;
    // 电视上没有画中画；按 Home 后也不该在后台继续出声。
    _usePicInPic =
        !TvForm.active.value && (DB().get<bool>(CacheKeys.picInPic) ?? true);
    _decodeMode = VideoDecodeMode.fromStorage(
      DB().get<String>(CacheKeys.videoDecodeMode),
    );
    _softwareDecoderFallbackTried = false;
    // 进入播放页时按设置应用解码策略（自动/硬解先硬解；软解强制软解）
    if (_decodeMode == VideoDecodeMode.software) {
      BetterNativePlayerConfig.setForceSoftwareDecoders(true);
    } else {
      BetterNativePlayerConfig.setForceSoftwareDecoders(false);
    }
  }

  /// ① 同步创建 controller（等同 StatefulWidget 里 `late final` + initState 赋值）
  void createController() {
    if (_controller != null) return;

    // lockToLandscape: false —— 横/竖由 [_syncSystemUi] 按片源宽高比决定；
    // preferredOrientations 交给 FullscreenManager，退出全屏时可正确恢复竖屏。
    _controller = NativeVideoPlayerController(
      id: _nextControllerId++,
      autoPlay: false,
      showNativeControls: false,
      allowsPictureInPicture: _usePicInPic,
      canStartPictureInPictureAutomatically: _usePicInPic,
      lockToLandscape: false,
      preferredOrientations: TvForm.active.value
          ? const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]
          : const [DeviceOrientation.portraitUp],
    );

    // 进页先盖住画面，并打开选集区 shimmer（格式化已与 init 并行，
    // 不能等到 onInitialization 才置 isLoading，否则 UI 来不及画出一帧）
    _wantPlayback = true;
    state = state.copyWith(
      hasController: true,
      showVideoLoading: true,
      isLoading: true,
    );
    _armLoadTimeout();
  }

  /// ② 等 NativeVideoPlayer 挂载后再 initialize（官方要求）
  Future<void> initializeController() async {
    final c = _controller;
    if (c == null) {
      throw StateError('请先调用 createController()');
    }

    await c.initialize();
    // 再次强制关掉原生控制栏，避免横屏重建瞬间闪出 ExoPlayer 默认栏
    await c.setShowNativeControls(false);

    _backgroundGuard ??= BackgroundPlaybackGuard(
      c,
      pauseInBackground: !_usePicInPic,
    );
    _applyCastingBackgroundPolicy(ref.read(castingActiveProvider));

    _checkpoints ??= PositionCheckpoints(
      c,
      interval: const Duration(seconds: 5),
      onCheckpoint: (_) {
        if (_useHistory) _savePlayState();
      },
    );

    if (!_streamsBound) {
      _streamsBound = true;
      _bindPlayerStreams();
    }
  }

  void _applyCastingBackgroundPolicy(bool casting) {
    if (_backgroundGuard == null) return;
    _backgroundGuard!.pauseInBackground = casting ? false : !_usePicInPic;
  }

  void _bindPlayerStreams() {
    final c = _controller!;

    _subscriptions
      ..add(
        c.playerStateStream.listen((playerState) {
          // showVideoLoading 只由切集/解析主动设置，不跟 buffering 绑死。
          // loading 在插件里常表示缓冲恢复，不是卡住；只有真正 buffering
          // 且用户仍在播时才把 isBuffering 交给 UI。
          if (playerState == PlayerActivityState.playing) {
            _wantPlayback = true;
            // 真正开播即收超时；避免 load/play 返回偏晚时 30s 边界误杀。
            _cancelLoadTimeout();
          } else if (playerState == PlayerActivityState.paused ||
              playerState == PlayerActivityState.completed ||
              playerState == PlayerActivityState.stopped ||
              playerState == PlayerActivityState.idle) {
            _wantPlayback = false;
          }
          final playing = playerState == PlayerActivityState.playing;
          final clearError = playing && state.showRefresh;
          if (playing) _ensureDurationSynced();
          state = state.copyWith(
            isPlaying: playing,
            isBuffering:
                _wantPlayback && playerState == PlayerActivityState.buffering,
            showVideoLoading: playing ? false : state.showVideoLoading,
            // 已经播起来就清掉上一集的失败提示，避免错误层盖住新画面
            errorMessage: clearError ? '' : state.errorMessage,
            showRefresh: clearError ? false : state.showRefresh,
          );
        }),
      )
      ..add(
        c.positionStream.listen((position) {
          // 切集把 state.duration 清零后，若新旧时长相同，durationStream 不会再发
          _ensureDurationSynced();
          state = state.copyWith(position: position);
          final duration = state.duration;
          if (position <= Duration.zero || duration <= Duration.zero) return;
          if (position >= _resolveAheadAfter &&
              duration - position <= _resolveAheadWindow) {
            _resolveNextAhead();
          }
          if (position.inMilliseconds > duration.inMilliseconds * 0.5) {
            unawaited(_precacheNextEpisode());
          }
        }),
      )
      ..add(
        c.durationStream.listen((d) {
          if (d.inMilliseconds > 0) {
            state = state.copyWith(duration: d);
          }
        }),
      )
      ..add(
        c.bufferedPositionStream.listen(
          (b) => state = state.copyWith(buffered: b),
        ),
      )
      ..add(
        c.videoSizeStream.listen((size) {
          if (size.width > 0 && size.height > 0) {
            final ratio = size.aspectRatio;
            final wasKnown = _hasRealVideoSize;
            _hasRealVideoSize = true;
            state = state.copyWith(videoAspectRatio: ratio);
            // 全屏中途才拿到真实比例时，按短视频/横屏片源重新锁方向
            if (state.isFullScreen || c.isFullScreen) {
              _syncSystemUi(true);
              // 首次出尺寸常伴随方向切换；短暂 lock 控制栏，避免旋转重建后栏已藏起
              if (!wasKnown) {
                c.lockOverlay();
                unawaited(
                  Future<void>.delayed(const Duration(milliseconds: 50), () {
                    if (!_isDisposed) c.unlockOverlay();
                  }),
                );
              }
            }
          }
        }),
      )
      ..add(
        c.isFullscreenStream.listen((fullscreen) {
          state = state.copyWith(isFullScreen: fullscreen);
          _syncSystemUi(fullscreen);
          // 全屏路由重建 platform view 后再压一次原生栏
          if (fullscreen) {
            unawaited(c.setShowNativeControls(false));
          }
        }),
      )
      ..add(
        c.isPipEnabledStream.listen((inPip) {
          // 从画中画回到全屏时，系统会把状态栏/导航栏重新显示出来，
          // 但 isFullScreen 仍为 true，不会再走 fullscreen 流，需手动再藏一次。
          if (!inPip && (state.isFullScreen || c.isFullScreen)) {
            _reapplyFullscreenSystemUi();
          }
        }),
      );

    c.addActivityListener(_onActivityEvent);
    c.addControlListener(_onControlEventForPip);
  }

  void _onControlEventForPip(PlayerControlEvent event) {
    if (event.state == PlayerControlState.pipStopped) {
      final c = _controller;
      if (c != null && (state.isFullScreen || c.isFullScreen)) {
        _reapplyFullscreenSystemUi();
      }
    }
  }

  /// PiP / 前后台切换后，Android 可能异步恢复系统栏，多拍几次 immersive。
  void _reapplyFullscreenSystemUi() {
    _syncSystemUi(true);
    // 下一帧再压一次（Activity 刚从 PiP 恢复时常在这一拍改 UI）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (state.isFullScreen || (_controller?.isFullScreen ?? false)) {
        _syncSystemUi(true);
      }
    });
    // 部分机型会在恢复后短暂延迟才拉出状态栏，补一枪
    Future<void>.delayed(const Duration(milliseconds: 200), () {
      if (state.isFullScreen || (_controller?.isFullScreen ?? false)) {
        _syncSystemUi(true);
      }
    });
  }

  void _onActivityEvent(PlayerActivityEvent event) {
    if (event.state == PlayerActivityState.completed) {
      // ExoPlayer / 插件有时会连发两次 completed，不加锁会 1→3 跳过中间集
      unawaited(_handlePlaybackCompleted());
      return;
    }
    if (event.state == PlayerActivityState.error) {
      if (_suppressPlayerError || _isDisposed) return;
      final message = event.data?['message'] as String?;
      if (message == null || message.isEmpty) return;

      debugPrint('[stream] player error: $message url=$_lastStreamUrl');
      _cancelLoadTimeout();

      // 仅「自动」模式：硬解能力不足时重建为软解并重试一次
      if (Platform.isAndroid &&
          _decodeMode == VideoDecodeMode.auto &&
          !_softwareDecoderFallbackTried &&
          _isHardwareDecoderError(message)) {
        unawaited(_retryWithSoftwareDecoder());
        return;
      }

      if (!_isHardwareDecoderError(message) &&
          _retryWithFreshResolve(errorMessage: message)) {
        return;
      }

      final hint =
          _decodeMode == VideoDecodeMode.hardware &&
              _isHardwareDecoderError(message)
          ? '\n解码失败，可在设置中尝试「软解」或「自动(推荐)」'
          : '';

      state = state.copyWith(
        errorMessage: '$message$hint',
        showVideoLoading: false,
        showRefresh: true,
      );
    }
  }

  bool _isHardwareDecoderError(String message) {
    final m = message.toLowerCase();
    return m.contains('mediacodec') ||
        m.contains('exceeds_capabilities') ||
        m.contains('no_exceeds') ||
        m.contains('decoderinitialization') ||
        m.contains('format_supported') ||
        m.contains('videorenderer');
  }

  /// 销毁当前 controller，开启软件解码后重建并重播当前片源。
  Future<void> _retryWithSoftwareDecoder() async {
    if (_softwareDecoderFallbackTried || _isDisposed) return;
    _softwareDecoderFallbackTried = true;

    final currentUrl = state.currentUrl;
    final resumeAt = state.position;
    if (currentUrl == null || currentUrl.url.isEmpty) {
      state = state.copyWith(
        errorMessage: '硬解失败且无法软解重试',
        showVideoLoading: false,
        showRefresh: true,
      );
      return;
    }

    state = state.copyWith(
      errorMessage: '',
      showRefresh: false,
      showVideoLoading: true,
    );

    BetterNativePlayerConfig.setForceSoftwareDecoders(true);

    try {
      await _rebuildController();
      if (_isDisposed) return;
      await waitForNextFrame();
      if (_isDisposed || _controller == null) return;
      await initializeController();
      if (_isDisposed) return;
      await playVideo(
        currentUrl,
        resumeAt: resumeAt > Duration.zero ? resumeAt : null,
      );
    } catch (e) {
      if (_isDisposed) return;
      state = state.copyWith(
        errorMessage: '软解重试失败：$e',
        showVideoLoading: false,
        showRefresh: true,
      );
    }
  }

  /// 释放旧播放器并创建新 id 的 controller（读新的软件解码配置）。
  Future<void> _rebuildController() async {
    _cancelLoadTimeout();
    for (final sub in _subscriptions) {
      unawaited(sub.cancel());
    }
    _subscriptions.clear();
    _streamsBound = false;

    _checkpoints?.dispose();
    _backgroundGuard?.dispose();
    _checkpoints = null;
    _backgroundGuard = null;

    final old = _controller;
    _controller = null;
    state = state.copyWith(hasController: false);

    if (old != null) {
      try {
        old.removeActivityListener(_onActivityEvent);
        old.removeControlListener(_onControlEventForPip);
      } catch (_) {}
      try {
        await old.pause();
      } catch (_) {}
      try {
        await old.dispose();
      } catch (_) {}
    }

    if (_isDisposed) return;
    createController();
  }

  Future<void> _handlePlaybackCompleted() async {
    if (_advancingEpisode || state.showVideoLoading) return;
    _advancingEpisode = true;
    try {
      await changeVideo(state.currentVideoIndex + 1);
    } finally {
      _advancingEpisode = false;
    }
  }

  /// ③ 解析播放列表并开始播放
  ///
  /// [prefetchedPlayUrlsMap]：播放页与 controller 初始化并行拿到的格式化结果
  /// （或点击预取 / 内存缓存命中），避免再串行等待 format。
  Future<void> onInitialization(
    Site site,
    Video video,
    bool fromHistory, {
    int? videoIndex,
    String? vendorName,
    int? vendorIndex,
    Duration? position,
    List<PlayUrl>? playUrlList,
    Map<String, List<PlayUrl>>? playUrlMapHistory,
    Map<String, List<PlayUrl>>? prefetchedPlayUrlsMap,
    bool forceRefreshPlayUrls = false,
  }) async {
    try {
      state = state.copyWith(
        siteForSave: site,
        videoForSave: video,
        isLoading: true,
        historyPosition: position ?? Duration.zero,
      );

      List<PlayUrl> resolvedPlayUrlList;

      if (playUrlList != null && playUrlList.isNotEmpty) {
        resolvedPlayUrlList = playUrlList;
        playUrlsMap = {'已缓存': resolvedPlayUrlList};
      } else {
        // 历史优先用本地保存的列表先开播；最新详情由播放页后台 mergeLatestPlayUrls
        if (fromHistory &&
            playUrlMapHistory != null &&
            playUrlMapHistory.isNotEmpty) {
          playUrlsMap = playUrlMapHistory;
        } else if (!forceRefreshPlayUrls &&
            prefetchedPlayUrlsMap != null &&
            prefetchedPlayUrlsMap.isNotEmpty) {
          playUrlsMap = prefetchedPlayUrlsMap;
        } else {
          playUrlsMap = await PlayUrlFormatCache.instance.obtain(
            site,
            video,
            forceRefresh: forceRefreshPlayUrls,
            updatePlayUrl: fromHistory,
          );
        }

        final pickedVendor = _vendorIndexFor(
          playUrlsMap,
          vendorName: vendorName,
          vendorIndex: vendorIndex,
        );
        resolvedPlayUrlList = playUrlsMap.isNotEmpty
            ? playUrlsMap.entries.elementAt(pickedVendor).value
            : <PlayUrl>[];
      }

      state = state.copyWith(isLoading: false);

      final selectedVendor = _vendorIndexFor(
        playUrlsMap,
        vendorName: vendorName,
        vendorIndex: vendorIndex,
      );
      if (resolvedPlayUrlList.isEmpty && playUrlsMap.isNotEmpty) {
        resolvedPlayUrlList = playUrlsMap.entries
            .elementAt(selectedVendor)
            .value;
      }

      if (playUrlsMap.isEmpty || resolvedPlayUrlList.isEmpty) {
        _cancelLoadTimeout();
        state = state.copyWith(
          errorMessage: '播放地址获取失败',
          showVideoLoading: false,
          showRefresh: true,
        );
        return;
      }

      var currentIndex = 0;
      var currentUrl = resolvedPlayUrlList.first;
      if (videoIndex != null && videoIndex < resolvedPlayUrlList.length) {
        currentIndex = videoIndex;
        currentUrl = resolvedPlayUrlList[videoIndex];
      }

      if (currentUrl.url.isEmpty) {
        _cancelLoadTimeout();
        state = state.copyWith(
          errorMessage: '播放地址获取失败',
          showVideoLoading: false,
          showRefresh: true,
        );
        return;
      }

      state = state.copyWith(
        playUrlsMap: playUrlsMap,
        playUrlList: resolvedPlayUrlList,
        currentUrl: currentUrl,
        currentVendorIndex: playUrlsMap.isEmpty
            ? 0
            : _vendorIndexFor(
                playUrlsMap,
                vendorName: vendorName,
                vendorIndex: vendorIndex,
              ),
        currentVideoIndex: currentIndex,
      );

      await playVideo(currentUrl);
    } catch (e) {
      _cancelLoadTimeout();
      state = state.copyWith(
        errorMessage: '初始化异常：$e',
        showVideoLoading: false,
        showRefresh: true,
        isLoading: false,
      );
    }
  }

  /// 历史进播放后：用详情最新选集替换本地过期列表（不打断当前正在播的那一集）。
  Future<void> mergeLatestPlayUrls(Map<String, List<PlayUrl>> latest) async {
    if (_isDisposed || latest.isEmpty) return;

    if (_playListsEquivalent(state.playUrlsMap, latest)) return;

    final currentUrl = state.currentUrl?.url ?? '';
    final vendorKeys = latest.keys.toList();
    if (vendorKeys.isEmpty) return;

    var vendorIndex = state.currentVendorIndex.clamp(0, vendorKeys.length - 1);
    // 尽量留在同名线路
    final oldVendorName = state.playUrlsMap.keys.isNotEmpty
        ? state.playUrlsMap.keys.elementAt(
            state.currentVendorIndex.clamp(0, state.playUrlsMap.length - 1),
          )
        : null;
    if (oldVendorName != null) {
      final idx = vendorKeys.indexOf(oldVendorName);
      if (idx >= 0) vendorIndex = idx;
    }

    final list = latest[vendorKeys[vendorIndex]] ?? latest.values.first;
    if (list.isEmpty) return;

    var videoIndex = state.currentVideoIndex.clamp(0, list.length - 1);
    if (currentUrl.isNotEmpty) {
      final byUrl = list.indexWhere((e) => e.url == currentUrl);
      if (byUrl >= 0) videoIndex = byUrl;
    }

    playUrlsMap = latest;
    state = state.copyWith(
      playUrlsMap: latest,
      playUrlList: list,
      currentVendorIndex: vendorIndex,
      currentVideoIndex: videoIndex,
      currentUrl: list[videoIndex],
    );

    // 回写历史，下次进来就是最新集数
    final site = state.siteForSave;
    final video = state.videoForSave;
    if (site != null && video != null && _useHistory) {
      unawaited(
        WatchHistoryStore.save(
          site: site,
          video: video,
          playUrls: latest,
          videoIndex: videoIndex,
          vendorName: vendorKeys[vendorIndex],
          vendorIndex: vendorIndex,
          position: state.position,
          allowZeroPosition: true,
          cacheCover: false,
        ),
      );
    }
  }

  /// 线路名优先，对不上再用下标。都没有则第一条。
  static int _vendorIndexFor(
    Map<String, List<PlayUrl>> map, {
    String? vendorName,
    int? vendorIndex,
  }) {
    if (map.isEmpty) return 0;
    if (vendorName != null && vendorName.isNotEmpty) {
      final byName = map.keys.toList().indexOf(vendorName);
      if (byName >= 0) return byName;
    }
    if (vendorIndex != null && vendorIndex >= 0 && vendorIndex < map.length) {
      return vendorIndex;
    }
    return 0;
  }

  bool _playListsEquivalent(
    Map<String, List<PlayUrl>> a,
    Map<String, List<PlayUrl>> b,
  ) {
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      final la = a[key];
      final lb = b[key];
      if (la == null || lb == null || la.length != lb.length) return false;
      for (var i = 0; i < la.length; i++) {
        if (la[i].url != lb[i].url || la[i].name != lb[i].name) return false;
      }
    }
    return true;
  }

  Future<void> playVideo(
    PlayUrl videoUrl, {
    Duration? resumeAt,
    bool allowResolvedAhead = true,
  }) async {
    final c = _controller;
    if (c == null) return;

    final site = state.siteForSave;
    final video = state.videoForSave;
    if (site == null || video == null) return;

    final generation = ++_playGeneration;
    _suppressPlayerError = true;
    _messageHideTimer?.cancel();
    _resolveCancel?.cancel();
    _takenAheadCancel?.cancel();
    _takenAheadCancel = null;
    final resolveCancel = SpiderCancelToken();
    _resolveCancel = resolveCancel;
    final ahead = _takeResolvedAhead(videoUrl, allow: allowResolvedAhead);
    _playingResolvedAhead = false;
    // 用户切集 / 正常开播时重置；缓存 403 重试走 allowResolvedAhead:false 保留标记防死循环
    if (allowResolvedAhead) {
      _staleMediaRetryTried = false;
    }

    state = state.copyWith(
      currentUrl: videoUrl,
      showVideoLoading: true,
      errorMessage: '',
      showRefresh: false,
    );
    // 嗅探 / 去广告单独给更长预算，避免吃掉后面开播的 30s。
    _armLoadTimeout(duration: _resolveTimeout);

    // 立刻停掉上一集画面/声音，避免 resolve（去广告）等待期间仍播旧片源
    try {
      await c.pause();
    } catch (_) {}

    try {
      var videoPlayUrl = '';
      if (ahead != null) {
        final early = await ahead;
        if (generation != _playGeneration) return;
        if (_usableResolved(site, videoUrl, early)) {
          videoPlayUrl = early;
          _playingResolvedAhead = true;
          debugPrint('[stream] resolved ahead ${videoUrl.url} -> $early');
        }
      }
      if (videoPlayUrl.isEmpty) {
        videoPlayUrl = await VideoUrlResolver.resolve(
          site: site,
          video: video,
          playUrl: videoUrl,
          skipAd: _skipAd,
          cancel: resolveCancel,
        );
      }

      _lastStreamUrl = videoPlayUrl;
      final headers = VideoUrlResolver.httpHeaders(
        site: site,
        // 播放页优先；直链 CDN（抖音等）会再按解析后的地址选 Referer
        mediaUrl: videoUrl.url,
        resolvedMediaUrl: videoPlayUrl,
      );
      debugPrint(
        '[stream] play site=${site.key} page=${videoUrl.url} '
        'resolved=$videoPlayUrl referer=${headers['Referer']}',
      );
      final intro = IntroSkipStore.get(site.key, '${video.vodId}');
      final startAt =
          resumeAt ??
          IntroSkipStore.resolveStart(
            pending: state.historyPosition > Duration.zero
                ? state.historyPosition
                : null,
            intro: intro,
          );
      final effectiveStart = startAt > Duration.zero ? startAt : null;

      state = state.copyWith(historyPosition: Duration.zero);
      if (generation != _playGeneration) return;
      // 从这里开始，播放器错误属于这一次 load；开播阶段重新计时。
      _suppressPlayerError = false;
      _armLoadTimeout();

      if (videoPlayUrl.startsWith('file://')) {
        final path = videoPlayUrl.replaceFirst('file://', '');
        await c.load(url: 'file://$path', startAt: effectiveStart, force: true);
      } else {
        await c.loadUrl(
          url: videoPlayUrl,
          headers: headers,
          startAt: effectiveStart,
          force: true,
        );
      }

      if (generation != _playGeneration || _controller == null) return;

      if (_autoPlay) {
        await c.play();
      }
      if (generation != _playGeneration || _controller == null) return;

      _cancelLoadTimeout();
      // load 返回时时长可能已就绪；与 durationStream「仅变化才发」互补
      final loadedDuration = c.duration;
      state = state.copyWith(
        showVideoLoading: false,
        errorMessage: '',
        showRefresh: false,
        duration: loadedDuration.inMilliseconds > 0
            ? loadedDuration
            : state.duration,
      );
      // 全屏切集后原生控制栏偶发重新露出并抢触摸，再压一次
      if (c.isFullScreen || state.isFullScreen) {
        unawaited(c.setShowNativeControls(false));
      }

      if (VideoUrlResolver.isRemoteUrl(videoPlayUrl)) {
        unawaited(
          NativeVideoPlayerCache.precache(videoPlayUrl, headers: headers),
        );
      }
    } on SpiderCancelled {
      if (generation == _playGeneration) _suppressPlayerError = false;
      return;
    } catch (e) {
      if (generation != _playGeneration) return;
      _suppressPlayerError = false;
      debugPrint('[stream] play failed: $e url=$_lastStreamUrl');
      if (_retryWithFreshResolve(errorMessage: '$e')) return;
      _cancelLoadTimeout();
      state = state.copyWith(
        errorMessage: '播放失败：$e',
        showVideoLoading: false,
        showRefresh: true,
      );
    }
  }

  Future<void> togglePlayPause() async {
    final c = _controller;
    if (c == null) return;
    if (state.isPlaying) {
      await c.pause();
    } else {
      await c.play();
    }
  }

  /// 插件 Dart 全屏（Android PiP 依赖此状态）
  Future<void> toggleFullScreen() async {
    final c = _controller;
    if (c == null) return;
    try {
      await c.setShowNativeControls(false);
    } catch (_) {}
    // 进全屏前先锁方向，避免插件先放开全方向再锁导致闪一下
    if (!c.isFullScreen) {
      _syncSystemUi(true);
    }
    await c.toggleFullScreen();
  }

  Future<void> setFullScreen(bool fullscreen) async {
    final c = _controller;
    if (c == null) return;
    if (c.isFullScreen == fullscreen) return;
    try {
      await c.setShowNativeControls(false);
    } catch (_) {}
    if (fullscreen) {
      _syncSystemUi(true);
      await c.enterFullScreen();
    } else {
      await c.exitFullScreen();
    }
  }

  Future<void> enterPictureInPicture() async {
    final c = _controller;
    if (c == null || !_usePicInPic) return;
    // Android：必须先 Dart 全屏
    if (!c.isFullScreen) {
      await c.enterFullScreen();
    }
    try {
      await c.enterPictureInPicture();
    } catch (_) {}
  }

  bool get isPortraitVideo =>
      state.videoAspectRatio > 0 && state.videoAspectRatio < 1.0;

  void changeVendorSelected(int newIndex) {
    if (newIndex < 0 || newIndex >= state.playUrlsMap.length) return;
    final entry = state.playUrlsMap.entries.elementAt(newIndex);
    state = state.copyWith(
      currentVendorIndex: newIndex,
      playUrlList: entry.value,
    );
  }

  Future<void> seekTo(Duration position) async {
    await _controller?.seekTo(position);
    state = state.copyWith(position: position);
  }

  Future<void> changePlaybackSpeed() async {
    final currentIndex = _speedSteps.indexOf(state.playbackSpeed);
    final nextSpeed = _speedSteps[(currentIndex + 1) % _speedSteps.length];
    await _controller?.setSpeed(nextSpeed);
    state = state.copyWith(playbackSpeed: nextSpeed);
  }

  Future<void> setPlaybackSpeed(double speed) async {
    await _controller?.setSpeed(speed);
    state = state.copyWith(playbackSpeed: speed);
  }

  void nextVideo() {
    unawaited(changeVideo(state.currentVideoIndex + 1));
  }

  void prevVideo() {
    unawaited(changeVideo(state.currentVideoIndex - 1));
  }

  Future<void> changeVideo(int index) async {
    // 允许同集重载（换线路同集 / 失败重试）；同源再点由 UI 确认后调用
    if (index < 0) {
      _showTransientMessage('已经是第一个视频啦~');
      return;
    }
    if (index >= state.playUrlList.length) {
      _showTransientMessage('已经是最后一个视频啦~');
      return;
    }

    final nextUrl = state.playUrlList[index];
    if (nextUrl.url.isEmpty) {
      state = state.copyWith(
        errorMessage: '播放地址加载失败~',
        showVideoLoading: false,
        showRefresh: true,
      );
      return;
    }

    // 一进切集就抬 generation，作废旧 load，并挡住重复 completed
    // 保留上一集的 videoAspectRatio，避免竖屏全屏切集时短暂按横屏布局导致控制栏溢出
    _playGeneration++;
    _preloadedVideoIndex = -1;
    state = state.copyWith(
      currentVideoIndex: index,
      currentUrl: nextUrl,
      showVideoLoading: true,
      position: Duration.zero,
      buffered: Duration.zero,
      duration: Duration.zero,
      preloadComplete: false,
      errorMessage: '',
      showRefresh: false,
    );

    await playVideo(nextUrl);
  }

  /// 切集会把 [PlayState.duration] 清零；controller 侧旧时长若未变，
  /// durationStream 不会触发，手势门槛会一直卡住。用 controller 回填。
  void _ensureDurationSynced() {
    if (_isDisposed) return;
    final d = _controller?.duration ?? Duration.zero;
    if (d.inMilliseconds <= 0) return;
    if (state.duration.inMilliseconds == d.inMilliseconds) return;
    state = state.copyWith(duration: d);
  }

  void startSeek(double startPosition) {
    _ensureDurationSynced();
    final total = state.duration.inMilliseconds;
    if (total <= 0 || startPosition < 0 || startPosition > total) {
      return;
    }
    state = state.copyWith(showSeekPreview: true, seekPos: startPosition);
  }

  Future<void> endSeek(double value) async {
    final time = state.seekPos.toInt();
    state = state.copyWith(
      position: Duration(milliseconds: time),
      showSeekPreview: false,
      seekPos: -1.0,
    );
    await _controller?.seekTo(Duration(milliseconds: time));
  }

  void startFastForward() {
    _ensureDurationSynced();
    final total = state.duration;
    if (total.inMilliseconds <= 0) return;
    if (state.position >= total) return;

    state = state.copyWith(isFastForwarding: true);
    final maxSpeed = _speedSteps.last; // 当前支持的最高倍速
    if (!state.isBuffering) {
      unawaited(_controller?.setSpeed(maxSpeed));
    }
    // 暂停时长按也直接开播
    if (!state.isPlaying) {
      unawaited(_controller?.play());
    }
  }

  void stopFastForward() {
    state = state.copyWith(isFastForwarding: false);
    unawaited(_controller?.setSpeed(state.playbackSpeed));
  }

  double getCurrentVideoValue() {
    _ensureDurationSynced();
    final total = state.duration.inMilliseconds.toDouble();
    var currentValue = state.seekPos > 0
        ? state.seekPos
        : state.position.inMilliseconds.toDouble();
    currentValue = min(currentValue, total);
    currentValue = max(currentValue, 0);
    return currentValue;
  }

  Future<void> reLoadVideo() async {
    final currentUrl = state.currentUrl;
    if (currentUrl == null || currentUrl.url.isEmpty) {
      final site = state.siteForSave;
      final video = state.videoForSave;
      if (site != null && video != null) {
        final vendorKeys = state.playUrlsMap.keys.toList();
        final vendorIdx = state.currentVendorIndex.clamp(
          0,
          vendorKeys.isEmpty ? 0 : vendorKeys.length - 1,
        );
        await onInitialization(
          site,
          video,
          false,
          videoIndex: state.currentVideoIndex,
          vendorName: vendorKeys.isEmpty ? null : vendorKeys[vendorIdx],
          vendorIndex: vendorIdx,
          position: state.position > Duration.zero
              ? state.position
              : state.historyPosition,
          forceRefreshPlayUrls: true,
        );
        return;
      }
      state = state.copyWith(
        errorMessage: '播放地址加载失败~',
        showVideoLoading: false,
        showRefresh: true,
      );
      return;
    }

    final resumeAt = state.position;
    state = state.copyWith(
      errorMessage: '',
      showVideoLoading: true,
      position: Duration.zero,
      buffered: Duration.zero,
      duration: Duration.zero,
    );

    await playVideo(currentUrl, resumeAt: resumeAt);
  }

  Future<void> _precacheNextEpisode() async {
    final nextIndex = state.currentVideoIndex + 1;
    if (nextIndex >= state.playUrlList.length) return;
    if (_preloadedVideoIndex == nextIndex && state.preloadComplete) return;
    if (state.isPreloading) return;

    final site = state.siteForSave;
    final video = state.videoForSave;
    final nextUrl = state.playUrlList[nextIndex];
    if (site == null || video == null || nextUrl.url.isEmpty) return;

    state = state.copyWith(isPreloading: true);
    try {
      final resolved = await _resolveAheadFor(site, video, nextUrl);
      if (!_usableResolved(site, nextUrl, resolved)) {
        throw StateError('next episode not resolved');
      }
      if (VideoUrlResolver.isRemoteUrl(resolved)) {
        await NativeVideoPlayerCache.precache(
          resolved,
          headers: VideoUrlResolver.httpHeaders(
            site: site,
            mediaUrl: nextUrl.url,
            resolvedMediaUrl: resolved,
          ),
        );
      }
      _preloadedVideoIndex = nextIndex;
      state = state.copyWith(preloadComplete: true);
    } catch (_) {
      state = state.copyWith(preloadComplete: false);
    } finally {
      state = state.copyWith(isPreloading: false);
    }
  }

  /// 提前解析的起点：开播几秒后，且离片尾不超过 [_resolveAheadWindow]。
  /// 长片不在开头就解析，免得带签名的直链放到片尾已经过期。
  static const _resolveAheadAfter = Duration(seconds: 3);
  static const _resolveAheadWindow = Duration(minutes: 10);

  void _resolveNextAhead() {
    final site = state.siteForSave;
    final video = state.videoForSave;
    final nextIndex = state.currentVideoIndex + 1;
    if (site == null || video == null) return;
    if (nextIndex >= state.playUrlList.length) return;
    final nextUrl = state.playUrlList[nextIndex];
    if (nextUrl.url.isEmpty) return;
    unawaited(_resolveAheadFor(site, video, nextUrl));
  }

  /// 同一地址只解析一次；换了下一集（换线路 / 手动选集）就作废旧的。
  Future<String> _resolveAheadFor(Site site, Video video, PlayUrl playUrl) {
    final pending = _resolveAhead;
    if (pending != null && pending.matches(playUrl.url)) return pending.result;
    pending?.cancel.cancel();

    final cancel = SpiderCancelToken();
    final result = VideoUrlResolver.resolve(
      site: site,
      video: video,
      playUrl: playUrl,
      skipAd: _skipAd,
      cancel: cancel,
    ).catchError((Object _) => '');
    _resolveAhead = _ResolveAhead(playUrl.url, result, cancel);
    return result;
  }

  /// 取走与 [playUrl] 对应的提前解析结果；对不上的直接作废。
  Future<String>? _takeResolvedAhead(PlayUrl playUrl, {required bool allow}) {
    final pending = _resolveAhead;
    if (pending == null) return null;
    _resolveAhead = null;
    if (allow && pending.matches(playUrl.url)) {
      _takenAheadCancel = pending.cancel;
      return pending.result;
    }
    pending.cancel.cancel();
    return null;
  }

  /// 解析失败时 resolver 会原样返回网页地址，这种结果不能拿来播。
  bool _usableResolved(Site site, PlayUrl playUrl, String resolved) {
    if (resolved.isEmpty) return false;
    if (resolved != playUrl.url) return true;
    return !VideoUrlResolver.needsPageResolve(site, playUrl.url);
  }

  /// 提前解析直链过期，或本地 m3u8 里签名 KEY（crypt.key?auth_key=）过期 403 时重拉。
  bool _retryWithFreshResolve({String? errorMessage}) {
    if (_isDisposed) return false;
    final currentUrl = state.currentUrl;
    final video = state.videoForSave;
    if (currentUrl == null || currentUrl.url.isEmpty || video == null) {
      return false;
    }
    final resumeAt = state.position;

    if (_playingResolvedAhead) {
      _playingResolvedAhead = false;
      debugPrint('[stream] resolved-ahead url failed, resolving again');
      unawaited(
        playVideo(
          currentUrl,
          resumeAt: resumeAt > Duration.zero ? resumeAt : null,
          allowResolvedAhead: false,
        ),
      );
      return true;
    }

    if (_staleMediaRetryTried) return false;
    final msg = (errorMessage ?? '').toLowerCase();
    final stream = _lastStreamUrl.toLowerCase();
    final looksStaleKey =
        msg.contains('403') ||
        msg.contains('crypt.key') ||
        msg.contains('invalidresponsecode') ||
        msg.contains('source error') ||
        stream.contains('crypt.key') ||
        stream.startsWith('file://');
    if (!looksStaleKey) return false;

    _staleMediaRetryTried = true;
    debugPrint('[stream] stale media/key cache, invalidating and resolving again');
    unawaited(() async {
      await M3u8CacheManager().invalidate(video, currentUrl);
      if (_isDisposed) return;
      await playVideo(
        currentUrl,
        resumeAt: resumeAt > Duration.zero ? resumeAt : null,
        allowResolvedAhead: false,
      );
    }());
    return true;
  }

  void _showTransientMessage(String message) {
    state = state.copyWith(
      errorMessage: message,
      showVideoLoading: false,
      showRefresh: false,
    );
    _messageHideTimer?.cancel();
    _messageHideTimer = Timer(const Duration(seconds: 5), () {
      if (state.errorMessage.isNotEmpty && !state.showRefresh) {
        state = state.copyWith(errorMessage: '');
      }
    });
  }

  void _armLoadTimeout({Duration? duration}) {
    _loadTimeoutTimer?.cancel();
    _loadTimeoutTimer = Timer(duration ?? _loadTimeout, () {
      if (_isDisposed) return;
      if (!state.showVideoLoading) return;
      // 作废进行中的 resolve/load，避免超时后仍成功清掉错误
      _playGeneration++;
      _suppressPlayerError = false;
      _resolveCancel?.cancel();
      _takenAheadCancel?.cancel();
      state = state.copyWith(
        errorMessage: '视频加载超时，请重试',
        showVideoLoading: false,
        showRefresh: true,
      );
    });
  }

  void _cancelLoadTimeout() {
    _loadTimeoutTimer?.cancel();
    _loadTimeoutTimer = null;
  }

  void _savePlayState() {
    if (_isDisposed) return;
    unawaited(_savePlayStateAsync());
  }

  Future<void> _savePlayStateAsync({bool allowZeroPosition = false}) async {
    if (_isDisposed) return;

    final site = state.siteForSave;
    final video = state.videoForSave;
    final position = state.position;
    final currentVideoIndex = state.currentVideoIndex;
    final playUrlsSnapshot = state.playUrlsMap.isNotEmpty
        ? Map<String, List<PlayUrl>>.from(state.playUrlsMap)
        : Map<String, List<PlayUrl>>.from(playUrlsMap);
    final vendorKeys = playUrlsSnapshot.keys.toList();
    final vendorIdx = state.currentVendorIndex.clamp(
      0,
      vendorKeys.isEmpty ? 0 : vendorKeys.length - 1,
    );
    final vendorName = vendorKeys.isEmpty ? null : vendorKeys[vendorIdx];

    if (_isDisposed) return;
    if (site == null || video == null) return;

    await WatchHistoryStore.save(
      site: site,
      video: video,
      playUrls: playUrlsSnapshot,
      videoIndex: currentVideoIndex,
      vendorName: vendorName,
      vendorIndex: vendorIdx,
      position: position,
      allowZeroPosition: allowZeroPosition,
    );
  }

  /// 投屏页返回后，把集数/进度同步回播放页并写入历史
  void applyCastBookmark({
    required int videoIndex,
    required Duration position,
    bool loadMedia = false,
  }) {
    if (_isDisposed) return;
    final list = state.playUrlList;
    if (list.isEmpty) return;
    final idx = videoIndex.clamp(0, list.length - 1);
    final indexChanged = idx != state.currentVideoIndex;
    state = state.copyWith(
      currentVideoIndex: idx,
      currentUrl: list[idx],
      position: position,
      historyPosition: position,
    );
    if (_useHistory) {
      unawaited(_savePlayStateAsync(allowZeroPosition: true));
    }
    // 已停止投屏时，把手机也切到对应集，方便继续看
    if (loadMedia && indexChanged) {
      unawaited(
        playVideo(
          list[idx],
          resumeAt: position > Duration.zero ? position : null,
        ),
      );
    }
  }

  /// 横屏片源 → 全屏锁横屏；竖屏短视频 → 全屏保持竖屏。
  ///
  /// 宽高比未知时（默认 16:9）不要锁横屏：播放页本身是竖屏，过早按横屏锁
  /// 会导致竖屏片源全屏时先转横再转回，控制栏偶发不显示；再次进全屏时尺寸
  /// 已就绪故正常。
  void _syncSystemUi(bool fullscreen) {
    if (TvForm.active.value) {
      unawaited(lockTvChrome());
      return;
    }
    if (fullscreen) {
      final brightness =
          VeeTheme.currentBrightness ??
          WidgetsBinding.instance.platformDispatcher.platformBrightness;
      VeeTheme.syncSystemUi(
        mode: SystemUiMode.immersiveSticky,
        brightness: brightness,
        overlays: const [],
      );
      if (!_hasRealVideoSize) {
        // 保持当前竖屏，等 videoSizeStream 再按真实比例锁
        unawaited(
          SystemChrome.setPreferredOrientations(const [
            DeviceOrientation.portraitUp,
            DeviceOrientation.portraitDown,
          ]),
        );
        return;
      }
      final isPortraitVideo = state.videoAspectRatio < 1.0;
      unawaited(
        SystemChrome.setPreferredOrientations(
          isPortraitVideo
              ? const [
                  DeviceOrientation.portraitUp,
                  DeviceOrientation.portraitDown,
                ]
              : const [
                  DeviceOrientation.landscapeLeft,
                  DeviceOrientation.landscapeRight,
                ],
        ),
      );
    } else {
      unawaited(
        SystemChrome.setPreferredOrientations(const [
          DeviceOrientation.portraitUp,
        ]),
      );
      final brightness =
          VeeTheme.currentBrightness ??
          WidgetsBinding.instance.platformDispatcher.platformBrightness;
      VeeTheme.syncSystemUi(
        mode: SystemUiMode.edgeToEdge,
        brightness: brightness,
      );
    }
  }

  /// 离开播放页前先停播，避免 dispose 异步完成前仍有声音。
  Future<void> stopPlayback() async {
    _playGeneration++;
    _resolveCancel?.cancel();
    _takenAheadCancel?.cancel();
    _resolveAhead?.cancel.cancel();
    _resolveAhead = null;
    final c = _controller;
    if (c == null) return;
    try {
      if (c.isFullScreen) {
        await c.exitFullScreen();
      }
    } catch (_) {}
    try {
      await c.pause();
    } catch (_) {}
  }

  void _dispose() {
    _isDisposed = true;
    _playGeneration++;
    _resolveCancel?.cancel();
    _takenAheadCancel?.cancel();
    _resolveAhead?.cancel.cancel();
    _resolveAhead = null;
    _messageHideTimer?.cancel();
    _cancelLoadTimeout();
    for (final sub in _subscriptions) {
      unawaited(sub.cancel());
    }
    _subscriptions.clear();
    final c = _controller;
    _controller?.removeActivityListener(_onActivityEvent);
    _controller?.removeControlListener(_onControlEventForPip);
    _checkpoints?.dispose();
    _backgroundGuard?.dispose();

    _controller = null;
    _backgroundGuard = null;
    _checkpoints = null;
    _streamsBound = false;

    if (c != null) {
      unawaited(() async {
        try {
          await c.pause();
        } catch (_) {}
        try {
          await c.dispose();
        } catch (_) {}
      }());
    }

    if (TvForm.active.value) {
      unawaited(lockTvChrome());
      return;
    }
    try {
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
      ]);
      VeeTheme.syncSystemUi(
        mode: SystemUiMode.edgeToEdge,
        brightness:
            VeeTheme.currentBrightness ??
            WidgetsBinding.instance.platformDispatcher.platformBrightness,
      );
    } catch (_) {}
  }
}

class _ResolveAhead {
  _ResolveAhead(this.pageUrl, this.result, this.cancel) : _at = DateTime.now();

  static const _ttl = Duration(minutes: 30);

  final String pageUrl;
  final Future<String> result;
  final SpiderCancelToken cancel;
  final DateTime _at;

  bool matches(String url) =>
      url == pageUrl && DateTime.now().difference(_at) < _ttl;
}

/// 等当前帧结束，保证 NativeVideoPlayer 已挂载后再 initialize。
Future<void> waitForNextFrame() {
  final completer = Completer<void>();
  SchedulerBinding.instance.addPostFrameCallback((_) {
    if (!completer.isCompleted) completer.complete();
  });
  return completer.future;
}
