import 'dart:async';
import 'dart:math' as math;
import 'package:better_native_video_player/better_native_video_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import 'package:vee/core/enums/loading_size.dart';
import 'package:vee/core/enums/loading_type.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/features/play/models/play_state.dart';
import 'package:vee/features/play/providers/play_provider.dart';
import 'package:vee/shared/widgets/shape_loading.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:volume_controller/volume_controller.dart';

/// 播放器手势层（日常改手势只动这个文件）。
///
/// 通过 [NativeVideoPlayer.gestureBuilder] 挂到插件内部，全屏/藏栏都可用：
/// 1. 单击：显示/隐藏控制栏
/// 2. 双击：播放/暂停
/// 3. 左右滑：快进/快退
/// 4. 左半屏上下滑：亮度；右半屏上下滑：音量
/// 5. 长按：最高倍速（松手恢复）
class PlayGestures extends ConsumerStatefulWidget {
  const PlayGestures({
    super.key,
    required this.controller,
    required this.bridge,
  });

  final NativeVideoPlayerController controller;
  final OverlayGestureBridge bridge;

  @override
  ConsumerState<PlayGestures> createState() => _PlayGesturesState();
}

enum _DragKind { none, seek, brightness, volume }

class _PlayGesturesState extends ConsumerState<PlayGestures> {
  _DragKind _dragKind = _DragKind.none;

  // seek
  double _seekDx = 0;
  Duration _seekBase = Duration.zero;
  Duration _seekTarget = Duration.zero;

  // brightness / volume
  double _verticalBase = 0;
  double _verticalValue = 0;
  bool _showVerticalHud = false;
  bool _verticalIsBrightness = true;

  /// 真正卡住才显示；短暂 buffering（含缓冲区内 seek）不闪一下
  bool _showBufferingUi = false;
  Timer? _bufferingDelayTimer;
  static const _bufferingUiDelay = Duration(milliseconds: 400);

  @override
  void initState() {
    super.initState();
    // 手势调音量时隐藏系统音量条，用我们自己的 HUD
    VolumeController.instance.showSystemUI = false;
  }

  @override
  void dispose() {
    _bufferingDelayTimer?.cancel();
    super.dispose();
  }

  void _syncBufferingUi(PlayState playState) {
    // 切集/解析：立刻显示（build 里用 showVideoLoading）
    // 拖动预览中：只显示时间预览，不叠 PointLoading
    // isBuffering 已排除暂停后的假 stall（缓存内 seek 仍会报 buffering）
    // 播放中卡住：延迟显示，避免缓冲区内 seek 闪一下
    final wantBuffering =
        playState.isBuffering &&
        !playState.showVideoLoading &&
        !playState.showSeekPreview;

    if (!wantBuffering) {
      _bufferingDelayTimer?.cancel();
      _bufferingDelayTimer = null;
      if (_showBufferingUi && mounted) {
        setState(() => _showBufferingUi = false);
      }
      return;
    }

    if (_showBufferingUi || _bufferingDelayTimer != null) return;
    _bufferingDelayTimer = Timer(_bufferingUiDelay, () {
      _bufferingDelayTimer = null;
      if (!mounted) return;
      final s = ref.read(playProvider);
      if (s.isBuffering && !s.showVideoLoading && !s.showSeekPreview) {
        setState(() => _showBufferingUi = true);
      }
    });
  }

  Future<void> _togglePlayPause() async {
    final c = widget.controller;
    if (c.activityState.isPlaying) {
      await c.pause();
    } else {
      await c.play();
    }
    widget.bridge.bumpHideTimer();
  }

  void _onTap() => widget.bridge.toggleOverlay();

  void _onLongPressStart(LongPressStartDetails details) {
    // 拖动亮度/音量/seek 时不触发倍速
    if (_dragKind != _DragKind.none) return;
    ref.read(playProvider.notifier).startFastForward();
  }

  void _onLongPressEnd(LongPressEndDetails details) {
    ref.read(playProvider.notifier).stopFastForward();
    widget.bridge.bumpHideTimer();
  }

