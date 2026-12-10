import 'dart:async';
import 'package:better_native_video_player/better_native_video_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:vee/core/enums/danmaku_area.dart';
import 'package:vee/core/enums/danmaku_speed.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/themes/vee_colors.dart';
import 'package:vee/core/utils/intro_skip_store.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/shared/ui/v_toast.dart';
import 'package:vee/features/cast/providers/cast_provider.dart';
import 'package:vee/features/play/providers/danmaku_session_provider.dart';
import 'package:vee/features/play/providers/play_provider.dart';
import 'package:vee/features/user/providers/user_settings_provider.dart';
import 'package:vee/route.dart';

/// 自定义控制栏。
///
/// 显隐由插件 [NativeVideoPlayer] 负责（含自动隐藏）。
/// 单击显隐 / 双击播放暂停 由 vendored 插件补丁在透明手势层处理，
/// 本 Widget 内不要再放全屏 GestureDetector。
class PlayControlOverlay extends ConsumerStatefulWidget {
  const PlayControlOverlay({super.key, required this.controller});

  final NativeVideoPlayerController controller;

  @override
  ConsumerState<PlayControlOverlay> createState() => _PlayControlOverlayState();
}

class _PlayControlOverlayState extends ConsumerState<PlayControlOverlay> {
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  Duration _buffered = Duration.zero;
  PlayerActivityState _activityState = PlayerActivityState.idle;
  double _speed = 1.0;
  bool _isSeeking = false;
  Duration? _seekTarget;

  List<NativeVideoPlayerQuality> _qualities = const [];
  NativeVideoPlayerQuality? _currentQuality;
  List<NativeVideoPlayerAudioTrack> _audioTracks = const [];

  final List<StreamSubscription<dynamic>> _subs = [];

