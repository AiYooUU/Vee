import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/models/category.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/features/app/providers/app_state_provider.dart';
import 'package:vee/features/home/models/category_state.dart';
import 'package:vee/features/home/models/video_state.dart';
import 'package:vee/features/home/providers/category_state_provider.dart';
import 'package:vee/features/home/providers/video_state_provider.dart';
import 'package:vee/features/tv/tv_routes.dart';
import 'package:vee/features/tv/tv_tokens.dart';
import 'package:vee/features/tv/widgets/tv_backdrop.dart';
import 'package:vee/features/tv/widgets/tv_focus.dart';
import 'package:vee/features/tv/widgets/tv_hero_info.dart';
import 'package:vee/features/tv/widgets/tv_poster.dart';
import 'package:vee/features/user/providers/resource_line_tick.dart';

/// CatTV 首页：全屏背景跟着焦点海报换，左下是影片信息，底部分类 + 海报行。
class TvHomePage extends ConsumerStatefulWidget {
  const TvHomePage({super.key, required this.onOpenSearch});

  final ValueChanged<String> onOpenSearch;

  @override
  ConsumerState<TvHomePage> createState() => _TvHomePageState();
}

class _TvHomePageState extends ConsumerState<TvHomePage> {
  Site? _currentSite;

  /// 焦点海报。焦点移动只改这里，不重建整页。
  final _focused = ValueNotifier<Video?>(null);

  /// 焦点停稳后的海报。背景和信息区跟这个走，快速划过时不反复加载大图。
  final _settled = ValueNotifier<Video?>(null);
  Timer? _settle;

  @override
  void initState() {
    super.initState();
    _focused.addListener(_onFocusedChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _initializeHome());
  }

  @override
  void dispose() {
    _settle?.cancel();
    _focused.dispose();
    _settled.dispose();
    super.dispose();
  }

  void _onFocusedChanged() {
    _settle?.cancel();
    final next = _focused.value;
    if (_settled.value == null) {
      _settled.value = next;
      return;
    }
    _settle = Timer(TvTokens.backdropDebounce, () {
      if (mounted) _settled.value = _focused.value;
    });
  }

  Site? _homeSiteOf(List<Site>? sites) {
    if (sites == null || sites.isEmpty) return null;
    return sites.where((item) => item.isHomeSite).firstOrNull ?? sites.first;
  }

  Future<void> _initializeHome() async {
    final site = _homeSiteOf(ref.read(appStateProvider).value?.siteList);
    if (site != null) await _switchSite(site);
  }

  Future<void> _switchSite(Site site) async {
    _currentSite = site;
    _focused.value = null;
    _settled.value = null;
    ref.read(videoStateProvider.notifier).prepareForSiteSwitch(site);
    await ref.read(categoryStateProvider.notifier).loadCategoriesBySite(site);
    if (!mounted) return;
    await ref.read(videoStateProvider.notifier).loadVideosByCategory();
  }

  void _open(Site site, Video video) {
    if (site.key == 'douban') {
      final name = video.vodName?.trim() ?? '';
      if (name.isNotEmpty) widget.onOpenSearch(name);
      return;
    }
    unawaited(openTvDetail(context, site, video));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(resourceLineTickProvider, (previous, next) {
      if (previous == next) return;
      _currentSite = null;
      unawaited(_initializeHome());
    });
    // 外壳顶栏切了首页站源，或线路刷新后站源变了
    ref.listen(appStateProvider, (previous, next) {
      final site = _homeSiteOf(next.value?.siteList);
      if (site == null || site.key == _currentSite?.key) return;
      unawaited(_switchSite(site));
    });
    ref.listen(videoStateProvider, (previous, next) {
      if (next.videos.isEmpty) return;
      final focused = _focused.value;
      final match = focused == null
          ? null
          : next.videos.where((v) => v.vodId == focused.vodId).firstOrNull;
      if (match == null) {
        _focused.value = next.videos.first;
        return;
      }
      // 评分补全后列表里换成了新对象，信息区直接用新的
      if (!identical(match, focused)) {
        _focused.value = match;
        if (_settled.value?.vodId == match.vodId) _settled.value = match;
      }
    });

    final appState = ref.watch(appStateProvider);
    return appState.when(
      loading: () => const _Message('配置加载中…', loading: true),
      error: (error, _) => _Message('$error'),
      data: (state) {
        final site = _currentSite ?? _homeSiteOf(state.siteList);
        if (site == null) return const _Message('这条线路里没有站源');
        return Stack(
          fit: StackFit.expand,
          children: [
            ValueListenableBuilder<Video?>(
              valueListenable: _settled,
              builder: (context, video, _) => TvBackdrop(video: video),
            ),
            _content(site),
          ],
        );
      },
    );
  }