  void _onLongPressCancel() {
    ref.read(playProvider.notifier).stopFastForward();
  }

  void _onHorizontalDragStart(DragStartDetails details) {
    final duration = widget.controller.duration;
    if (duration.inMilliseconds <= 0) return;
    _dragKind = _DragKind.seek;
    _seekDx = 0;
    _seekBase = widget.controller.currentPosition;
    _seekTarget = _seekBase;
    ref
        .read(playProvider.notifier)
        .startSeek(_seekBase.inMilliseconds.toDouble());
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    if (_dragKind != _DragKind.seek) return;
    final duration = widget.controller.duration;
    if (duration.inMilliseconds <= 0) return;
    _seekDx += details.delta.dx;
    // 约每像素 80ms
    final deltaMs = (_seekDx * 80).round();
    final targetMs = (_seekBase.inMilliseconds + deltaMs).clamp(
      0,
      duration.inMilliseconds,
    );
    _seekTarget = Duration(milliseconds: targetMs);
    ref.read(playProvider.notifier).startSeek(targetMs.toDouble());
  }

  Future<void> _onHorizontalDragEnd(DragEndDetails details) async {
    if (_dragKind != _DragKind.seek) return;
    _dragKind = _DragKind.none;
    await ref
        .read(playProvider.notifier)
        .endSeek(_seekTarget.inMilliseconds.toDouble());
    widget.bridge.bumpHideTimer();
  }

  Future<void> _onVerticalDragStart(DragStartDetails details) async {
    final width = context.size?.width ?? MediaQuery.sizeOf(context).width;
    final isLeft = details.localPosition.dx < width / 2;
    _verticalIsBrightness = isLeft;
    _dragKind = isLeft ? _DragKind.brightness : _DragKind.volume;
    try {
      if (isLeft) {
        _verticalBase = await ScreenBrightness.instance.application;
      } else {
        _verticalBase = await VolumeController.instance.getVolume();
      }
    } catch (_) {
      _verticalBase = isLeft ? 0.5 : 0.5;
    }
    _verticalValue = _verticalBase;
    setState(() => _showVerticalHud = true);
  }

  Future<void> _onVerticalDragUpdate(DragUpdateDetails details) async {
    if (_dragKind != _DragKind.brightness && _dragKind != _DragKind.volume) {
      return;
    }
    final height = context.size?.height ?? MediaQuery.sizeOf(context).height;
    // 上滑增大，下滑减小；整屏高度约对应满量程
    final delta = -details.delta.dy / math.max(height, 1);
    _verticalValue = (_verticalValue + delta).clamp(0.0, 1.0);
    setState(() {});
    try {
      if (_dragKind == _DragKind.brightness) {
        await ScreenBrightness.instance.setApplicationScreenBrightness(
          _verticalValue,
        );
      } else {
        await VolumeController.instance.setVolume(_verticalValue);
      }
    } catch (_) {}
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    _dragKind = _DragKind.none;
    setState(() => _showVerticalHud = false);
    widget.bridge.bumpHideTimer();
  }

