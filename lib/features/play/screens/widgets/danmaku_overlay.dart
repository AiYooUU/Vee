import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:better_native_video_player/better_native_video_player.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/enums/danmaku_area.dart';
import 'package:vee/core/enums/danmaku_speed.dart';
import 'package:vee/core/models/danmaku_comment.dart';
import 'package:vee/core/utils/danmaku_api.dart';
import 'package:vee/features/play/providers/danmaku_session_provider.dart';
import 'package:vee/features/play/providers/play_provider.dart';
import 'package:vee/features/user/providers/user_settings_provider.dart';

/// 播放器弹幕层。挂在 gestureBuilder 内，控制栏隐藏时仍可见、全屏同样生效。
///
/// 绘制对齐 canvas_danmaku：文字在 UI 线程 `toImageSync` 成 [ui.Image]，
/// CustomPainter 每帧只 `drawImageRect`。轨道分配是纯数据；已有图层时大列表
/// 才走 isolate。全屏是新的 overlay 树，冷启动必须同步铺当前屏，否则会空窗。
class DanmakuOverlay extends ConsumerStatefulWidget {
  const DanmakuOverlay({super.key, required this.controller});

  final NativeVideoPlayerController controller;

  @override
  ConsumerState<DanmakuOverlay> createState() => _DanmakuOverlayState();
}

class _DanmakuOverlayState extends ConsumerState<DanmakuOverlay> {
  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(
      userSettingsProvider.select((s) {
        final v = s.value;
        return (
          v?.danmakuEnabled ?? false,
          v?.danmakuArea ?? DanmakuArea.p50,
          v?.danmakuSpeed ?? DanmakuSpeed.standard,
          v?.danmakuFontSize ?? 14,
          v?.danmakuFontSizeMin ?? 10,
          v?.danmakuApiUrl ?? '',
        );
      }),
    );
    final enabled = settings.$1;
    final area = settings.$2;
    final danmakuSpeed = settings.$3;
    final fontMin = settings.$5;
    final fontSize = settings.$4.clamp(fontMin, 20).toDouble();
    final apiUrl = settings.$6;
    final title = ref.watch(
      playProvider.select((s) => s.videoForSave?.vodName?.trim() ?? ''),
    );
    final episodeName = ref.watch(
      playProvider.select((s) => s.currentUrl?.name.trim() ?? ''),
    );
    final episodeIndex = ref.watch(
      playProvider.select((s) => s.currentVideoIndex),
    );
    final episode = DanmakuApi.episodeNumber(episodeName) != null
        ? episodeName
        : '第${episodeIndex + 1}集';
    final session = ref.watch(danmakuSessionProvider);

    final nextKey = enabled && title.isNotEmpty
        ? '${DanmakuApi.normalizeBase(apiUrl)}|$title|$episode'
        : '';
    if (nextKey != session.fetchKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(
          ref.read(danmakuSessionProvider.notifier).ensureLoaded(
                enabled: enabled,
                apiUrl: apiUrl,
                title: title,
                episode: episode,
              ),
        );
      });
    }

    final comments = session.comments;
    if (comments.isEmpty && !session.showTip) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      ignoring: true,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (comments.isNotEmpty)
            _DanmakuStage(
              controller: widget.controller,
              comments: comments,
              sourceId: session.selected?.id ?? '',
              area: area,
              danmakuSpeed: danmakuSpeed,
              fontSize: fontSize,
            ),
          if (session.showTip && session.tipText.isNotEmpty)
            Align(
              alignment: const Alignment(0, 0.58),
              child: _DanmakuFetchTip(text: session.tipText),
            ),
        ],
      ),
    );
  }
}

class _DanmakuStage extends StatefulWidget {
  const _DanmakuStage({
    required this.controller,
    required this.comments,
    required this.sourceId,
    required this.area,
    required this.danmakuSpeed,
    required this.fontSize,
  });

  final NativeVideoPlayerController controller;
  final List<DanmakuComment> comments;
  final String sourceId;
  final DanmakuArea area;
  final DanmakuSpeed danmakuSpeed;
  final double fontSize;