  Widget _content(Site site) {
    final categories = ref.watch(categoryStateProvider);
    final videos = ref.watch(videoStateProvider);
    final side = context.tvs(48);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              side,
              context.tvs(TvTokens.navHeight + 24),
              side,
              context.tvs(12),
            ),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: FractionallySizedBox(
                widthFactor: 0.52,
                child: ValueListenableBuilder<Video?>(
                  valueListenable: _settled,
                  builder: (context, video, _) => AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: video == null
                        ? const SizedBox.shrink()
                        : TvHeroInfo(
                            key: ValueKey(video.vodId),
                            video: video,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: context.tvs(44), child: _categories(categories)),
        SizedBox(height: context.tvs(8)),
        SizedBox(height: context.tvs(196), child: _row(site, videos)),
        SizedBox(height: context.tvs(14)),
      ],
    );
  }

  Widget _categories(CategoryState categories) {
    // 手机顶栏用三角展开子分类；TV 横条直接展平叶子，才能显示全。
    final list = Category.browseLeaves(categories.categories);
    if (list.isEmpty) return const SizedBox.shrink();
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: EdgeInsets.symmetric(
        horizontal: context.tvs(48),
        vertical: context.tvs(4),
      ),
      itemCount: list.length,
      separatorBuilder: (_, _) => SizedBox(width: context.tvs(10)),
      itemBuilder: (context, index) {
        final category = list[index];
        return TvChip(
          label: category.name,
          dense: true,
          selected: category.id == categories.selected?.id,
          onPressed: () {
            if (category.id == categories.selected?.id) return;
            ref.read(categoryStateProvider.notifier).changeCategory(category);
            unawaited(
              ref.read(videoStateProvider.notifier).loadVideosByCategory(),
            );
          },
        );
      },
    );
  }

  Widget _row(Site site, VideoState videos) {
    if (videos.isLoading && videos.videos.isEmpty) {
      return const _Message('加载中…', loading: true);
    }
    if (videos.error != null && videos.videos.isEmpty) {
      return _Message(videos.error!);
    }
    if (videos.videos.isEmpty) return const _Message('这个分类没有内容');
    final category = ref.read(categoryStateProvider).selected;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (!videos.canLoadMore || videos.isLoading) return false;
        final metrics = notification.metrics;
        if (metrics.pixels > metrics.maxScrollExtent - context.tvs(480)) {
          unawaited(ref.read(videoStateProvider.notifier).loadMore());
        }
        return false;
      },
      child: ListView.separated(
        key: PageStorageKey('tv-row-${site.key}-${category?.id}'),
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: EdgeInsets.symmetric(
          horizontal: context.tvs(48),
          vertical: context.tvs(8),
        ),
        itemCount: videos.videos.length,
        separatorBuilder: (_, _) => SizedBox(width: context.tvs(18)),
        itemBuilder: (context, index) {
          final video = videos.videos[index];
          return SizedBox(
            width: context.tvs(108),
            child: TvPoster(
              autofocus: index == 0,
              title: video.vodName ?? '',
              imageUrl: video.vodPic,
              cachePath: video.vodPicCache,
              score: video.displayScore,
              onFocusChange: (focused) {
                if (focused) _focused.value = video;
              },
              onPressed: () => _open(site, video),
            ),
          );
        },
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text, {this.loading = false});

  final String text;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (loading) ...[
            SizedBox(
              width: context.tvs(18),
              height: context.tvs(18),
              child: const CircularProgressIndicator(
                strokeWidth: 2,
                color: TvTokens.accent,
              ),
            ),
            SizedBox(width: context.tvs(10)),
          ],
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: TvTokens.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