  @override
  Widget build(BuildContext context) {
    final playState = ref.watch(playProvider);
    final notifier = ref.read(playProvider.notifier);
    final blockingError = _isBlockingError(playState);
    final showMessage = blockingError || _isTip(playState);
    ref.listen(playProvider, (prev, next) {
      _syncBufferingUi(next);
      // 可重试错误出现时收起控制栏，避免盖住重试按钮；播起来后不再挡
      if (_isBlockingError(next) && widget.bridge.isOverlayVisible()) {
        widget.bridge.toggleOverlay();
      }
    });

    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            // 有可重试错误时，单击只保证错误层可点，不唤出控制栏
            if (blockingError) {
              if (widget.bridge.isOverlayVisible()) {
                widget.bridge.toggleOverlay();
              }
              return;
            }
            _onTap();
          },
          onDoubleTap: _togglePlayPause,
          onLongPressStart: _onLongPressStart,
          onLongPressEnd: _onLongPressEnd,
          onLongPressCancel: _onLongPressCancel,
          onHorizontalDragStart: _onHorizontalDragStart,
          onHorizontalDragUpdate: _onHorizontalDragUpdate,
          onHorizontalDragEnd: _onHorizontalDragEnd,
          onHorizontalDragCancel: () {
            if (_dragKind == _DragKind.seek) {
              unawaited(
                ref
                    .read(playProvider.notifier)
                    .endSeek(_seekTarget.inMilliseconds.toDouble()),
              );
              _dragKind = _DragKind.none;
            }
          },
          onVerticalDragStart: _onVerticalDragStart,
          onVerticalDragUpdate: _onVerticalDragUpdate,
          onVerticalDragEnd: _onVerticalDragEnd,
          onVerticalDragCancel: () {
            _dragKind = _DragKind.none;
            if (_showVerticalHud) {
              setState(() => _showVerticalHud = false);
            }
          },
          child: const SizedBox.expand(),
        ),
        if (playState.isFastForwarding)
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              // 竖屏全屏关闭了 SafeArea，需用 viewPadding 避开挖孔/刘海
              padding: EdgeInsets.only(
                top:
                    MediaQuery.of(context).size.height >
                        MediaQuery.of(context).size.width
                    ? MediaQuery.viewPaddingOf(context).top + 42
                    : 6,
              ),
              child: const _HudChip(
                icon: Icons.fast_forward,
                label: '2倍速播放中',
                showArrowLottie: true,
              ),
            ),
          ),
        if (playState.showSeekPreview)
          Center(
            child: _HudChip(
              icon: Icons.fast_forward,
              label:
                  '${Vee.formatDuration(Duration(milliseconds: playState.seekPos.toInt()))} / ${Vee.formatDuration(widget.controller.duration)}',
            ),
          ),
        // 可重试错误：加载中或已经在播就收起。短暂提示（如「已经是最后一集」）仍显示。
        if (showMessage)
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    playState.errorMessage,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
                if (blockingError)
                  IconButton(
                    onPressed: notifier.reLoadVideo,
                    icon: const Icon(Icons.refresh, color: Colors.white),
                    tooltip: '重试',
                  ),
              ],
            ),
          )
        else if (playState.showVideoLoading)
          const IgnorePointer(
            child: ShapeLoading(
              size: LoadingSize.small,
              type: LoadingType.point,
              backgroundColor: Colors.black,
            ),
          )
        else if (_showBufferingUi)
          const IgnorePointer(
            child: Center(
              child: ShapeLoading(
                size: LoadingSize.small,
                type: LoadingType.point,
                backgroundColor: Colors.transparent,
              ),
            ),
          ),
        if (_showVerticalHud)
          Center(
            child: _HudChip(
              icon: _verticalIsBrightness
                  ? Icons.brightness_6
                  : (_verticalValue <= 0 ? Icons.volume_off : Icons.volume_up),
              label: '${(_verticalValue * 100).round()}%',
              progress: _verticalValue,
            ),
          ),
      ],
    );
  }
}

bool _isBlockingError(PlayState playState) {
  return playState.errorMessage.isNotEmpty &&
      playState.showRefresh &&
      !playState.isPlaying &&
      !playState.showVideoLoading;
}

bool _isTip(PlayState playState) {
  return playState.errorMessage.isNotEmpty && !playState.showRefresh;
}

class _HudChip extends StatelessWidget {
  const _HudChip({
    required this.icon,
    required this.label,
    this.progress,
    this.showArrowLottie = false,
  });

  final IconData icon;
  final String label;
  final double? progress;

  /// 仅长按 2 倍速时显示；滑动 seek / 音量亮度用普通图标
  final bool showArrowLottie;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showArrowLottie)
                  SizedBox(
                    height: 18,
                    width: 18,
                    child: Lottie.asset('assets/lotties/arrow.json'),
                  )
                else
                  Icon(icon, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ],
            ),
            if (progress != null) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: 120,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 3,
                    backgroundColor: Colors.white24,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
