import 'dart:async';

import 'package:better_native_video_player/better_native_video_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/enums/video_decode_mode.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/spiders/spider.dart';
import 'package:vee/core/utils/intro_skip_store.dart';
import 'package:vee/core/utils/play_url_format_cache.dart';
import 'package:vee/core/utils/tv_form.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/features/play/models/play_state.dart';
import 'package:vee/features/play/providers/play_provider.dart';
import 'package:vee/features/play/screens/widgets/danmaku_overlay.dart';
import 'package:vee/features/tv/tv_tokens.dart';
import 'package:vee/features/tv/widgets/tv_dialog.dart';
import 'package:vee/features/tv/widgets/tv_focus.dart';
import 'package:vee/features/tv/widgets/tv_glass.dart';
import 'package:vee/features/tv/widgets/tv_player_overlay.dart';
import 'package:vee/features/user/providers/user_settings_provider.dart';
import 'package:vee/shared/ui/v_toast.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

enum _Panel { none, settings, episodes }

/// 全屏播放。遥控器：左右快退快进（按住加速），OK 暂停，上 / 菜单键设置，
/// 下选集，频道键换集，返回先关面板再退出。
class TvPlayerPage extends ConsumerStatefulWidget {
  const TvPlayerPage({
    super.key,
    required this.site,
    required this.video,
    this.videoIndex,
    this.vendorName,
    this.vendorIndex,
    this.position,
    this.fromHistory = false,
    this.playUrlMap,
  });

  final Site site;
  final Video video;
  final int? videoIndex;
  final String? vendorName;
  final int? vendorIndex;
  final Duration? position;
  final bool fromHistory;

  /// 历史进入时是本地保存的列表；详情页进入时是已经拿到的最新列表。
  final Map<String, List<PlayUrl>>? playUrlMap;

  /// 同一时间只能有一个播放页持有播放器，推送播放前要等旧的释放。
  static final open = ValueNotifier<bool>(false);

  @override
  ConsumerState<TvPlayerPage> createState() => _TvPlayerPageState();
}