  @override
  State<_DanmakuStage> createState() => _DanmakuStageState();
}

class _DanmakuStageState extends State<_DanmakuStage>
    with SingleTickerProviderStateMixin {
  static const _gap = 24.0;
  static const _staticSeconds = 3.5;
  static const _strokeWidth = 1.5;
  static const _maxOnScreen = 48;
  static const _rasterLookahead = 5.0;
  static const _rasterSlice = 3;
  static const _isolateThreshold = 400;
  static final _blitPaint = Paint()..filterQuality = FilterQuality.low;

  final _tick = ValueNotifier<int>(0);
  late final Ticker _ticker;
  final _staticItems = ValueNotifier<List<_LaneDanmaku>>(const []);

  List<_LaneDanmaku> _scrollLanes = const [];
  List<_LaneDanmaku> _staticLanes = const [];
  Size _preparedSize = Size.zero;
  DanmakuArea? _preparedArea;
  DanmakuSpeed? _preparedSpeed;
  double _preparedFontSize = -1;
  int _preparedCommentCount = -1;
  String? _preparedSourceId;
  int _trackCount = 3;
  double _clipHeight = 0;
  double _dpr = 1;
  int _pruneCounter = 0;
  int _prepareGen = 0;
  bool _rasterQueued = false;
  final List<_LaneDanmaku> _rasterized = [];

  Duration _tickerElapsed = Duration.zero;
  Duration _anchorVideo = Duration.zero;
  Duration _anchorElapsed = Duration.zero;
  bool _playing = false;
  double _playbackRate = 1.0;

  double get _lineHeight => widget.fontSize + 6;
  double get _durationSec => widget.danmakuSpeed.crossSeconds;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _playing = widget.controller.activityState.isPlaying;
    _playbackRate = widget.controller.speed;
    _anchorVideo = widget.controller.currentPosition;
    widget.controller.addControlListener(_onControl);
    widget.controller.addActivityListener(_onActivity);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 4.0);
    if (dpr != _dpr) {
      _dpr = dpr;
      _disposeImages(_scrollLanes);
      _disposeImages(_staticLanes);
      _rasterized.clear();
      _queueRaster();
    }
  }

  @override
  void didUpdateWidget(covariant _DanmakuStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.comments.length != widget.comments.length ||
        oldWidget.sourceId != widget.sourceId ||
        oldWidget.area != widget.area ||
        oldWidget.danmakuSpeed != widget.danmakuSpeed ||
        oldWidget.fontSize != widget.fontSize) {
      _preparedSize = Size.zero;
    }
  }

  @override
  void dispose() {
    widget.controller.removeControlListener(_onControl);
    widget.controller.removeActivityListener(_onActivity);
    _prepareGen++;
    _ticker.dispose();
    _tick.dispose();
    _staticItems.dispose();
    _disposeImages(_scrollLanes);
    _disposeImages(_staticLanes);
    _rasterized.clear();
    super.dispose();
  }

  void _disposeImages(List<_LaneDanmaku> items) {
    for (final item in items) {
      item.disposeImage();
    }
  }

  void _onTick(Duration elapsed) {
    _tickerElapsed = elapsed;
    if (++_pruneCounter > 24) {
      _pruneCounter = 0;
      _releaseOffscreenImages();
      _refreshStatic();
    }
    _queueRaster();
    _tick.value = elapsed.inMicroseconds;
  }

  void _onControl(PlayerControlEvent event) {
    switch (event.state) {
      case PlayerControlState.seeked:
        _anchorVideo = widget.controller.currentPosition;
        _anchorElapsed = _tickerElapsed;
        _playbackRate = widget.controller.speed;
        _releaseOffscreenImages();
        _tick.value++;
        _refreshStatic();
        _queueRaster();
      case PlayerControlState.speedChanged:
        final now = _nowSeconds;
        _playbackRate = widget.controller.speed;
        _anchorVideo = Duration(microseconds: (now * 1e6).round());
        _anchorElapsed = _tickerElapsed;
      case PlayerControlState.timeUpdated:
        if (!_playing) {
          _anchorVideo = widget.controller.currentPosition;
          _tick.value++;
          _refreshStatic();
        }
      default:
        break;
    }
  }

  void _onActivity(PlayerActivityEvent event) {
    final playing = event.state == PlayerActivityState.playing;
    _playbackRate = widget.controller.speed;
    if (playing != _playing) {
      _playing = playing;
      if (playing) {
        _startTicker();
        _queueRaster();
      } else {
        _stopTicker();
        _anchorVideo = widget.controller.currentPosition;
      }
    } else if (playing) {
      _syncTicker();
    }
  }

  void _startTicker() {
    _anchorVideo = widget.controller.currentPosition;
    _playbackRate = widget.controller.speed;
    if (_ticker.isActive) {
      _anchorElapsed = _tickerElapsed;
      return;
    }
    _tickerElapsed = Duration.zero;
    _anchorElapsed = Duration.zero;
    _ticker.start();
    SchedulerBinding.instance.scheduleFrame();
  }

  void _stopTicker() {
    if (_ticker.isActive) {
      _ticker.stop();
    }
    _tick.value++;
  }

  void _syncTicker({bool deferStart = false}) {
    final want =
        _playing && (_scrollLanes.isNotEmpty || _staticLanes.isNotEmpty);
    if (!want) {
      _stopTicker();
      return;
    }
    if (_ticker.isActive) return;
    if (deferStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _syncTicker();
      });
      SchedulerBinding.instance.scheduleFrame();
      return;
    }
    _startTicker();
  }

  double get _nowSeconds {
    final base = _anchorVideo.inMicroseconds / 1e6;
    if (!_playing) return base;
    final dt = (_tickerElapsed - _anchorElapsed).inMicroseconds / 1e6;
    if (dt <= 0) return base;
    return base + dt * _playbackRate;
  }

  ui.Paragraph _paragraph(DanmakuComment c, {required bool stroke}) {
    final builder = ui.ParagraphBuilder(
      ui.ParagraphStyle(
        textAlign: TextAlign.left,
        fontWeight: FontWeight.w500,
        textDirection: ui.TextDirection.ltr,
        maxLines: 1,
        fontSize: widget.fontSize,
      ),
    );
    if (stroke) {
      builder.pushStyle(
        ui.TextStyle(
          fontSize: widget.fontSize,
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = _strokeWidth
            ..color = const Color(0xCC000000),
        ),
      );
    } else {
      builder.pushStyle(
        ui.TextStyle(color: c.color, fontSize: widget.fontSize),
      );
    }
    builder.addText(c.text);
    return builder.build()
      ..layout(const ui.ParagraphConstraints(width: double.infinity));
  }

  void _ensureImage(_LaneDanmaku item) {
    if (item.image != null) return;
    final fill = _paragraph(item.comment, stroke: false);
    final outline = _paragraph(item.comment, stroke: true);
    final w = fill.maxIntrinsicWidth + _strokeWidth;
    final h = fill.height + _strokeWidth;
    item.width = w;
    item.height = h;

    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec)..scale(_dpr);
    final origin = const Offset(_strokeWidth / 2, _strokeWidth / 2);
    canvas.drawParagraph(outline, origin);
    canvas.drawParagraph(fill, origin);
    fill.dispose();
    outline.dispose();
    final pic = rec.endRecording();
    try {
      final pw = math.max(1, (w * _dpr).ceil());
      final ph = math.max(1, (h * _dpr).ceil());
      if (pw > 2048 || ph > 256) return;
      item.image = pic.toImageSync(pw, ph);
      _rasterized.add(item);
    } catch (_) {
      item.image = null;
    } finally {
      pic.dispose();
    }
  }

  bool _needsRaster(_LaneDanmaku item, double now) {
    if (item.image != null) return false;
    if (item.endAt <= now) return false;
    return item.spawnAt <= now + _rasterLookahead;
  }

  void _queueRaster() {
    if (_rasterQueued || !mounted) return;
    _rasterQueued = true;
    SchedulerBinding.instance.scheduleTask(() {
      _rasterQueued = false;
      if (!mounted) return;
      final more = _rasterSliceOnce();
      if (more) _queueRaster();
    }, Priority.animation);
  }

  bool _rasterSliceOnce() {
    final now = _nowSeconds;
    var n = 0;
    var staticDirty = false;
    bool scan(List<_LaneDanmaku> items, {required bool isStatic}) {
      var start = 0;
      var end = items.length;
      final minTime = now - _durationSec - 0.5;
      while (start < end) {
        final mid = (start + end) >> 1;
        if (items[mid].spawnAt < minTime) {
          start = mid + 1;
        } else {
          end = mid;
        }
      }
      for (var i = start; i < items.length; i++) {
        if (n >= _rasterSlice) return true;
        final item = items[i];
        if (item.spawnAt > now + _rasterLookahead) break;
        if (!_needsRaster(item, now)) continue;
        _ensureImage(item);
        n++;
        if (isStatic && item.image != null) staticDirty = true;
      }
      return false;
    }

    final moreScroll = scan(_scrollLanes, isStatic: false);
    final moreStatic = scan(_staticLanes, isStatic: true);
    if (staticDirty) {
      _staticItems.value = List<_LaneDanmaku>.of(_staticItems.value);
    }
    return moreScroll || moreStatic;
  }

  void _releaseOffscreenImages() {
    final now = _nowSeconds;
    _rasterized.removeWhere((item) {
      if (item.endAt < now - 1.0 || item.spawnAt > now + _rasterLookahead + 1) {
        item.disposeImage();
        return true;
      }
      return false;
    });
  }

  void _refreshStatic() {
    final now = _nowSeconds;
    final next = <_LaneDanmaku>[];
    for (final item in _staticLanes) {
      if (item.spawnAt <= now && item.endAt > now) {
        next.add(item);
      }
    }
    final prev = _staticItems.value;
    if (next.length == prev.length) {
      var same = true;
      for (var i = 0; i < next.length; i++) {
        if (!identical(next[i], prev[i])) {
          same = false;
          break;
        }
      }
      if (same) return;
    }
    _staticItems.value = next;
  }

  bool _samePrepare(Size size) {
    return size == _preparedSize &&
        widget.area == _preparedArea &&
        widget.danmakuSpeed == _preparedSpeed &&
        widget.fontSize == _preparedFontSize &&
        widget.comments.length == _preparedCommentCount &&
        widget.sourceId == _preparedSourceId;
  }

  bool _sameLaneConfig() {
    return widget.area == _preparedArea &&
        widget.danmakuSpeed == _preparedSpeed &&
        widget.fontSize == _preparedFontSize &&
        widget.comments.length == _preparedCommentCount &&
        widget.sourceId == _preparedSourceId;
  }

  void _requestPrepare(Size size) {
    if (size.isEmpty || _samePrepare(size)) return;

    final lineH = _lineHeight;
    final maxFit = math.max(1, (size.height / lineH).floor());
    final trackCount = math.min(widget.area.maxRows, maxFit);
    final clipHeight = trackCount * lineH;

    // 全屏进出只改画布：x 每帧用当前 width，字图和轨道仍可画，不能清掉。
    final keepLanes = (_scrollLanes.isNotEmpty || _staticLanes.isNotEmpty) &&
        _sameLaneConfig();
    final reuseImages = widget.fontSize == _preparedFontSize &&
        (_scrollLanes.isNotEmpty || _staticLanes.isNotEmpty);

    _preparedSize = size;
    _preparedArea = widget.area;
    _preparedSpeed = widget.danmakuSpeed;
    _preparedFontSize = widget.fontSize;
    _preparedCommentCount = widget.comments.length;
    _preparedSourceId = widget.sourceId;
    _trackCount = trackCount;
    _clipHeight = clipHeight;

    if (keepLanes) return;

    final gen = ++_prepareGen;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || gen != _prepareGen) return;
      unawaited(_prepareAsync(size, gen, reuseImages: reuseImages));
    });
  }

  Future<void> _prepareAsync(
    Size size,
    int gen, {
    required bool reuseImages,
  }) async {
    final comments = widget.comments;
    if (comments.isEmpty || size.width <= 0) {
      if (gen != _prepareGen || !mounted) return;
      _disposeImages(_scrollLanes);
      _disposeImages(_staticLanes);
      _rasterized.clear();
      _scrollLanes = const [];
      _staticLanes = const [];
      _staticItems.value = const [];
      _syncTicker();
      if (mounted) setState(() {});
      return;
    }

    final job = _LaneJob(
      times: [for (final c in comments) c.time],
      texts: [for (final c in comments) c.text],
      modes: [for (final c in comments) c.mode],
      viewWidth: size.width,
      viewHeight: size.height,
      fontSize: widget.fontSize,
      duration: _durationSec,
      maxRows: _trackCount,
      lineHeight: _lineHeight,
      clipHeight: _clipHeight,
      gap: _gap,
      strokeWidth: _strokeWidth,
      staticSeconds: _staticSeconds,
    );

    // 冷启动（Dart 全屏新 overlay）同步分配：isolate 拷贝上万条会空窗半秒以上。
    // 已有图层时才把全量分配丢 isolate，旧弹幕继续画。
    final cold = _scrollLanes.isEmpty && _staticLanes.isEmpty;
    final specs = !cold && comments.length >= _isolateThreshold
        ? await compute(_assignDanmakuLanes, job)
        : _assignDanmakuLanes(job);
    if (gen != _prepareGen || !mounted) return;

    final stolen = reuseImages ? _stealImages() : <String, ui.Image>{};
    if (!reuseImages) {
      _disposeImages(_scrollLanes);
      _disposeImages(_staticLanes);
      _rasterized.clear();
    } else {
      _rasterized.clear();
    }

    final scroll = <_LaneDanmaku>[];
    final stat = <_LaneDanmaku>[];
    for (final spec in specs) {
      final comment = comments[spec.index];
      final item = _LaneDanmaku(
        comment: comment,
        width: spec.width,
        height: spec.height,
        y: spec.y,
        spawnAt: spec.spawnAt,
        endAt: spec.endAt,
        scroll: spec.scroll,
      );
      final image = stolen.remove(_imageKey(comment));
      if (image != null) {
        item.image = image;
        _rasterized.add(item);
      }
      if (spec.scroll) {
        scroll.add(item);
      } else {
        stat.add(item);
      }
    }
    for (final leftover in stolen.values) {
      leftover.dispose();
    }

    _scrollLanes = scroll;
    _staticLanes = stat;
    _anchorVideo = widget.controller.currentPosition;
    _anchorElapsed = _tickerElapsed;
    _rasterVisibleNow();
    _refreshStatic();
    _syncTicker();
    if (mounted) setState(() {});
    _queueRaster();
  }

  String _imageKey(DanmakuComment c) =>
      '${c.time.toStringAsFixed(3)}\u0000${c.color.toARGB32()}\u0000${c.text}';

  Map<String, ui.Image> _stealImages() {
    final out = <String, ui.Image>{};
    void take(List<_LaneDanmaku> items) {
      for (final item in items) {
        final image = item.image;
        if (image == null) continue;
        item.image = null;
        out[_imageKey(item.comment)] = image;
      }
    }

    take(_scrollLanes);
    take(_staticLanes);
    return out;
  }

  void _rasterVisibleNow({int cap = 32}) {
    final now = _nowSeconds;
    var n = 0;
    bool scan(List<_LaneDanmaku> items) {
      var start = 0;
      var end = items.length;
      final minTime = now - _durationSec - 0.5;
      while (start < end) {
        final mid = (start + end) >> 1;
        if (items[mid].spawnAt < minTime) {
          start = mid + 1;
        } else {
          end = mid;
        }
      }
      for (var i = start; i < items.length; i++) {
        if (n >= cap) return true;
        final item = items[i];
        if (item.spawnAt > now) break;
        if (item.endAt <= now || item.image != null) continue;
        _ensureImage(item);
        n++;
      }
      return false;
    }

    scan(_scrollLanes);
    scan(_staticLanes);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _requestPrepare(Size(constraints.maxWidth, constraints.maxHeight));
        if (_scrollLanes.isEmpty && _staticLanes.isEmpty) {
          return const SizedBox.shrink();
        }
        return Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: constraints.maxWidth,
            height: _clipHeight,
            child: ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      willChange: _playing,
                      painter: _ScrollDanmakuPainter(
                        tick: _tick,
                        nowSeconds: () => _nowSeconds,
                        items: () => _scrollLanes,
                        duration: _durationSec,
                        dpr: _dpr,
                        maxOnScreen: _maxOnScreen,
                        blitPaint: _blitPaint,
                      ),
                    ),
                  ),
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _StaticDanmakuPainter(
                        items: _staticItems,
                        nowSeconds: () => _nowSeconds,
                        blitPaint: _blitPaint,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LaneDanmaku {
  _LaneDanmaku({
    required this.comment,
    required this.width,
    required this.height,
    required this.y,
    required this.spawnAt,
    required this.endAt,
    required this.scroll,
  });

  final DanmakuComment comment;
  double width;
  double height;
  final double y;
  final double spawnAt;
  final double endAt;
  final bool scroll;
  ui.Image? image;

  void disposeImage() {
    image?.dispose();
    image = null;
  }
}

class _ScrollDanmakuPainter extends CustomPainter {
  _ScrollDanmakuPainter({
    required this.tick,
    required this.nowSeconds,
    required this.items,
    required this.duration,
    required this.dpr,
    required this.maxOnScreen,
    required this.blitPaint,
  }) : super(repaint: tick);

  final ValueNotifier<int> tick;
  final double Function() nowSeconds;
  final List<_LaneDanmaku> Function() items;
  final double duration;
  final double dpr;
  final int maxOnScreen;
  final Paint blitPaint;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final now = nowSeconds();
    final list = items();
    if (list.isEmpty) return;

    var start = 0;
    var end = list.length;
    final minTime = now - duration - 1;
    while (start < end) {
      final mid = (start + end) >> 1;
      if (list[mid].spawnAt < minTime) {
        start = mid + 1;
      } else {
        end = mid;
      }
    }

    var painted = 0;
    for (var i = start; i < list.length; i++) {
      if (painted >= maxOnScreen) break;
      final item = list[i];
      if (item.spawnAt > now) break;
      if (item.endAt <= now) continue;
      final image = item.image;
      if (image == null) continue;
      final age = now - item.spawnAt;
      final x = size.width - age / duration * (size.width + item.width);
      if (x >= size.width || x + item.width <= 0) continue;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromLTWH(x, item.y, item.width, item.height),
        blitPaint,
      );
      painted++;
    }
  }

  @override
  bool shouldRepaint(covariant _ScrollDanmakuPainter oldDelegate) {
    return oldDelegate.duration != duration ||
        oldDelegate.dpr != dpr ||
        oldDelegate.maxOnScreen != maxOnScreen;
  }
}

