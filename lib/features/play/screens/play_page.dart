import 'dart:async';
import 'dart:math' as math;
import 'package:better_native_video_player/better_native_video_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:html/parser.dart';
import 'package:vee/core/enums/loading_size.dart';
import 'package:vee/core/enums/loading_type.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/themes/vee_colors.dart';
import 'package:vee/core/spiders/spider.dart';
import 'package:vee/core/utils/play_url_format_cache.dart';
import 'package:vee/features/download/providers/download_provider.dart';
import 'package:vee/features/play/models/play_state.dart';
import 'package:vee/features/play/providers/play_provider.dart';
import 'package:vee/features/play/providers/danmaku_session_provider.dart';
import 'package:vee/features/play/screens/widgets/danmaku_overlay.dart';
import 'package:vee/features/play/screens/widgets/play_control_overlay.dart';
import 'package:vee/features/play/screens/widgets/play_gestures.dart';
import 'package:vee/route.dart';
import 'package:vee/shared/ui/v_capsule.dart';
import 'package:vee/shared/widgets/app_dialogs.dart';
import 'package:vee/shared/widgets/app_section_card.dart';
import 'package:vee/shared/widgets/shape_loading.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class PlayPage extends ConsumerStatefulWidget {
  final Site site;
  final Video video;
  final int? videoIndex;
  final String? vendorName;
  final int? vendorIndex;
  final Duration? position;
  final bool? fromHistory;
  final List<PlayUrl>? playUrlList;
  final Map<String, List<PlayUrl>>? playUrlMap;

  const PlayPage({
    super.key,
    required this.site,
    required this.video,
    this.videoIndex,
    this.vendorName,
    this.vendorIndex,
    this.position,
    this.fromHistory,
    this.playUrlList,
    this.playUrlMap,
  });

  @override
  ConsumerState<PlayPage> createState() => _PlayPageState();
}

class _PlayPageState extends ConsumerState<PlayPage> {
  bool _isDetailExpanded = true;
  final _videoKey = GlobalKey();
  final _spiderCancel = SpiderCancelToken();

  @override
  void initState() {
    super.initState();
    Future.microtask(_bootstrap);
    WakelockPlus.enable();
  }

  /// createController → 等一帧挂载 Player → initialize，同时并行格式化播放列表
  Future<void> _bootstrap() async {
    final notifier = ref.read(playProvider.notifier);

    final hasLocalList =
        widget.playUrlList != null && widget.playUrlList!.isNotEmpty;
    final fromHistory = widget.fromHistory ?? false;
    final hasHistoryMap =
        fromHistory &&
        widget.playUrlMap != null &&
        widget.playUrlMap!.isNotEmpty;

    // 离线缓存列表不拉网络；历史进播放：转场已 prefetchLatest，这里复用同一 Future
    final formatFuture = hasLocalList
        ? null
        : fromHistory
        ? PlayUrlFormatCache.instance.obtain(
            widget.site,
            widget.video,
            updatePlayUrl: true,
            cancel: _spiderCancel,
          )
        : PlayUrlFormatCache.instance.obtain(
            widget.site,
            widget.video,
            cancel: _spiderCancel,
          );

    notifier.createController();

    await waitForNextFrame();
    if (!mounted) return;

    Map<String, List<PlayUrl>>? prefetchedMap;
    if (formatFuture != null && !hasHistoryMap) {
      // 非历史：等格式化与播放器初始化都完成再进 onInitialization
      List<Object?> results;
      try {
        results = await Future.wait<Object?>([
          notifier.initializeController(),
          formatFuture,
        ]);
      } on SpiderCancelled {
        return;
      }
      if (!mounted) return;
      prefetchedMap = results[1] as Map<String, List<PlayUrl>>;
      await notifier.onInitialization(
        widget.site,
        widget.video,
        fromHistory,
        videoIndex: widget.videoIndex,
        vendorName: widget.vendorName,
        vendorIndex: widget.vendorIndex,
        position: widget.position,
        playUrlList: widget.playUrlList,
        playUrlMapHistory: widget.playUrlMap,
        prefetchedPlayUrlsMap: prefetchedMap,
      );
    } else {
      await notifier.initializeController();
      if (!mounted) return;
      await notifier.onInitialization(
        widget.site,
        widget.video,
        fromHistory,
        videoIndex: widget.videoIndex,
        vendorName: widget.vendorName,
        vendorIndex: widget.vendorIndex,
        position: widget.position,
        playUrlList: widget.playUrlList,
        playUrlMapHistory: widget.playUrlMap,
        prefetchedPlayUrlsMap: null,
      );
      // 历史：先用旧列表开播，详情返回后再合并最新选集（遮罩转场耗时）
      if (hasHistoryMap && formatFuture != null) {
        unawaited(_refreshHistoryPlaylist(notifier, formatFuture));
      }
    }
  }