  static const _btnStyle = ButtonStyle(
    padding: WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 10, vertical: 15),
    ),
    minimumSize: WidgetStatePropertyAll(Size(36, 36)),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    visualDensity: VisualDensity.compact,
  );

  @override
  void initState() {
    super.initState();
    final c = widget.controller;
    _position = c.currentPosition;
    _duration = c.duration;
    _buffered = c.bufferedPosition;
    _activityState = c.activityState;
    _speed = c.speed;

    c.addActivityListener(_onActivity);
    c.addControlListener(_onControl);

    _qualities = List<NativeVideoPlayerQuality>.from(c.qualities);
    if (_qualities.isNotEmpty) {
      _currentQuality = _qualities.firstWhere(
        (q) => q.isAuto,
        orElse: () => _qualities.first,
      );
    }
    unawaited(_refreshAudioTracks());

    _subs.add(
      c.bufferedPositionStream.listen((v) {
        if (!mounted || _isSeeking) return;
        setState(() => _buffered = v);
      }),
    );
    _subs.add(
      c.speedStream.listen((v) {
        if (!mounted) return;
        setState(() => _speed = v);
      }),
    );
    _subs.add(
      c.qualitiesStream.listen((list) {
        if (!mounted) return;
        setState(() {
          _qualities = List<NativeVideoPlayerQuality>.from(list);
          if (_currentQuality == null && _qualities.isNotEmpty) {
            _currentQuality = _qualities.firstWhere(
              (q) => q.isAuto,
              orElse: () => _qualities.first,
            );
          }
        });
      }),
    );
    _subs.add(
      c.qualityChangedStream.listen((q) {
        if (!mounted) return;
        setState(() => _currentQuality = q);
      }),
    );
  }

  @override
  void dispose() {
    widget.controller.removeActivityListener(_onActivity);
    widget.controller.removeControlListener(_onControl);
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  void _onActivity(PlayerActivityEvent event) {
    if (!mounted) return;
    setState(() => _activityState = event.state);
  }

  void _onControl(PlayerControlEvent event) {
    if (!mounted) return;
    if (event.state == PlayerControlState.timeUpdated) {
      final pos = widget.controller.currentPosition;
      if (_seekTarget != null) {
        if ((pos.inMilliseconds - _seekTarget!.inMilliseconds).abs() < 200) {
          setState(() {
            _isSeeking = false;
            _seekTarget = null;
            _position = pos;
            _duration = widget.controller.duration;
          });
        }
        return;
      }
      if (!_isSeeking) {
        setState(() {
          _position = pos;
          _duration = widget.controller.duration;
        });
      }
    } else if (event.state == PlayerControlState.qualityChanged) {
      final raw = event.data?['quality'];
      if (raw is Map) {
        setState(() {
          _currentQuality = NativeVideoPlayerQuality.fromMap(raw);
        });
      }
      final list = event.data?['qualities'];
      if (list is List) {
        setState(() {
          _qualities = list
              .whereType<Map>()
              .map(NativeVideoPlayerQuality.fromMap)
              .toList();
        });
      }
    } else if (event.state == PlayerControlState.audioTrackChanged) {
      unawaited(_refreshAudioTracks());
    } else if (event.state == PlayerControlState.fullscreenEntered ||
        event.state == PlayerControlState.fullscreenExited ||
        event.state == PlayerControlState.pipStarted ||
        event.state == PlayerControlState.pipStopped) {
      setState(() {});
      if (event.state == PlayerControlState.fullscreenEntered) {
        unawaited(_refreshAudioTracks());
      }
    }
  }

  Future<void> _refreshAudioTracks() async {
    try {
      final tracks = await widget.controller.getAvailableAudioTracks();
      if (!mounted) return;
      setState(() => _audioTracks = tracks);
    } catch (_) {}
  }

  String _qualityLabel(NativeVideoPlayerQuality q) {
    if (q.isAuto) return '自动';
    if (q.height != null && q.height! > 0) return '${q.height}p';
    final label = q.label.trim();
    if (label.isEmpty) return '画质';
    if (label.toLowerCase() == 'auto') return '自动';
    return label;
  }

  String _audioLabel(NativeVideoPlayerAudioTrack t) {
    final listIndex = _audioTracks.indexWhere((e) => e.index == t.index);
    final ordinal = (listIndex >= 0 ? listIndex : t.index) + 1;

    final rawName = t.displayName.trim();
    final lang = t.language.trim().toLowerCase();
    final lowerName = rawName.toLowerCase();

    // 立体声 / 解说 / 描述音轨等常见标签
    if (_looksLikeStereo(lowerName) || _looksLikeStereo(lang)) {
      return _audioTracks.length <= 1 ? '立体声' : '立体声$ordinal';
    }
    if (lowerName.contains('comment') ||
        lowerName.contains('commentary') ||
        lowerName.contains('解说')) {
      return '解说音轨$ordinal';
    }
    if (lowerName.contains('description') ||
        lowerName.contains('narrat') ||
        lowerName.contains('描述')) {
      return '描述音轨$ordinal';
    }

    final langZh = _languageToZh(lang);
    if (langZh != null) {
      // 多条同语言时加序号区分
      final sameLangCount = _audioTracks
          .where((e) => e.language.trim().toLowerCase() == lang)
          .length;
      return sameLangCount > 1 ? '$langZh$ordinal' : langZh;
    }

    // displayName 若只是 und / unknown / 语言码，不当作可读名
    if (rawName.isNotEmpty && !_isBareLanguageCode(lowerName)) {
      return rawName;
    }

    return '音轨$ordinal';
  }

  bool _looksLikeStereo(String s) =>
      s.contains('stereo') ||
      s.contains('立体') ||
      s == '2.0' ||
      s.contains('2ch');

  bool _isOpaqueAudioCode(String s) =>
      s.isEmpty ||
      s == 'und' ||
      s == 'undefined' ||
      s == 'unknown' ||
      s == 'null' ||
      s == 'zxx' ||
      s == 'mul';

  /// ISO 语言码 → 通俗中文；无法识别返回 null（走「音轨N」）
  String? _languageToZh(String code) {
    if (code.isEmpty || _isOpaqueAudioCode(code)) return null;
    final primary = code.split(RegExp(r'[-_]')).first.toLowerCase();
    const map = <String, String>{
      'zh': '中文',
      'cmn': '中文',
      'yue': '粤语',
      'en': '英语',
      'ja': '日语',
      'ko': '韩语',
      'fr': '法语',
      'de': '德语',
      'es': '西班牙语',
      'pt': '葡萄牙语',
      'ru': '俄语',
      'th': '泰语',
      'vi': '越南语',
      'id': '印尼语',
      'ms': '马来语',
      'hi': '印地语',
      'ar': '阿拉伯语',
      'it': '意大利语',
      'tr': '土耳其语',
    };
    return map[code.toLowerCase()] ?? map[primary];
  }

  bool _isBareLanguageCode(String s) {
    if (_isOpaqueAudioCode(s)) return true;
    // en / zh-cn 这类原始码不当作最终展示名
    return RegExp(
      r'^[a-z]{2,3}([-_][a-z0-9]+)*$',
      caseSensitive: false,
    ).hasMatch(s);
  }

  Future<void> _pickQuality() async {
    var list = _qualities;
    if (list.isEmpty) {
      list = List<NativeVideoPlayerQuality>.from(widget.controller.qualities);
      if (list.isNotEmpty && mounted) {
        setState(() => _qualities = list);
      }
    }
    if (list.isEmpty) {
      _toast('当前片源无可选画质');
      return;
    }

    final selected = await _showPickSheet<NativeVideoPlayerQuality>(
      title: '画质',
      items: list,
      labelOf: _qualityLabel,
      isSelected: (q) =>
          _currentQuality != null &&
          (identical(q, _currentQuality) ||
              (q.isAuto && _currentQuality!.isAuto) ||
              (q.url == _currentQuality!.url &&
                  q.label == _currentQuality!.label)),
    );
    if (selected == null || !mounted) return;
    await widget.controller.setQuality(selected);
    if (!mounted) return;
    setState(() => _currentQuality = selected);
  }

  Future<void> _pickAudioTrack() async {
    await _refreshAudioTracks();
    if (!mounted) return;
    if (_audioTracks.length <= 1) {
      _toast(_audioTracks.isEmpty ? '当前片源无多音轨' : '当前仅一条音轨');
      return;
    }

    final selected = await _showPickSheet<NativeVideoPlayerAudioTrack>(
      title: '音轨',
      items: _audioTracks,
      labelOf: _audioLabel,
      isSelected: (t) => t.isSelected,
    );
    if (selected == null || !mounted) return;
    await widget.controller.setAudioTrack(selected);
    await _refreshAudioTracks();
  }

  void _toast(String message) {
    VToast.show(context, message: message, duration: const Duration(seconds: 2));
  }

  Future<T?> _showPickSheet<T>({
    required String title,
    required List<T> items,
    required String Function(T) labelOf,
    required bool Function(T) isSelected,
  }) {
    final accent = Theme.of(context).colorScheme.primary;
    final overlay = VeeColors.of(context).playerOverlay;
    return showModalBottomSheet<T>(
      context: context,
      backgroundColor: overlay,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusPanel),
        ),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final selected = isSelected(item);
                    return ListTile(
                      dense: true,
                      title: Text(
                        labelOf(item),
                        style: TextStyle(
                          color: selected ? accent : Colors.white,
                          fontSize: 14,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                      trailing: selected
                          ? Icon(Icons.check, color: accent, size: 18)
                          : null,
                      onTap: () => Navigator.pop(ctx, item),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  String _fmt(Duration d) => Vee.formatDuration(d);

  Duration? _introSkipForCurrentVideo() {
    final playState = ref.read(playProvider);
    final site = playState.siteForSave;
    final video = playState.videoForSave;
    if (site == null || video == null) return null;
    return IntroSkipStore.get(site.key, '${video.vodId}');
  }

  Future<void> _editIntroSkip() async {
    final playState = ref.read(playProvider);
    final site = playState.siteForSave;
    final video = playState.videoForSave;
    if (site == null || video == null) return;

    final videoId = '${video.vodId}';
    final existing = IntroSkipStore.get(site.key, videoId);
    final seed = existing ?? _position;

    final result = await showGeneralDialog<Duration?>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '关闭',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (ctx, anim, secondary) {
        return SafeArea(
          child: Center(
            child: _IntroSkipPicker(
              initial: seed,
              currentPosition: _position,
              canClear: existing != null,
              maxDuration: _duration > Duration.zero ? _duration : null,
            ),
          ),
        );
      },
      transitionBuilder: (ctx, anim, secondary, child) {
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1).animate(anim),
            child: child,
          ),
        );
      },
    );

    if (result == null) return;

    if (result <= Duration.zero) {
      await IntroSkipStore.clear(site.key, videoId);
    } else {
      await IntroSkipStore.set(site.key, videoId, result);
    }
    if (mounted) setState(() {});
  }

  void _togglePlay() {
    if (_activityState.isPlaying) {
      widget.controller.pause();
    } else {
      widget.controller.play();
    }
  }

  @override
  Widget build(BuildContext context) {
    final playState = ref.watch(playProvider);
    final notifier = ref.read(playProvider.notifier);
    final fullscreen = widget.controller.isFullScreen;
    final size = MediaQuery.sizeOf(context);
    final isPortrait = size.height >= size.width;

    // 中间透明区不拦截手势，让下层 PlayGestures 能收到单击/滑动。
    Widget stack = Stack(
      fit: StackFit.expand,
      children: [
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xB3000000),
                  Colors.transparent,
                  Colors.transparent,
                  Color(0xBF000000),
                ],
                stops: [0.0, 0.22, 0.72, 1.0],
              ),
            ),
            child: SizedBox.expand(),
          ),
        ),

        // 错误信息已移至 PlayGestures，不随控制栏显隐
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _buildTopBar(
            fullscreen: fullscreen,
            isPortrait: isPortrait,
            playStateTitle: () {
              final name = playState.videoForSave?.vodName ?? '';
              final ep = playState.currentUrl?.name ?? '';
              return '$name $ep'.trim();
            }(),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: fullscreen
              ? (isPortrait
                    ? _buildPortraitFullscreenBottom(notifier)
                    : _buildLandscapeFullscreenBottom(notifier))
              : _buildInlineBottom(notifier),
        ),
      ],
    );

    // 沉浸式全屏时 padding 多为 0，SafeArea 无效；竖屏用 viewPadding 避开挖孔。
    // 横屏不加左右 inset，避免画面被挤出单侧黑边。
    if (fullscreen && isPortrait) {
      final vp = MediaQuery.viewPaddingOf(context);
      return Padding(
        padding: EdgeInsets.only(top: vp.top, bottom: vp.bottom),
        child: stack,
      );
    }
    return stack;
  }

  /// 顶栏：返回 + 投屏
  Widget _buildTopBar({
    required bool fullscreen,
    required bool isPortrait,
    required String playStateTitle,
  }) {
    return Row(
      children: [
        const SizedBox(width: 15),
        IconButton(
          style: _btnStyle,
          icon: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
          onPressed: () {
            if (fullscreen) {
              widget.controller.exitFullScreen();
            } else {
              Navigator.maybePop(context);
            }
          },
        ),

        // if (!isPortrait)
        //   Expanded(
        //     child: Text(
        //       playStateTitle,
        //       maxLines: 1,
        //       overflow: TextOverflow.ellipsis,
        //       style: const TextStyle(
        //         color: Colors.white,
        //         fontSize: 13,
        //         fontWeight: FontWeight.w600,
        //       ),
        //     ),
        //   )
        // else
        //   const Spacer(),
        Expanded(
          child: Text(
            playStateTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (!isPortrait)
          StreamBuilder(
            stream: Stream.periodic(const Duration(seconds: 1)),
            builder: (context, snapshot) {
              return Text(
                Vee.formatTime(DateTime.now()),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              );
            },
          ),
        const SizedBox(width: 20),
        IconButton(
          style: _btnStyle,
          onPressed: () async {
            final playState = ref.read(playProvider);
            final site = playState.siteForSave;
            final video = playState.videoForSave;
            final list = playState.playUrlList;
            if (site == null || video == null || list.isEmpty) return;

            // 必须用 rootNavigator，且在退出全屏前就拿到 NavigatorState：
            // Dart 全屏是 root 上的一层路由，若先 push 投屏再 exit，
            // exit 的 pop 会误关掉投屏页。
            final navigator = Navigator.of(context, rootNavigator: true);
            final args = <String, dynamic>{
              'site': site,
              'video': video,
              'playUrlList': list,
              'playUrlMap': playState.playUrlsMap,
              'currentIndex': playState.currentVideoIndex,
              'position': playState.position,
            };

            try {
              await widget.controller.pause();
            } catch (_) {}

            if (widget.controller.isFullScreen) {
              await widget.controller.exitFullScreen();
              // 等全屏路由真正 pop 掉再 push，避免竞争
              await waitForNextFrame();
              await waitForNextFrame();
            }

            final result = await navigator.pushNamed(
              AppRoute.cast,
              arguments: args,
            );
            if (!mounted) return;
            if (result is Map) {
              final index = result['videoIndex'];
              final posMs = result['positionMs'];
              if (index is int) {
                final casting = ref.read(castingActiveProvider);
                ref
                    .read(playProvider.notifier)
                    .applyCastBookmark(
                      videoIndex: index,
                      position: Duration(
                        milliseconds: posMs is int ? posMs : 0,
                      ),
                      loadMedia: !casting,
                    );
              }
            }
          },
          icon: const Icon(Icons.airplay, size: 18, color: Colors.white),
        ),

        const SizedBox(width: 15),
      ],
    );
  }

  /// 竖屏非全屏：播放 + 全屏
  Widget _buildInlineBottom(PlayNotifier notifier) {
    return Row(
      children: [
        IconButton(
          style: _btnStyle,
          icon: Icon(
            _activityState.isPlaying ? Icons.pause : Icons.play_arrow,
            color: Colors.white,
          ),
          onPressed: _togglePlay,
        ),
        Expanded(child: _buildSlider()),
        _danmakuToggleBtn(),
        _danmakuSettingBtn(),
        IconButton(
          style: _btnStyle,
          icon: const Icon(Icons.fullscreen, color: Colors.white),
          onPressed: notifier.toggleFullScreen,
        ),
      ],
    );
  }

  /// 竖屏全屏底栏 3 行：时间 / 进度条 / 操作
  Widget _buildPortraitFullscreenBottom(PlayNotifier notifier) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${_fmt(_position)} / ${_fmt(_duration)}',
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ),
          ),
          const SizedBox(height: 4),
          _buildSlider(),
          Row(
            children: [
              _iconBtn(Icons.skip_previous, notifier.prevVideo, tooltip: '上一集'),
              _iconBtn(
                _activityState.isPlaying ? Icons.pause : Icons.play_arrow,
                _togglePlay,
              ),
              _iconBtn(Icons.skip_next, notifier.nextVideo, tooltip: '下一集'),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _textBtn('刷新', notifier.reLoadVideo),
                      _textBtn(() {
                        final intro = _introSkipForCurrentVideo();
                        return intro == null ? '片头' : _fmt(intro);
                      }(), _editIntroSkip),
                      _danmakuToggleBtn(),
                      _danmakuSettingBtn(),
                    ],
                  ),
                ),
              ),
              _textBtn('${_speed}x', () async {
                await notifier.changePlaybackSpeed();
                if (mounted) {
                  setState(() => _speed = ref.read(playProvider).playbackSpeed);
                }
              }),
              _iconBtn(Icons.fullscreen_exit, notifier.toggleFullScreen),
            ],
          ),
        ],
      ),
    );
  }

  /// 横屏全屏底栏 2 行：进度条 / 操作（含时间）
  Widget _buildLandscapeFullscreenBottom(PlayNotifier notifier) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 18, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: _buildSlider(),
          ),
          // const SizedBox(height: 4),
          Row(
            children: [
              _iconBtn(Icons.skip_previous, notifier.prevVideo, tooltip: '上一集'),
              _iconBtn(
                _activityState.isPlaying ? Icons.pause : Icons.play_arrow,
                _togglePlay,
              ),
              _iconBtn(Icons.skip_next, notifier.nextVideo, tooltip: '下一集'),
              const SizedBox(width: 4),
              Text(
                '${_fmt(_position)}/${_fmt(_duration)}',
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(width: 10),
                      _textBtn('刷新', notifier.reLoadVideo),
                      _textBtn(() {
                        final intro = _introSkipForCurrentVideo();
                        return intro == null ? '片头' : _fmt(intro);
                      }(), _editIntroSkip),
                      _textBtn('画质', _pickQuality),
                      _textBtn(() {
                        final selected = _audioTracks.where(
                          (t) => t.isSelected,
                        );
                        if (selected.isNotEmpty) {
                          return _audioLabel(selected.first);
                        }
                        if (_audioTracks.length == 1) {
                          return _audioLabel(_audioTracks.first);
                        }
                        return '音轨';
                      }(), _pickAudioTrack),
                      _danmakuToggleBtn(),
                      _danmakuSettingBtn(),
                    ],
                  ),
                ),
              ),
              _textBtn('${_speed}x', () async {
                await notifier.changePlaybackSpeed();
                if (mounted) {
                  setState(() => _speed = ref.read(playProvider).playbackSpeed);
                }
              }),
              _iconBtn(Icons.fullscreen_exit, notifier.toggleFullScreen),
            ],
          ),
        ],
      ),
    );
  }

  Widget _danmakuToggleBtn() {
    final enabled =
        ref.watch(userSettingsProvider).value?.danmakuEnabled ?? false;
    return _svgBtn(
      enabled ? 'assets/icons/danmu-on.svg' : 'assets/icons/danmu-off.svg',
      () {
        ref.read(userSettingsProvider.notifier).setDanmakuEnabled(!enabled);
      },
      tooltip: enabled ? '关闭弹幕' : '开启弹幕',
    );
  }

  Widget _danmakuSettingBtn() {
    return _svgBtn(
      'assets/icons/danmu-setting.svg',
      _openDanmakuSettings,
      tooltip: '弹幕设置',
    );
  }

  Future<void> _openDanmakuSettings() async {
    final overlay = VeeColors.of(context).playerOverlay;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: overlay,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width,
        maxHeight: MediaQuery.sizeOf(context).height * 0.72,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusPanel),
        ),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Consumer(
            builder: (context, ref, _) {
              final session = ref.watch(danmakuSessionProvider);
              final settings = ref.watch(userSettingsProvider).value;
              final area = settings?.danmakuArea ?? DanmakuArea.p50;
              final speed = settings?.danmakuSpeed ?? DanmakuSpeed.standard;
              final fontMin = settings?.danmakuFontSizeMin ?? 10;
              final fontSize = (settings?.danmakuFontSize ?? 14).clamp(
                fontMin,
                20,
              );
              final accent = Theme.of(context).colorScheme.primary;
              Widget groupTitle(String text) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                  child: Text(
                    text,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }

              Widget option({
                required String label,
                required bool selected,
                required VoidCallback onTap,
                String? subtitle,
                int maxLines = 1,
              }) {
                final wrap = maxLines > 1;
                return ListTile(
                  dense: !wrap,
                  isThreeLine: wrap && subtitle != null,
                  title: Text(
                    label,
                    maxLines: maxLines,
                    softWrap: wrap,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? accent : Colors.white,
                      fontSize: 14,
                      height: wrap ? 1.35 : null,
                      fontWeight: selected
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                  subtitle: subtitle == null
                      ? null
                      : Text(
                          subtitle,
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                  trailing: selected
                      ? Icon(Icons.check, color: accent, size: 18)
                      : null,
                  onTap: onTap,
                );
              }

              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
                      child: Text(
                        '弹幕设置',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    groupTitle('显示区域  ${area.percent}%'),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: accent,
                          thumbColor: accent,
                          overlayColor: accent.withValues(alpha: 0.16),
                          inactiveTrackColor: Colors.white24,
                        ),
                        child: Slider(
                          min: 25,
                          max: 100,
                          divisions: 3,
                          label: '${area.percent}%',
                          value: area.percent.toDouble(),
                          onChanged: (v) => ref
                              .read(userSettingsProvider.notifier)
                              .setDanmakuArea(
                                DanmakuArea.fromPercent(v.round()),
                              ),
                        ),
                      ),
                    ),
                    groupTitle('字体大小  $fontSize'),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: accent,
                          thumbColor: accent,
                          overlayColor: accent.withValues(alpha: 0.16),
                          inactiveTrackColor: Colors.white24,
                        ),
                        child: Slider(
                          min: fontMin.toDouble().clamp(8, 19),
                          max: 20,
                          divisions: (20 - fontMin).clamp(1, 20),
                          label: '$fontSize',
                          value: fontSize.toDouble().clamp(
                            fontMin.toDouble(),
                            20,
                          ),
                          onChanged: (v) => ref
                              .read(userSettingsProvider.notifier)
                              .setDanmakuFontSize(v.round()),
                        ),
                      ),
                    ),
                    groupTitle('滚动速度'),
                    for (final item in DanmakuSpeed.values)
                      option(
                        label: item.label,
                        selected: item == speed,
                        onTap: () => ref
                            .read(userSettingsProvider.notifier)
                            .setDanmakuSpeed(item),
                      ),
                    if (session.loading || session.sources.isNotEmpty) ...[
                      groupTitle('弹幕源（默认条数最多）'),
                      if (session.loading)
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 8, 16, 12),
                          child: Text(
                            '正在匹配弹幕源…',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 13,
                            ),
                          ),
                        )
                      else
                        for (var i = 0; i < session.sources.length; i++)
                          option(
                            label: session.sources[i].label,
                            subtitle: '${session.sources[i].count}条',
                            maxLines: 2,
                            selected: i == session.selectedIndex,
                            onTap: () => ref
                                .read(danmakuSessionProvider.notifier)
                                .selectSource(i),
                          ),
                    ],
                    const SizedBox(height: 8),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _svgBtn(String asset, VoidCallback onPressed, {String? tooltip}) {
    final btn = Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
          child: SvgPicture.asset(
            asset,
            width: 22,
            height: 22,
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
          ),
        ),
      ),
    );
    if (tooltip == null || tooltip.isEmpty) return btn;
    return Tooltip(message: tooltip, child: btn);
  }

  Widget _iconBtn(IconData icon, VoidCallback onPressed, {String? tooltip}) {
    return IconButton(
      style: _btnStyle,
      tooltip: tooltip,
      icon: Icon(icon, color: Colors.white, size: 22),
      onPressed: onPressed,
    );
  }

  Widget _textBtn(String label, VoidCallback onPressed) {
    return TextButton(
      style: _btnStyle,
      onPressed: onPressed,
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
    );
  }

  Widget _buildSlider() {
    final maxMs = _duration.inMilliseconds > 0
        ? _duration.inMilliseconds.toDouble()
        : 1.0;
    final accent = Theme.of(context).colorScheme.primary;
    return SliderTheme(
      data: SliderThemeData(
        trackHeight: 3,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 8),
        activeTrackColor: accent,
        inactiveTrackColor: Colors.white24,
        secondaryActiveTrackColor: Colors.white70,
        thumbColor: Colors.white,
      ),
      child: Slider(
        value: _position.inMilliseconds.toDouble().clamp(0, maxMs),
        secondaryTrackValue: _buffered.inMilliseconds.toDouble().clamp(
          0,
          maxMs,
        ),
        min: 0,
        max: maxMs,
        onChangeStart: (v) {
          setState(() {
            _isSeeking = true;
            _position = Duration(milliseconds: v.toInt());
          });
        },
        onChanged: (v) {
          if (_isSeeking) {
            setState(() => _position = Duration(milliseconds: v.toInt()));
          }
        },
        onChangeEnd: (v) {
          final target = Duration(milliseconds: v.toInt());
          setState(() {
            _seekTarget = target;
            _position = target;
          });
          widget.controller.seekTo(target);
        },
      ),
    );
  }
}