class _StaticDanmakuPainter extends CustomPainter {
  _StaticDanmakuPainter({
    required this.items,
    required this.nowSeconds,
    required this.blitPaint,
  }) : super(repaint: items);

  final ValueNotifier<List<_LaneDanmaku>> items;
  final double Function() nowSeconds;
  final Paint blitPaint;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final now = nowSeconds();
    for (final item in items.value) {
      if (item.spawnAt > now || item.endAt <= now) continue;
      final image = item.image;
      if (image == null) continue;
      final x = (size.width - item.width) / 2;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromLTWH(x, item.y, item.width, item.height),
        blitPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StaticDanmakuPainter oldDelegate) => false;
}

class _DanmakuFetchTip extends StatelessWidget {
  const _DanmakuFetchTip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.bolt_rounded,
                size: 16,
                color: Color(0xFFFFC107),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF222222),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LaneJob {
  const _LaneJob({
    required this.times,
    required this.texts,
    required this.modes,
    required this.viewWidth,
    required this.viewHeight,
    required this.fontSize,
    required this.duration,
    required this.maxRows,
    required this.lineHeight,
    required this.clipHeight,
    required this.gap,
    required this.strokeWidth,
    required this.staticSeconds,
  });

  final List<double> times;
  final List<String> texts;
  final List<int> modes;
  final double viewWidth;
  final double viewHeight;
  final double fontSize;
  final double duration;
  final int maxRows;
  final double lineHeight;
  final double clipHeight;
  final double gap;
  final double strokeWidth;
  final double staticSeconds;
}

