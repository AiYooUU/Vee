import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:better_native_video_player/better_native_video_player.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/enums/loading_size.dart';
import 'package:vee/core/enums/loading_type.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/themes/theme.dart';
import 'package:vee/core/themes/vee_colors.dart';
import 'package:vee/core/spiders/spider.dart';
import 'package:vee/core/utils/encrypted_cover.dart';
import 'package:vee/core/utils/spider_manager.dart';
import 'package:vee/core/utils/play_url_format_cache.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/features/app/providers/app_state_provider.dart';
import 'package:vee/features/download/providers/download_provider.dart';
import 'package:vee/features/favorite/providers/favorite_provider.dart';
import 'package:vee/features/play/models/play_state.dart';
import 'package:vee/features/play/providers/play_provider.dart';
import 'package:vee/features/play/providers/danmaku_session_provider.dart';
import 'package:vee/features/play/screens/widgets/danmaku_overlay.dart';
import 'package:vee/features/play/screens/widgets/play_control_overlay.dart';
import 'package:vee/features/play/screens/widgets/play_gestures.dart';
import 'package:vee/features/play/widgets/play_score_badges.dart';
import 'package:vee/features/tv/tv_tokens.dart';
import 'package:vee/route.dart';
import 'package:vee/shared/providers/wallpaper_provider.dart';
import 'package:vee/shared/ui/app_wallpaper.dart';
import 'package:vee/shared/ui/v_capsule.dart';
import 'package:vee/shared/ui/v_glass.dart';
import 'package:vee/shared/ui/v_toast.dart';
import 'package:vee/shared/widgets/app_dialogs.dart';
import 'package:vee/shared/widgets/shape_loading.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:vee_core/vee_core.dart';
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
  final _videoKey = GlobalKey();
  final _spiderCancel = SpiderCancelToken();
  Video? _enriched;
  bool _swapping = false;
  bool _synopsisExpanded = false;

  Video get video => _enriched ?? widget.video;
  Site get site => widget.site;

  /// 深色主题用影院白字；浅色（含浅壁纸）跟 ColorScheme，避免白字糊在亮底上。
  bool _cinemaDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  Color _fg(BuildContext context) => _cinemaDark(context)
      ? Colors.white
      : Theme.of(context).colorScheme.onSurface;

  Color _fgMuted(BuildContext context) => _cinemaDark(context)
      ? const Color(0xB3FFFFFF)
      : Theme.of(context).colorScheme.onSurfaceVariant;

  Color _glassTint(BuildContext context) =>
      _cinemaDark(context) ? const Color(0x33FFFFFF) : const Color(0xB3FFFFFF);

  @override
  void initState() {
    super.initState();
    Future.microtask(_bootstrap);
    unawaited(_loadDetail());
    WakelockPlus.enable();
  }

  /// 补齐简介 / 多源评分；CSS 站仍会先读页面选择器。
  Future<void> _loadDetail() async {
    final spider = instance(widget.site.spider, widget.site);
    if (spider == null) return;
    try {
      final next = await spider.completeDetail(
        widget.video,
        kinds: ScoreKind.values.toSet(),
        cancel: _spiderCancel,
      );
      if (!mounted) return;
      setState(() => _enriched = next);
    } catch (_) {}
  }

  Future<void> _toggleFavorite(bool saved) async {
    final favorites = ref.read(favoriteProvider).value?.favorites ?? const [];
    if (saved) {
      final item = favorites.firstWhere(
        (entry) =>
            entry.site.key == site.key && entry.video.vodId == video.vodId,
      );
      await ref.read(favoriteProvider.notifier).deleteFavorite(item);
      if (mounted) unawaited(VToast.show(context, message: '已取消收藏'));
    } else {
      Vee.addToFavorites(site, video);
      ref.invalidate(favoriteProvider);
      if (mounted) unawaited(VToast.show(context, message: '已收藏', ok: true));
    }
  }

  Future<void> _download() async {
    await Navigator.of(context).pushNamed(
      AppRoute.downloadSelect,
      arguments: {'site': site, 'video': video},
    );
  }

  static String _normalize(String? name) => (name ?? '')
      .toLowerCase()
      .replaceAll(RegExp(r'[\s·・:：\-—_,，.。!！?？()（）\[\]【】《》]'), '');

  /// 换源：并发搜各站同名影片，选中后替换当前播放页（与 TV 一致）。
  Future<void> _swapSource() async {
    if (_swapping) return;
    final target = _normalize(video.vodName);
    if (target.isEmpty) return;
    final sites = (ref.read(appStateProvider).value?.siteList ?? const <Site>[])
        .where((item) => item.searchable && item.key != site.key)
        .toList();
    if (sites.isEmpty) {
      await VToast.show(context, message: '没有其它可搜索的站源', ok: false);
      return;
    }
    setState(() => _swapping = true);
    final cancel = SpiderCancelToken();
    final found = <({Site site, Video video})>[];
    await Future.wait(
      sites.map((candidate) async {
        final spider = instance(candidate.spider, candidate);
        if (spider == null) return;
        try {
          final slice = await spider
              .searchPage(video.vodName, cancel: cancel)
              .timeout(const Duration(seconds: 12));
          for (final hit in slice.videos) {
            if (_normalize(hit.vodName) == target) {
              found.add((site: candidate, video: hit));
            }
          }
        } catch (_) {}
      }),
    );
    cancel.cancel();
    if (!mounted) return;
    setState(() => _swapping = false);
    if (found.isEmpty) {
      await VToast.show(context, message: '其它站源没有找到同名影片', ok: false);
      return;
    }
    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: found.length,
            itemBuilder: (context, i) {
              final item = found[i];
              final meta = tvMetaLine([
                item.video.vodYear,
                item.video.typeName,
                item.video.vodRemarks,
              ]);
              return ListTile(
                title: Text(item.site.displayName),
                subtitle: meta.isEmpty ? null : Text(meta),
                onTap: () => Navigator.pop(ctx, i),
              );
            },
          ),
        );
      },
    );
    if (picked == null || !mounted) return;
    final next = found[picked];
    PlayUrlFormatCache.instance.prefetch(next.site, next.video);
    await ref.read(playProvider.notifier).stopPlayback();
    if (!mounted) return;
    await Navigator.of(context).pushReplacementNamed(
      AppRoute.play,
      arguments: {'site': next.site, 'video': next.video, 'fromHistory': false},
    );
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
            video,
            updatePlayUrl: true,
            cancel: _spiderCancel,
          )
        : PlayUrlFormatCache.instance.obtain(
            widget.site,
            video,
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
        video,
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
        video,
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
      // 状态栏区域保持纯黑（跟播放器一致），避免沉浸封面色透上去。
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: VeeTheme.overlayStyle(Brightness.dark),
        child: Scaffold(
          backgroundColor: Colors.black,
          body: isFullScreen
              ? ColoredBox(
                  color: Colors.black,
                  child: _VideoSurface(key: _videoKey),
                )
              : Column(
                  children: [
                    ColoredBox(
                      color: Colors.black,
                      child: SafeArea(
                        bottom: false,
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: _VideoSurface(key: _videoKey),
                        ),
                      ),
                    ),
                    Expanded(
                      child: SafeArea(top: false, child: _immersiveBody()),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _immersiveBody() {
    final favorites = ref.watch(favoriteProvider).value?.favorites ?? const [];
    final saved = favorites.any(
      (item) => item.site.key == site.key && item.video.vodId == video.vodId,
    );
    final canDownload =
        widget.playUrlList == null || widget.playUrlList!.isEmpty;
    final wallpaperUrl = ref.watch(effectiveWallpaperUrlProvider);

    return Stack(
      fit: StackFit.expand,
      children: [
        AppWallpaper(imageUrl: wallpaperUrl),
        Consumer(
          builder: (context, ref, _) {
            final playState = ref.watch(playProvider);
            final playNotifier = ref.read(playProvider.notifier);
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.spaceMd,
                    AppTokens.spaceMd,
                    AppTokens.spaceMd,
                    AppTokens.spaceSm,
                  ),
                  sliver: SliverToBoxAdapter(child: _metaBlock()),
                ),
                SliverPadding(
                  padding: const EdgeInsets.all(AppTokens.spaceMd),
                  sliver: SliverToBoxAdapter(
                    child: _actionRow(saved: saved, canDownload: canDownload),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.spaceMd,
                    0,
                    AppTokens.spaceMd,
                    AppTokens.spaceXl,
                  ),
                  sliver: (() {
                    final cinema = _cinemaDark(context);
                    final tint = _glassTint(context);
                    return SliverToBoxAdapter(
                      child: playState.isLoading
                          ? VGlass(
                              tint: tint,
                              padding: const EdgeInsets.all(AppTokens.spaceMd),
                              child: ClipRRect(
                                borderRadius: AppTokens.borderCard,
                                child: Shimmer(
                                  colorOpacity: 0.35,
                                  child: Container(
                                    height: 160,
                                    color: cinema
                                        ? Colors.white.withValues(alpha: 0.08)
                                        : Theme.of(context)
                                              .colorScheme
                                              .onSurface
                                              .withValues(alpha: 0.06),
                                  ),
                                ),
                              ),
                            )
                          : VGlass(
                              tint: tint,
                              padding: const EdgeInsets.all(AppTokens.spaceMd),
                              child: _PlayEpisodeList(
                                playState: playState,
                                playNotifier: playNotifier,
                                cinema: cinema,
                              ),
                            ),
                    );
                  })(),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _metaBlock() {
    final year = (video.vodYear ?? '').trim();
    final scores = video.scores?.scores ?? const <MediaScore>[];
    // 站源简介优先；外部评分库（OMDB/TMDB）常带回英文 Plot，不能盖住中文站内简介
    var synopsis = tvPlainText(video.vodContent);
    if (synopsis.isEmpty) synopsis = tvPlainText(video.scores?.synopsis);
    final fg = _fg(context);
    final muted = _fgMuted(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PosterThumb(imageUrl: video.vodPic, cachePath: video.vodPicCache),
        const SizedBox(width: AppTokens.spaceMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                video.vodName ?? '',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fg,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                  letterSpacing: -0.2,
                ),
              ),
              if (year.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  year,
                  style: TextStyle(
                    color: muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (scores.isNotEmpty ||
                  (video.displayScore ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                PlayScoreBadges(scores: scores, fallback: video.displayScore),
              ],
              if (synopsis.isNotEmpty) ...[
                const SizedBox(height: 8),
                _ExpandableSynopsis(
                  text: synopsis,
                  expanded: _synopsisExpanded,
                  onToggle: () =>
                      setState(() => _synopsisExpanded = !_synopsisExpanded),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _actionRow({required bool saved, required bool canDownload}) {
    final favLabel = saved ? '已收藏' : '收藏';
    final swapLabel = _swapping ? '搜索中…' : '换源';
    return Row(
      children: [
        Expanded(
          child: _ActionChip(
            label: favLabel,
            icon: saved ? Icons.star_rounded : Icons.star_outline_rounded,
            onTap: () => _toggleFavorite(saved),
          ),
        ),
        const SizedBox(width: AppTokens.spaceSm),
        Expanded(
          child: _ActionChip(
            label: '下载',
            icon: Icons.cloud_download_rounded,
            onTap: canDownload ? _download : null,
          ),
        ),
        const SizedBox(width: AppTokens.spaceSm),
        Expanded(
          child: _ActionChip(
            label: swapLabel,
            icon: Icons.swap_horiz_rounded,
            onTap: _swapping ? null : _swapSource,
          ),
        ),
      ],
    );
  }
}

class _ExpandableSynopsis extends StatelessWidget {
  const _ExpandableSynopsis({
    required this.text,
    required this.expanded,
    required this.onToggle,
  });

  static const _collapsedLines = 3;

  final String text;
  final bool expanded;
  final VoidCallback onToggle;

  TextStyle _bodyStyle(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      color: dark
          ? const Color(0xB3FFFFFF)
          : Theme.of(context).colorScheme.onSurfaceVariant,
      fontSize: 13,
      height: 1.45,
    );
  }

  bool _overflows(BuildContext context, double maxWidth) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: _bodyStyle(context)),
      maxLines: _collapsedLines,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    return painter.didExceedMaxLines;
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final toggleColor = dark
        ? Colors.white
        : Theme.of(context).colorScheme.onSurface;
    return LayoutBuilder(
      builder: (context, constraints) {
        final canExpand = _overflows(context, constraints.maxWidth);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: canExpand ? onToggle : null,
              child: Text(
                text,
                maxLines: expanded ? null : _collapsedLines,
                overflow: expanded
                    ? TextOverflow.visible
                    : TextOverflow.ellipsis,
                style: _bodyStyle(context),
              ),
            ),
            if (canExpand) ...[
              const SizedBox(height: 4),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onToggle,
                child: Text(
                  expanded ? '收起' : '展开',
                  style: TextStyle(
                    color: toggleColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _PosterThumb extends StatelessWidget {
  const _PosterThumb({this.imageUrl, this.cachePath});

  final String? imageUrl;
  final String? cachePath;

  @override
  Widget build(BuildContext context) {
    const w = 96.0;
    const h = 138.0;
    Widget image;
    final cache = cachePath ?? '';
    if (cache.isNotEmpty) {
      image = Image.file(
        File(cache),
        fit: BoxFit.cover,
        width: w,
        height: h,
        errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF22222C)),
      );
    } else {
      final url = imageUrl ?? '';
      image = url.isEmpty
          ? const ColoredBox(color: Color(0xFF22222C))
          : CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              width: w,
              height: h,
              cacheManager: coverCacheManager(url),
              fadeInDuration: Duration.zero,
              errorWidget: (_, _, _) =>
                  const ColoredBox(color: Color(0xFF22222C)),
            );
    }
    return ClipRRect(
      borderRadius: AppTokens.borderCard,
      child: SizedBox(width: w, height: h, child: image),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({required this.label, required this.icon, this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? Colors.white : Theme.of(context).colorScheme.onSurface;
    final tint = dark ? const Color(0x33FFFFFF) : const Color(0xB3FFFFFF);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppTokens.borderCapsule,
        child: VGlass(
          tint: tint,
          borderRadius: AppTokens.borderCapsule,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Opacity(
            opacity: onTap == null ? 0.45 : 1,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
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
  final bool cinema;

  const _PlayEpisodeList({
    required this.playState,
    required this.playNotifier,
    this.cinema = false,
  });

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

    final cinema = widget.cinema;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final idleColor = cinema
        ? Colors.white.withValues(alpha: 0.08)
        : VeeColors.of(context).capsuleIdle;
    final selectedColor = cinema
        ? Colors.white.withValues(alpha: 0.22)
        : VeeColors.of(context).capsuleSelected;
    Color labelColor(bool selected) {
      if (cinema) {
        return selected ? Colors.white : const Color(0xB3FFFFFF);
      }
      return selected ? scheme.primary : scheme.onSurfaceVariant;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppTokens.spaceSm),
          child: Text(
            '选集',
            style: TextStyle(
              color: cinema ? Colors.white : scheme.onSurface,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < vendors.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: AppTokens.spaceXs),
                  child: VCapsule(
                    selected: i == safeVendor,
                    color: idleColor,
                    selectedColor: selectedColor,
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
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: labelColor(i == safeVendor),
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
                      color: idleColor,
                      selectedColor: selectedColor,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.spaceMd,
                        vertical: AppTokens.spaceXs,
                      ),
                      onTap: () => setState(() => _pageIndex = page),
                      child: Text(
                        _rangeLabel(page, playUrls.length),
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: page == safePage
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: labelColor(page == safePage),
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
                idleColor,
                selectedColor,
                labelColor,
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
    Color idleColor,
    Color selectedColor,
    Color Function(bool selected) labelColor,
  ) {
    final scheme = Theme.of(context).colorScheme;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        VCapsule(
          selected: selected,
          color: idleColor,
          selectedColor: selectedColor,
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
              color: labelColor(selected),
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
              color: widget.cinema ? Colors.white : scheme.primary,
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