class _IntroSkipPicker extends StatefulWidget {
  const _IntroSkipPicker({
    required this.initial,
    required this.currentPosition,
    required this.canClear,
    this.maxDuration,
  });

  final Duration initial;
  final Duration currentPosition;
  final bool canClear;
  final Duration? maxDuration;

  @override
  State<_IntroSkipPicker> createState() => _IntroSkipPickerState();
}

class _IntroSkipPickerState extends State<_IntroSkipPicker> {
  late Duration _value;

  @override
  void initState() {
    super.initState();
    _value = widget.initial < Duration.zero ? Duration.zero : widget.initial;
  }

  String get _label {
    final d = _value;
    String two(int n) => n.toString().padLeft(2, '0');
    if (d.inHours > 0) {
      return '${two(d.inHours)}:${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}';
    }
    return '${two(d.inMinutes)}:${two(d.inSeconds.remainder(60))}';
  }

  void _adjust(Duration delta) {
    var next = _value + delta;
    if (next < Duration.zero) next = Duration.zero;
    final max = widget.maxDuration;
    if (max != null && max > Duration.zero && next > max) next = max;
    setState(() => _value = next);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLandscape =
        MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height;

    return Material(
      color: scheme.surfaceContainerLow,
      elevation: 8,
      borderRadius: AppTokens.borderPanel,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isLandscape ? 420 : 340,
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '设置片头时间',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                '仅对本视频生效，切集将从此时间开始播放',
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              Text(
                _label,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _StepBtn(
                    label: '-30s',
                    onTap: () => _adjust(const Duration(seconds: -30)),
                  ),
                  _StepBtn(
                    label: '-10s',
                    onTap: () => _adjust(const Duration(seconds: -10)),
                  ),
                  _StepBtn(
                    label: '-1s',
                    onTap: () => _adjust(const Duration(seconds: -1)),
                  ),
                  _StepBtn(
                    label: '+1s',
                    onTap: () => _adjust(const Duration(seconds: 1)),
                  ),
                  _StepBtn(
                    label: '+10s',
                    onTap: () => _adjust(const Duration(seconds: 10)),
                  ),
                  _StepBtn(
                    label: '+30s',
                    onTap: () => _adjust(const Duration(seconds: 30)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => setState(() {
                    var next = widget.currentPosition;
                    if (next < Duration.zero) next = Duration.zero;
                    final max = widget.maxDuration;
                    if (max != null && max > Duration.zero && next > max) {
                      next = max;
                    }
                    _value = next;
                  }),
                  icon: const Icon(Icons.my_location, size: 18),
                  label: const Text('使用当前播放进度'),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (widget.canClear)
                    TextButton(
                      onPressed: () => Navigator.pop(context, Duration.zero),
                      child: const Text('清除'),
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 4),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, _value),
                    child: const Text('保存'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepBtn extends StatelessWidget {
  const _StepBtn({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonal(
      style: FilledButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        minimumSize: const Size(56, 40),
      ),
      onPressed: onTap,
      child: Text(label),
    );
  }
}