  Future<void> _refreshHistoryPlaylist(
    PlayNotifier notifier,
    Future<Map<String, List<PlayUrl>>> formatFuture,
  ) async {
    try {
      final latest = await formatFuture;
      if (!mounted || latest.isEmpty) return;
      await notifier.mergeLatestPlayUrls(latest);
    } catch (_) {}
  }

  @override
  void dispose() {
    _spiderCancel.cancel();
    super.dispose();
    WakelockPlus.disable();
  }

  @override
  Widget build(BuildContext context) {
    final isFullScreen = ref.watch(playProvider.select((s) => s.isFullScreen));
    final notifier = ref.read(playProvider.notifier);
    ref.listen(danmakuSessionProvider, (_, _) {});

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final c = notifier.controller;
        if (c != null && c.isFullScreen) {
          // 只退出 Dart 全屏路由，不要立刻 pop 播放页
          await c.exitFullScreen();
          return;
        }
        await notifier.stopPlayback();
        if (!context.mounted) return;
        Navigator.of(context).pop(true);
      },
      // 全屏时绝不能卸掉 NativeVideoPlayer：Dart 全屏依赖底层 platform view。
      // 全屏必须关掉 SafeArea 四边：横屏时 left/right 仍 inset 会在一侧留下大块黑边
      //（共享 ExoPlayer 时底层/顶层 platform view 都会吃到这个约束）。
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: SafeArea(
          left: !isFullScreen,
          top: !isFullScreen,
          right: !isFullScreen,
          bottom: !isFullScreen,
          child: Column(
            children: <Widget>[
              if (isFullScreen)
                Expanded(
                  child: ColoredBox(
                    color: Colors.black,
                    child: _VideoSurface(key: _videoKey),
                  ),
                )
              else
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: ColoredBox(
                    color: Colors.black,
                    child: _VideoSurface(key: _videoKey),
                  ),
                ),
              if (!isFullScreen) ...[
                _videoNameSection(),
                if (!_isDetailExpanded) _collapsedMeta(),
                Expanded(
                  child: Consumer(
                    builder: (context, ref, _) {
                      final playState = ref.watch(playProvider);
                      final playNotifier = ref.read(playProvider.notifier);
                      return CustomScrollView(
                        slivers: <Widget>[
                          SliverToBoxAdapter(child: _videoDetailSection()),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(
                              AppTokens.spaceMd,
                              AppTokens.spaceSm,
                              AppTokens.spaceMd,
                              AppTokens.spaceXl,
                            ),
                            sliver: playState.isLoading
                                ? SliverToBoxAdapter(
                                    child: ClipRRect(
                                      borderRadius: AppTokens.borderCard,
                                      child: Shimmer(
                                        colorOpacity: 0.5,
                                        child: Container(
                                          height: 160,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.surfaceDim,
                                        ),
                                      ),
                                    ),
                                  )
                                : SliverToBoxAdapter(
                                    child: AppSectionCard(
                                      shadow: false,
                                      radius: AppTokens.borderCard,
                                      padding: const EdgeInsets.all(
                                        AppTokens.spaceMd,
                                      ),
                                      child: _PlayEpisodeList(
                                        playState: playState,
                                        playNotifier: playNotifier,
                                      ),
                                    ),
                                  ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _videoNameSection() {
    final videoName = widget.video.vodName ?? '';
    final canDownload =
        widget.playUrlList == null || widget.playUrlList!.isEmpty;
    final scheme = Theme.of(context).colorScheme;

    return AppSectionCard(
      shadow: false,
      radius: AppTokens.borderCard,
      margin: const EdgeInsets.fromLTRB(
        AppTokens.spaceMd,
        AppTokens.spaceSm,
        AppTokens.spaceMd,
        AppTokens.spaceXs,
      ),
      padding: const EdgeInsets.fromLTRB(
        AppTokens.spaceMd,
        AppTokens.spaceXs,
        AppTokens.spaceXs,
        AppTokens.spaceXs,
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: AppTokens.borderCard,
              onTap: () {
                setState(() {
                  _isDetailExpanded = !_isDetailExpanded;
                });
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppTokens.spaceSm,
                  horizontal: AppTokens.spaceXs,
                ),
                child: Text(
                  videoName,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
          if (canDownload)
            IconButton(
              tooltip: '下载',
              visualDensity: VisualDensity.compact,
              onPressed: () {
                Navigator.of(context).pushNamed(
                  AppRoute.downloadSelect,
                  arguments: {'site': widget.site, 'video': widget.video},
                );
              },
              icon: Icon(Icons.cloud_download_rounded, color: scheme.primary),
            ),
          IconButton(
            tooltip: _isDetailExpanded ? '收起详情' : '展开详情',
            visualDensity: VisualDensity.compact,
            onPressed: () {
              setState(() {
                _isDetailExpanded = !_isDetailExpanded;
              });
            },
            icon: Icon(
              _isDetailExpanded
                  ? Icons.expand_less_rounded
                  : Icons.expand_more_rounded,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _collapsedMeta() {
    final parts = <String>[
      if ((widget.video.typeName ?? '').trim().isNotEmpty)
        widget.video.typeName!.trim(),
      if ((widget.video.vodYear ?? '').trim().isNotEmpty)
        widget.video.vodYear!.trim(),
      if ((widget.video.displayScore ?? '').trim().isNotEmpty)
        widget.video.displayScore!.trim(),
    ];
    if (parts.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.spaceLg,
        0,
        AppTokens.spaceLg,
        AppTokens.spaceXs,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          parts.join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _videoDetailSection() {
    if (!_isDetailExpanded) return const SizedBox.shrink();

    return AppSectionCard(
      shadow: false,
      radius: AppTokens.borderCard,
      margin: const EdgeInsets.fromLTRB(
        AppTokens.spaceMd,
        0,
        AppTokens.spaceMd,
        0,
      ),
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Table(
            children: [
              TableRow(
                children: [
                  _infoRow('类型', widget.video.typeName),
                  _infoRow('年份', widget.video.vodYear),
                ],
              ),
              TableRow(
                children: [
                  _infoRow('语言', widget.video.vodLang),
                  _infoRow('评分', widget.video.displayScore),
                ],
              ),
              TableRow(
                children: [
                  _infoRow('导演', widget.video.vodDirector, maxLines: 3),
                  _infoRow('演员', widget.video.vodActor, maxLines: 3),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Text(
            '简介',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Text(
            parse(widget.video.vodContent ?? '').documentElement?.text ?? '',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurfaceVariant.withValues(alpha: 0.9),
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String title, String? content, {int maxLines = 1}) {
    final text = (content ?? '').isEmpty ? '未知' : content!;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.spaceSm),
      child: Text(
        '$title: $text',
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Theme.of(
            context,
          ).colorScheme.onSurfaceVariant.withValues(alpha: 0.9),
        ),
      ),
    );
  }
}

class _VideoSurface extends ConsumerWidget {
  const _VideoSurface({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ready = ref.watch(playProvider.select((s) => s.hasController));
    final controller = ref.read(playProvider.notifier).controller;
    if (!ready || controller == null) {
      return const ShapeLoading(
        size: LoadingSize.small,
        type: LoadingType.point,
        backgroundColor: Colors.black,
      );
    }

    return ClipRect(
      child: NativeVideoPlayer(
        controller: controller,
        overlayBuilder: (context, c) => PlayControlOverlay(controller: c),
        gestureBuilder: (context, c, bridge) => Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.hardEdge,
          children: [
            RepaintBoundary(child: DanmakuOverlay(controller: c)),
            PlayGestures(controller: c, bridge: bridge),
          ],
        ),
      ),
    );
  }
}

class _PlayEpisodeList extends ConsumerStatefulWidget {
  final PlayState playState;
  final PlayNotifier playNotifier;

  const _PlayEpisodeList({required this.playState, required this.playNotifier});

  @override
  ConsumerState<_PlayEpisodeList> createState() => _PlayEpisodeListState();
}

class _PlayEpisodeListState extends ConsumerState<_PlayEpisodeList> {
  static const _pageSize = 50;

  int _vendorIndex = 0;
  int _pageIndex = 0;

  @override
  void initState() {
    super.initState();
    _vendorIndex = widget.playState.currentVendorIndex;
    _pageIndex = widget.playState.currentVideoIndex ~/ _pageSize;
  }

  @override
  void didUpdateWidget(covariant _PlayEpisodeList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playState.currentVendorIndex !=
        widget.playState.currentVendorIndex) {
      _vendorIndex = widget.playState.currentVendorIndex;
      _pageIndex = widget.playState.currentVideoIndex ~/ _pageSize;
    } else if (oldWidget.playState.currentVideoIndex !=
        widget.playState.currentVideoIndex) {
      final page = widget.playState.currentVideoIndex ~/ _pageSize;
      if (page != _pageIndex) {
        setState(() => _pageIndex = page);
      }
    }
  }

  int _pageCountFor(int total) => total == 0 ? 1 : (total / _pageSize).ceil();

  String _rangeLabel(int page, int total) {
    final start = page * _pageSize + 1;
    final end = math.min((page + 1) * _pageSize, total);
    return '$start-$end';
  }

  @override
  Widget build(BuildContext context) {
    final playState = widget.playState;
    final playNotifier = widget.playNotifier;
    final vendors = playState.playUrlsMap.keys.toList();
    if (vendors.isEmpty) {
      return const SizedBox.shrink();
    }

    final site = playState.siteForSave;
    final video = playState.videoForSave;
    final downloadState = ref.watch(downloadProvider);
    final cachedUrls = (site != null && video != null)
        ? {
            for (final t in downloadState.tasks)
              if ('${t.site.key}-${t.video.vodId}' ==
                  '${site.key}-${video.vodId}')
                for (final e in t.episodes)
                  if (e.completed && e.playUrl.url.isNotEmpty) e.playUrl.url,
          }
        : const <String>{};

    final safeVendor = _vendorIndex.clamp(0, vendors.length - 1);
    final playUrls = playState.playUrlsMap.values.elementAt(safeVendor);
    final pageCount = _pageCountFor(playUrls.length);
    final safePage = _pageIndex.clamp(0, pageCount - 1);
    final start = safePage * _pageSize;
    final end = math.min(start + _pageSize, playUrls.length);

    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < vendors.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: AppTokens.spaceXs),
                  child: VCapsule(
                    selected: i == safeVendor,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.spaceMd,
                      vertical: AppTokens.spaceSm,
                    ),
                    onTap: () {
                      setState(() {
                        _vendorIndex = i;
                        _pageIndex = 0;
                      });
                      playNotifier.changeVendorSelected(i);
                    },
                    child: Text(
                      vendors[i],
                      style: textTheme.labelMedium?.copyWith(
                        fontWeight: i == safeVendor
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: i == safeVendor
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (pageCount > 1) ...[
          const SizedBox(height: AppTokens.spaceSm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var page = 0; page < pageCount; page++)
                  Padding(
                    padding: const EdgeInsets.only(right: AppTokens.spaceXs),
                    child: VCapsule(
                      selected: page == safePage,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.spaceMd,
                        vertical: AppTokens.spaceXs,
                      ),
                      onTap: () => setState(() => _pageIndex = page),
                      child: Text(
                        _rangeLabel(page, playUrls.length),
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: page == safePage
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: page == safePage
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppTokens.spaceMd),
        Wrap(
          spacing: AppTokens.spaceSm,
          runSpacing: AppTokens.spaceSm,
          children: [
            for (var i = start; i < end; i++)
              _episodeChip(
                context,
                playUrls[i],
                i,
                i == playState.currentVideoIndex &&
                    safeVendor == playState.currentVendorIndex,
                playNotifier,
                cachedUrls.contains(playUrls[i].url),
              ),
          ],
        ),
      ],
    );
  }

  Widget _episodeChip(
    BuildContext context,
    PlayUrl playUrl,
    int index,
    bool selected,
    PlayNotifier playNotifier,
    bool downloaded,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final vee = VeeColors.of(context);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        VCapsule(
          selected: selected,
          color: vee.capsuleIdle,
          selectedColor: vee.capsuleSelected,
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spaceMd,
            vertical: AppTokens.spaceSm,
          ),
          onTap: () =>
              _onEpisodeTap(context, playUrl, index, selected, playNotifier),
          child: Text(
            selected ? '▶ ${playUrl.name}' : playUrl.name,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
        ),
        if (downloaded)
          Positioned(
            top: -2,
            right: -2,
            child: Icon(
              Icons.download_done_rounded,
              size: 14,
              color: scheme.primary,
            ),
          ),
      ],
    );
  }

  Future<void> _onEpisodeTap(
    BuildContext context,
    PlayUrl playUrl,
    int index,
    bool selected,
    PlayNotifier playNotifier,
  ) async {
    final playState = widget.playState;
    final sameSource =
        selected && playUrl.url == (playState.currentUrl?.url ?? '');

    // 同线路同集再点：正常播放中才确认；失败重试 / 换线路同集直接播
    if (sameSource && !playState.showRefresh) {
      final confirmed = await showAppConfirmDialog(
        context: context,
        title: '重新加载本集？',
        message: '当前正在播放本集，是否重新加载？',
        confirmLabel: '重新加载',
      );
      if (confirmed != true || !mounted) return;
    }

    await playNotifier.changeVideo(index);
  }
}