class _TvPlayerPageState extends ConsumerState<TvPlayerPage> {
  static const _overlayTimeout = Duration(seconds: 3);
  static const _seekCommitDelay = Duration(milliseconds: 500);
  static const _speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0, 3.0];

  final _keysNode = FocusNode(debugLabel: 'tv-player');
  final _cancel = SpiderCancelToken();
  _Panel _panel = _Panel.none;
  bool _overlay = true;
  Timer? _hideTimer;

  Duration? _seekPreview;
  DateTime? _seekHoldStart;
  Timer? _seekCommit;

  @override
  void initState() {
    super.initState();
    TvPlayerPage.open.value = true;
    unawaited(WakelockPlus.enable());
    _bumpOverlay();
    Future.microtask(_bootstrap);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _seekCommit?.cancel();
    _cancel.cancel();
    _keysNode.dispose();
    unawaited(WakelockPlus.disable());
    TvPlayerPage.open.value = false;
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final notifier = ref.read(playProvider.notifier);
    final map = widget.playUrlMap;
    final hasMap = map != null && map.isNotEmpty;
    final fromHistory = widget.fromHistory && hasMap;
    // 历史列表可能过期，后台拿一次最新的；详情页给的列表就是最新的
    final latestFuture = fromHistory || !hasMap
        ? PlayUrlFormatCache.instance.obtain(
            widget.site,
            widget.video,
            updatePlayUrl: widget.fromHistory,
            cancel: _cancel,
          )
        : null;

    notifier.createController();
    await waitForNextFrame();
    if (!mounted) return;

    try {
      await notifier.initializeController();
      await lockTvChrome();
      if (!mounted) return;
      if (fromHistory) {
        await notifier.onInitialization(
          widget.site,
          widget.video,
          true,
          videoIndex: widget.videoIndex,
          vendorName: widget.vendorName,
          vendorIndex: widget.vendorIndex,
          position: widget.position,
          playUrlMapHistory: map,
        );
        final latest = await latestFuture!;
        if (!mounted || latest.isEmpty) return;
        await notifier.mergeLatestPlayUrls(latest);
      } else {
        final prefetched = hasMap ? map : await latestFuture!;
        if (!mounted) return;
        await notifier.onInitialization(
          widget.site,
          widget.video,
          false,
          videoIndex: widget.videoIndex,
          vendorName: widget.vendorName,
          vendorIndex: widget.vendorIndex,
          position: widget.position,
          prefetchedPlayUrlsMap: prefetched,
        );
      }
    } on SpiderCancelled {
      return;
    }
    if (mounted && _panel == _Panel.none) _keysNode.requestFocus();
  }

  void _bumpOverlay() {
    _hideTimer?.cancel();
    if (!_overlay) setState(() => _overlay = true);
    _hideTimer = Timer(_overlayTimeout, () {
      if (!mounted) return;
      final play = ref.read(playProvider);
      // 暂停时操作层一直显示
      if (!play.isPlaying || _seekPreview != null) return;
      setState(() => _overlay = false);
    });
  }

  void _openPanel(_Panel panel) {
    _hideTimer?.cancel();
    setState(() {
      _panel = panel;
      _overlay = false;
    });
  }

  void _closePanel() {
    setState(() => _panel = _Panel.none);
    _keysNode.requestFocus();
    _bumpOverlay();
  }

  Duration _seekStep() {
    final held = _seekHoldStart == null
        ? Duration.zero
        : DateTime.now().difference(_seekHoldStart!);
    if (held > const Duration(seconds: 3)) return const Duration(seconds: 60);
    if (held > const Duration(seconds: 1)) return const Duration(seconds: 30);
    return const Duration(seconds: 10);
  }

  void _seekBy(bool forward, {required bool repeat}) {
    final play = ref.read(playProvider);
    if (play.duration <= Duration.zero) return;
    if (!repeat) _seekHoldStart = DateTime.now();
    _seekCommit?.cancel();
    final base = _seekPreview ?? play.position;
    final step = _seekStep();
    var next = forward ? base + step : base - step;
    if (next < Duration.zero) next = Duration.zero;
    if (next > play.duration) next = play.duration;
    setState(() => _seekPreview = next);
    _bumpOverlay();
  }

  void _commitSeekSoon() {
    _seekHoldStart = null;
    _seekCommit?.cancel();
    _seekCommit = Timer(_seekCommitDelay, () async {
      final target = _seekPreview;
      if (target == null) return;
      await ref.read(playProvider.notifier).seekTo(target);
      if (!mounted) return;
      setState(() => _seekPreview = null);
      _bumpOverlay();
    });
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (_panel != _Panel.none) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final left =
        key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.mediaRewind;
    final right =
        key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.mediaFastForward;
    if (left || right) {
      if (event is KeyUpEvent) {
        _commitSeekSoon();
      } else {
        _seekBy(right, repeat: event is KeyRepeatEvent);
      }
      return KeyEventResult.handled;
    }
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final notifier = ref.read(playProvider.notifier);
    final play = ref.read(playProvider);
    if (key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.gameButtonA ||
        key == LogicalKeyboardKey.mediaPlayPause ||
        key == LogicalKeyboardKey.mediaPlay ||
        key == LogicalKeyboardKey.mediaPause) {
      if (play.showRefresh) {
        unawaited(notifier.reLoadVideo());
      } else {
        unawaited(notifier.togglePlayPause());
      }
      _bumpOverlay();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.contextMenu) {
      _openPanel(_Panel.settings);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      _openPanel(_Panel.episodes);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.channelUp ||
        key == LogicalKeyboardKey.pageUp ||
        key == LogicalKeyboardKey.mediaTrackPrevious) {
      notifier.prevVideo();
      _bumpOverlay();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.channelDown ||
        key == LogicalKeyboardKey.pageDown ||
        key == LogicalKeyboardKey.mediaTrackNext) {
      notifier.nextVideo();
      _bumpOverlay();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _leave() async {
    if (_panel != _Panel.none) {
      _closePanel();
      return;
    }
    if (_seekPreview != null) {
      _seekCommit?.cancel();
      setState(() => _seekPreview = null);
      return;
    }
    await ref.read(playProvider.notifier).stopPlayback();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  /// 换线路时集数下标不变，新线路集数不够时落到最后一集。对齐手机端。
  Future<void> _changeVendor(int vendor) async {
    final notifier = ref.read(playProvider.notifier);
    final play = ref.read(playProvider);
    if (vendor == play.currentVendorIndex) return;
    final index = play.currentVideoIndex;
    final resumeAt = play.position;
    notifier.changeVendorSelected(vendor);
    final list = ref.read(playProvider).playUrlList;
    if (list.isEmpty) return;
    final target = index.clamp(0, list.length - 1);
    await notifier.changeVideo(target);
    if (target == index && resumeAt > Duration.zero) {
      await notifier.seekTo(resumeAt);
    }
  }

  @override
  Widget build(BuildContext context) {
    final play = ref.watch(playProvider);
    final controller = ref.read(playProvider.notifier).controller;
    ref.listen(playProvider.select((s) => s.isPlaying), (previous, playing) {
      if (!playing) {
        _hideTimer?.cancel();
        if (!_overlay && _panel == _Panel.none) setState(() => _overlay = true);
      } else {
        _bumpOverlay();
      }
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Focus(
          focusNode: _keysNode,
          autofocus: true,
          onKeyEvent: _onKey,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (play.hasController && controller != null) ...[
                NativeVideoPlayer(
                  key: ObjectKey(controller),
                  controller: controller,
                  overlayBuilder: (_, _) => const SizedBox.shrink(),
                  gestureBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
                RepaintBoundary(child: DanmakuOverlay(controller: controller)),
              ],
              TvPlayerOverlay(
                visible:
                    _panel == _Panel.none &&
                    (_overlay || !play.isPlaying || _seekPreview != null),
                play: play,
                title: widget.video.vodName ?? '',
                seekPreview: _seekPreview,
              ),
              if (play.showVideoLoading || play.isLoading || play.isBuffering)
                if (play.errorMessage.isEmpty) const _Loading(),
              if (play.errorMessage.isNotEmpty)
                _ErrorHint(message: play.errorMessage, retry: play.showRefresh),
              if (_panel == _Panel.settings)
                _SettingsPanel(
                  site: widget.site,
                  video: widget.video,
                  play: play,
                  controller: controller,
                  speeds: _speeds,
                  onVendor: _changeVendor,
                  onClose: _closePanel,
                ),
              if (_panel == _Panel.episodes)
                _EpisodeDrawer(
                  play: play,
                  onVendor: _changeVendor,
                  onEpisode: (index) {
                    _closePanel();
                    unawaited(ref.read(playProvider.notifier).changeVideo(index));
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: context.tvs(42),
        height: context.tvs(42),
        child: const CircularProgressIndicator(
          strokeWidth: 3,
          color: TvTokens.accent,
        ),
      ),
    );
  }
}

class _ErrorHint extends StatelessWidget {
  const _ErrorHint({required this.message, required this.retry});

  final String message;
  final bool retry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(context.tvs(14)),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.tvs(24),
            vertical: context.tvs(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: TvTokens.textPrimary),
              ),
              if (retry) ...[
                SizedBox(height: context.tvs(8)),
                const Text(
                  '按 OK 重试，按上键换线路',
                  style: TextStyle(fontSize: 13, color: TvTokens.textTertiary),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 右侧设置面板：线路、倍速、画质、音轨、片头、弹幕、解码、刷新。
class _SettingsPanel extends ConsumerStatefulWidget {
  const _SettingsPanel({
    required this.site,
    required this.video,
    required this.play,
    required this.controller,
    required this.speeds,
    required this.onVendor,
    required this.onClose,
  });

  final Site site;
  final Video video;
  final PlayState play;
  final NativeVideoPlayerController? controller;
  final List<double> speeds;
  final Future<void> Function(int vendor) onVendor;
  final VoidCallback onClose;

  @override
  ConsumerState<_SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends ConsumerState<_SettingsPanel> {
  List<NativeVideoPlayerAudioTrack> _audio = const [];

  String get _videoId => '${widget.video.vodId}';

  @override
  void initState() {
    super.initState();
    unawaited(_loadAudio());
  }

  Future<void> _loadAudio() async {
    try {
      final tracks = await widget.controller?.getAvailableAudioTracks();
      if (mounted && tracks != null) setState(() => _audio = tracks);
    } catch (_) {}
  }

  static String _speedLabel(double speed) =>
      speed == 1.0 ? '正常' : '${speed}x';

  Future<void> _pickVendor() async {
    final vendors = widget.play.playUrlsMap.keys.toList();
    final picked = await showTvChoice<int>(
      context: context,
      title: '线路',
      current: widget.play.currentVendorIndex,
      options: [
        for (var i = 0; i < vendors.length; i++)
          TvChoice(
            value: i,
            label: vendors[i],
            subtitle: '${widget.play.playUrlsMap[vendors[i]]!.length} 集',
          ),
      ],
    );
    if (picked == null) return;
    widget.onClose();
    await widget.onVendor(picked);
  }

  Future<void> _pickSpeed() async {
    final picked = await showTvChoice<double>(
      context: context,
      title: '倍速',
      current: widget.play.playbackSpeed,
      options: [
        for (final speed in widget.speeds)
          TvChoice(value: speed, label: _speedLabel(speed)),
      ],
    );
    if (picked == null) return;
    await ref.read(playProvider.notifier).setPlaybackSpeed(picked);
  }

  Future<void> _pickQuality(List<NativeVideoPlayerQuality> qualities) async {
    final picked = await showTvChoice<NativeVideoPlayerQuality>(
      context: context,
      title: '画质',
      options: [
        for (final quality in qualities)
          TvChoice(
            value: quality,
            label: quality.isAuto
                ? '自动'
                : quality.height == null
                ? quality.label
                : '${quality.height}P',
          ),
      ],
    );
    if (picked == null) return;
    await widget.controller?.setQuality(picked);
  }

  Future<void> _pickAudio() async {
    final current = _audio.where((track) => track.isSelected).firstOrNull;
    final picked = await showTvChoice<NativeVideoPlayerAudioTrack>(
      context: context,
      title: '音轨',
      current: current,
      options: [
        for (final track in _audio)
          TvChoice(
            value: track,
            label: track.displayName.isEmpty ? track.language : track.displayName,
          ),
      ],
    );
    if (picked == null) return;
    await widget.controller?.setAudioTrack(picked);
    await _loadAudio();
  }

  Future<void> _pickIntro() async {
    final position = widget.play.position;
    final current = IntroSkipStore.get(widget.site.key, _videoId);
    final picked = await showTvChoice<bool>(
      context: context,
      title: '跳过片头',
      options: [
        TvChoice(
          value: true,
          label: '把当前位置设为片头结束',
          subtitle: Vee.formatDuration(position),
        ),
        if (current != null)
          TvChoice(
            value: false,
            label: '清除片头',
            subtitle: '当前 ${Vee.formatDuration(current)}',
          ),
      ],
    );
    if (picked == null) return;
    if (picked) {
      await IntroSkipStore.set(widget.site.key, _videoId, position);
    } else {
      await IntroSkipStore.clear(widget.site.key, _videoId);
    }
    if (mounted) setState(() {});
  }

  Future<void> _pickDecode(VideoDecodeMode current) async {
    final picked = await showTvChoice<VideoDecodeMode>(
      context: context,
      title: '解码方式',
      current: current,
      options: [
        for (final mode in VideoDecodeMode.values)
          TvChoice(value: mode, label: mode.label),
      ],
    );
    if (picked == null || picked == current) return;
    ref.read(userSettingsProvider.notifier).setDecodeMode(picked);
    if (mounted) {
      unawaited(VToast.show(context, message: '下次进入播放时生效'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(userSettingsProvider).value;
    final play = widget.play;
    final vendors = play.playUrlsMap.keys.toList();
    final vendor = vendors.isEmpty
        ? '无'
        : vendors[play.currentVendorIndex.clamp(0, vendors.length - 1)];
    final qualities = widget.controller?.qualities ?? const [];
    final intro = IntroSkipStore.get(widget.site.key, _videoId);
    final decode = settings?.decodeMode ?? VideoDecodeMode.auto;
    final danmaku = settings?.danmakuEnabled ?? false;

    final rows = <Widget>[
      if (vendors.length > 1)
        TvListTile(
          autofocus: true,
          leading: const Icon(Icons.alt_route_rounded),
          title: '线路',
          trailing: Text(vendor),
          onPressed: _pickVendor,
        ),
      TvListTile(
        autofocus: vendors.length <= 1,
        leading: const Icon(Icons.speed_rounded),
        title: '倍速',
        trailing: Text(_speedLabel(play.playbackSpeed)),
        onPressed: _pickSpeed,
      ),
      if (qualities.length > 1)
        TvListTile(
          leading: const Icon(Icons.hd_rounded),
          title: '画质',
          trailing: const Text('选择'),
          onPressed: () => _pickQuality(qualities),
        ),
      if (_audio.length > 1)
        TvListTile(
          leading: const Icon(Icons.audiotrack_rounded),
          title: '音轨',
          trailing: Text(
            _audio.where((t) => t.isSelected).firstOrNull?.displayName ?? '默认',
          ),
          onPressed: _pickAudio,
        ),
      TvListTile(
        leading: const Icon(Icons.skip_next_rounded),
        title: '跳过片头',
        trailing: Text(intro == null ? '未设置' : Vee.formatDuration(intro)),
        onPressed: _pickIntro,
      ),
      TvListTile(
        leading: const Icon(Icons.subtitles_rounded),
        title: '弹幕',
        trailing: Text(danmaku ? '开' : '关'),
        onPressed: () => ref
            .read(userSettingsProvider.notifier)
            .setDanmakuEnabled(!danmaku),
      ),
      TvListTile(
        leading: const Icon(Icons.memory_rounded),
        title: '解码',
        trailing: Text(decode.label),
        onPressed: () => _pickDecode(decode),
      ),
      TvListTile(
        leading: const Icon(Icons.refresh_rounded),
        title: '刷新播放',
        onPressed: () {
          widget.onClose();
          unawaited(ref.read(playProvider.notifier).reLoadVideo());
        },
      ),
    ];

    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: EdgeInsets.all(context.tvs(20)),
        child: SizedBox(
          width: context.tvs(320),
          child: FocusScope(
            autofocus: true,
            child: TvGlass(
              tint: TvTokens.glassTintSolid,
              padding: EdgeInsets.all(context.tvs(16)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '播放设置',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: TvTokens.textPrimary,
                    ),
                  ),
                  SizedBox(height: context.tvs(12)),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      clipBehavior: Clip.none,
                      padding: EdgeInsets.all(context.tvs(2)),
                      itemCount: rows.length,
                      separatorBuilder: (_, _) => SizedBox(height: context.tvs(8)),
                      itemBuilder: (_, index) => rows[index],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 底部选集抽屉：线路一行，集数一行，当前集自动聚焦。
class _EpisodeDrawer extends StatefulWidget {
  const _EpisodeDrawer({
    required this.play,
    required this.onVendor,
    required this.onEpisode,
  });

  final PlayState play;
  final Future<void> Function(int vendor) onVendor;
  final ValueChanged<int> onEpisode;

  @override
  State<_EpisodeDrawer> createState() => _EpisodeDrawerState();
}

class _EpisodeDrawerState extends State<_EpisodeDrawer> {
  ScrollController? _scroll;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final play = widget.play;
    final onVendor = widget.onVendor;
    final onEpisode = widget.onEpisode;
    // 当前集附近先建出来，autofocus 才能落到它上面
    _scroll ??= ScrollController(
      initialScrollOffset: (play.currentVideoIndex * context.tvs(118) -
              context.tvs(236))
          .clamp(0, double.infinity),
    );
    final vendors = play.playUrlsMap.keys.toList();
    final episodes = play.playUrlList;
    final current = play.currentVideoIndex;
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.all(context.tvs(20)),
        child: FocusScope(
          autofocus: true,
          child: TvGlass(
            tint: TvTokens.glassTintSolid,
            padding: EdgeInsets.symmetric(vertical: context.tvs(14)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (vendors.length > 1) ...[
                  SizedBox(
                    height: context.tvs(34),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      padding: EdgeInsets.symmetric(horizontal: context.tvs(16)),
                      itemCount: vendors.length,
                      separatorBuilder: (_, _) => SizedBox(width: context.tvs(8)),
                      itemBuilder: (_, i) => TvChip(
                        label: vendors[i],
                        dense: true,
                        selected: i == play.currentVendorIndex,
                        onPressed: () => onVendor(i),
                      ),
                    ),
                  ),
                  SizedBox(height: context.tvs(12)),
                ],
                SizedBox(
                  height: context.tvs(40),
                  child: episodes.isEmpty
                      ? const Center(
                          child: Text(
                            '没有选集',
                            style: TextStyle(color: TvTokens.textTertiary),
                          ),
                        )
                      : ListView.separated(
                          scrollDirection: Axis.horizontal,
                          clipBehavior: Clip.none,
                          padding: EdgeInsets.symmetric(
                            horizontal: context.tvs(16),
                          ),
                          controller: _scroll,
                          itemCount: episodes.length,
                          separatorBuilder: (_, _) =>
                              SizedBox(width: context.tvs(8)),
                          itemBuilder: (_, i) => SizedBox(
                            width: context.tvs(110),
                            child: TvChip(
                              label: episodes[i].name,
                              dense: true,
                              expand: true,
                              autofocus: i == current,
                              selected: i == current,
                              onPressed: () => onEpisode(i),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