class _LaneSpec {
  const _LaneSpec({
    required this.index,
    required this.width,
    required this.height,
    required this.y,
    required this.spawnAt,
    required this.endAt,
    required this.scroll,
  });

  final int index;
  final double width;
  final double height;
  final double y;
  final double spawnAt;
  final double endAt;
  final bool scroll;
}

double _estimateDanmakuWidth(String text, double fontSize, double strokeWidth) {
  var w = 0.0;
  for (final u in text.runes) {
    w += u > 0x7F ? fontSize : fontSize * 0.52;
  }
  return w + strokeWidth + 4;
}

/// Isolate / 同步共用：只做轨道占用，不碰 Flutter 图形对象。
/// spawnAt 必须等于弹幕自身时间，不能因撞轨而延后，否则片头 0:00 墙会漏进正片。
/// 当前时刻该轨没空就丢这条，由 [maxRows] 限制同屏密度。
List<_LaneSpec> _assignDanmakuLanes(_LaneJob job) {
  final n = job.times.length;
  if (n == 0 || job.viewWidth <= 0) return const [];

  final trackCount = math.max(1, job.maxRows);
  final lineH = job.lineHeight;
  final clipH = job.clipHeight;
  var laneCursor = 0;
  final scrollFreeAt = List<double>.filled(trackCount, -1e9);
  final staticTracks = math.min(2, trackCount);
  final topFreeAt = List<double>.filled(staticTracks, -1e9);
  final bottomFreeAt = List<double>.filled(staticTracks, -1e9);
  final out = <_LaneSpec>[];

  ({int track, double spawnAt})? tryAssign(List<double> freeAt, double time) {
    final len = freeAt.length;
    for (var k = 0; k < len; k++) {
      final i = (laneCursor + k) % len;
      if (time >= freeAt[i]) {
        laneCursor = (i + 1) % len;
        return (track: i, spawnAt: time);
      }
    }
    return null;
  }

  for (var i = 0; i < n; i++) {
    final text = job.texts[i];
    final mode = job.modes[i];
    final time = job.times[i];
    final width = _estimateDanmakuWidth(text, job.fontSize, job.strokeWidth);
    final isScroll = mode != 4 && mode != 5;
    if (isScroll) {
      final travel = (job.viewWidth + width) / job.duration;
      final occupy = math.max(0.45, (width + job.gap) / travel);
      final assigned = tryAssign(scrollFreeAt, time);
      if (assigned == null) continue;
      scrollFreeAt[assigned.track] = assigned.spawnAt + occupy;
      out.add(
        _LaneSpec(
          index: i,
          width: width,
          height: lineH,
          y: assigned.track * lineH,
          spawnAt: assigned.spawnAt,
          endAt: assigned.spawnAt + job.duration,
          scroll: true,
        ),
      );
    } else {
      final pool = mode == 4 ? bottomFreeAt : topFreeAt;
      final assigned = tryAssign(pool, time);
      if (assigned == null) continue;
      pool[assigned.track] = assigned.spawnAt + job.staticSeconds;
      final y = mode == 4
          ? (clipH - lineH - assigned.track * lineH)
          : (assigned.track * lineH);
      out.add(
        _LaneSpec(
          index: i,
          width: width,
          height: lineH,
          y: y.clamp(0, math.max(0, clipH - lineH)),
          spawnAt: assigned.spawnAt,
          endAt: assigned.spawnAt + job.staticSeconds,
          scroll: false,
        ),
      );
    }
  }
  out.sort((a, b) => a.spawnAt.compareTo(b.spawnAt));
  return out;
}
