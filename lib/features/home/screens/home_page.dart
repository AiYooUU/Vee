import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/enums/loading_size.dart';
import 'package:vee/core/enums/loading_type.dart';
import 'package:vee/core/models/category.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/themes/theme.dart';
import 'package:vee/core/utils/custom_menu.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/features/app/providers/app_state_provider.dart';
import 'package:vee/features/app/providers/nav_index_provider.dart';
import 'package:vee/features/home/providers/category_state_provider.dart';
import 'package:vee/features/home/providers/home_drawer_provider.dart';
import 'package:vee/features/home/providers/video_state_provider.dart';
import 'package:vee/features/home/screens/widgets/category_ui.dart';
import 'package:vee/features/home/screens/widgets/site_drawer.dart';
import 'package:vee/features/home/screens/widgets/video_ui.dart';
import 'package:vee/features/user/providers/user_settings_provider.dart';
import 'package:vee/route.dart';
import 'package:vee/shared/ui/v_glass.dart';
import 'package:vee/shared/ui/v_glass_bar.dart';
import 'package:vee/shared/ui/v_toast.dart';
import 'package:vee/shared/widgets/app_empty_state.dart';
import 'package:vee/shared/widgets/app_scaffold.dart';
import 'package:vee/shared/widgets/masonry_grid.dart';
import 'package:vee/shared/widgets/notice_alert.dart';
import 'package:vee/shared/widgets/shape_loading.dart';
import 'package:vee/shared/widgets/update.dart';
import 'package:shimmer_animation/shimmer_animation.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  Site? _currentSite;
  final ScrollController _videoScrollController = ScrollController();
  final ScrollController _categoryScrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeHome();
      _maybeShowStartupDialogs();
      _maybeAutoUpdateSites();
    });
  }

  @override
  void dispose() {
    _videoScrollController.dispose();
    _categoryScrollController.dispose();
    super.dispose();
  }

  void _scrollVideosToTop({bool animate = true}) {
    if (!_videoScrollController.hasClients) return;
    if (animate) {
      _videoScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _videoScrollController.jumpTo(0);
    }
  }

  void _scrollCategoriesToStart() {
    if (!_categoryScrollController.hasClients) return;
    _categoryScrollController.jumpTo(0);
  }

  /// 初始化
  Future<void> _initializeHome() async {
    final appState = ref.read(appStateProvider).value;
    if (appState == null || appState.siteList.isEmpty) return;

    _currentSite =
        appState.siteList.where((site) => site.isHomeSite).firstOrNull ??
        appState.siteList.first;

    ref
        .read(videoStateProvider.notifier)
        .prepareForSiteSwitch(_currentSite!);
    await ref
        .read(categoryStateProvider.notifier)
        .loadCategoriesBySite(_currentSite!);
    if (!mounted) return;

    await ref.read(videoStateProvider.notifier).loadVideosByCategory();
  }

  /// 启动弹窗：先通知，再升级（依次显示，避免叠层）
  Future<void> _maybeShowStartupDialogs() async {
    await _checkNotice();
    if (!mounted) return;
    await _checkAppVersion();
  }

  /// 远程通知（JSON）：确认后不再弹出；稍后提醒则下次启动再弹
  Future<void> _checkNotice() async {
    final notice = await Vee.checkNotice();
    if (!notice.shouldNotice) return;
    if (notice.noticeContent.trim().isEmpty) return;

    if (Vee.isNoticeDismissed(notice)) return;

    if (!mounted) return;
    final confirmed = await NoticeAlert.show(context, notice);
    if (confirmed == true) {
      await Vee.dismissNotice(notice);
    }
  }

  /// 检测App更新
  Future<void> _checkAppVersion() async {
    final checkVersion = await Vee.checkAppVersion();
    if (checkVersion != null) {
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (context) => Update(
          version: checkVersion.latestVersion,
          changelog: checkVersion.releaseNotes,
          downloadUrl: checkVersion.downloadUrl,
        ),
      );
    }
  }

  /// 每天首次打开时自动更新线路
  Future<void> _maybeAutoUpdateSites() async {
    try {
      final updated = await ref
          .read(appStateProvider.notifier)
          .maybeAutoUpdateSites();
      if (!updated || !mounted) return;
      unawaited(VToast.show(context, message: '线路已自动更新'));
    } catch (_) {}
  }

  /// 更改站源
  Future<void> _onSiteChanged(Site newSite) async {
    setState(() {
      _currentSite = newSite;
    });

    // 先清旧封面；CMS 拉分类期间走整体等待，分类就绪后再进封面骨架。
    ref.read(videoStateProvider.notifier).prepareForSiteSwitch(newSite);
    await ref
        .read(categoryStateProvider.notifier)
        .loadCategoriesBySite(newSite);
    if (!mounted) return;

    await ref.read(videoStateProvider.notifier).loadVideosByCategory();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollCategoriesToStart();
      _scrollVideosToTop(animate: false);
    });
  }

  Widget _errorView(BuildContext context, String message) {
    final theme = Theme.of(context);
    final detail = message.trim();
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.spaceXl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              Icons.cloud_off_rounded,
              size: 36,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: AppTokens.spaceMd),
            Text(
              '站源暂时打不开',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (detail.isNotEmpty) ...[
              const SizedBox(height: AppTokens.spaceSm),
              Text(
                detail,
                textAlign: TextAlign.center,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: AppTokens.spaceLg),
            FilledButton(
              onPressed: () =>
                  ref.read(videoStateProvider.notifier).loadVideosByCategory(),
              child: const Text('重试'),
            ),
          ],
        ),
      ),
    );
  }

  /// 有线路但没有可显示的站源（无线路由根级 SetupGatePage 处理）
  Widget _noSiteView(BuildContext context) {
    return AppScaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppEmptyState(
              message: '当前线路没有可显示的站源',
              subtitle: '在「站源管理」中启用站源，或切换到其他线路',
            ),
            FilledButton.icon(
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoute.siteManage),
              icon: const Icon(Icons.tune),
              label: const Text('站源管理'),
            ),
          ],
        ),
      ),
    );
  }

  /// 切换分类
  void _onCategoryChanged(Category newCategory) {
    ref.read(categoryStateProvider.notifier).changeCategory(newCategory);
    ref.read(videoStateProvider.notifier).loadVideosByCategory();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scrollVideosToTop(animate: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(appStateProvider);
    final categoryState = ref.watch(categoryStateProvider);
    final videoState = ref.watch(videoStateProvider);
    final homeWaterfall =
        ref.watch(userSettingsProvider).value?.homeWaterfall ?? false;

    final searchableList =
        appState.value?.siteList.where((e) => e.searchable).toList() ?? [];

    // 设置页改主页站源后，立刻同步到当前主页内容
    ref.listen(appStateProvider, (previous, next) {
      final home = next.value?.siteList.where((s) => s.isHomeSite).firstOrNull;
      if (home == null) return;
      if (_currentSite?.key == home.key) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _onSiteChanged(home);
      });
    });

    // 分类切换后列表重新加载完成时，确保滚回顶部
    ref.listen(videoStateProvider, (previous, next) {
      final wasLoading = previous?.isLoading ?? false;
      if (wasLoading && !next.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_videoScrollController.hasClients) return;
          _videoScrollController.jumpTo(0);
        });
      }
    });

    bool wideCover = categoryState.currentSite?.wideCover ?? false;
    final glassTint = Theme.of(context).brightness == Brightness.dark
        ? const Color(0x662C2C3A)
        : const Color(0x99FFFFFF);

    if (appState.value?.siteList.isEmpty ?? false) {
      return _noSiteView(context);
    }

    return OrientationBuilder(
      builder: (context, orientation) {
        // 仅在首页是当前路由时改系统栏，避免播放页全屏时被这里的 edgeToEdge 抢回去
        final isCurrent = ModalRoute.of(context)?.isCurrent ?? false;
        if (isCurrent) {
          VeeTheme.syncSystemUi(
            mode: orientation == Orientation.landscape
                ? SystemUiMode.immersiveSticky
                : SystemUiMode.edgeToEdge,
            brightness: Theme.of(context).brightness,
          );
        }
        return AppScaffold(
          backgroundColor: Colors.transparent,
          extendBodyBehindAppBar: true,
          onDrawerChanged: (isOpened) {
            ref.read(homeDrawerOpenProvider.notifier).setOpen(isOpened);
          },
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            flexibleSpace: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onDoubleTap: _scrollVideosToTop,
            ),
            title: Builder(
              builder: (context) => GestureDetector(
                onTap: () => Scaffold.of(context).openDrawer(),
                onDoubleTap: _scrollVideosToTop,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        _currentSite?.displayName ?? '',
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_drop_down_rounded,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
            centerTitle: true,
            actions: [
              IconButton(
                tooltip: '搜索',
                onPressed: () {
                  ref.read(navIndexProvider.notifier).changeNavIndex(0);
                },
                icon: const Icon(Icons.search_rounded),
              ),
              Padding(
                padding: const EdgeInsets.only(right: AppTokens.spaceSm),
                child: IconButton(
                  tooltip: '历史',
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoute.history),
                  icon: const Icon(Icons.history_rounded),
                ),
              ),
            ],
          ),
          drawer: appState.when(
            data: (state) => SiteDrawer(
              sites: state.siteList,
              current: _currentSite,
              onSiteChange: _onSiteChanged,
            ),
            error: (e, _) => Center(child: Text('错误: $e')),
            loading: () => null,
          ),
          body: Padding(
            padding: EdgeInsets.fromLTRB(
              AppTokens.spaceSm,
              MediaQuery.paddingOf(context).top + kToolbarHeight,
              AppTokens.spaceSm,
              0,
            ),
            child: Column(
              children: [
                VGlassBar(
                  height: 48 * AppTokens.uiScale(context),
                  blur: AppTokens.blurMd,
                  tint: glassTint,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.spaceSm,
                    vertical: AppTokens.spaceSm,
                  ),
                  child: categoryState.isLoading
                      ? const CategoryBarSkeleton()
                      : CategoryBar(
                          categories: categoryState.categories,
                          selected: categoryState.selected,
                          scrollController: _categoryScrollController,
                          onChanged: _onCategoryChanged,
                        ),
                ),
                const SizedBox(height: AppTokens.spaceSm),
                Expanded(
                  child: VGlass(
                    borderRadius: AppTokens.borderCard,
                    blur: AppTokens.blurMd,
                    tint: glassTint,
                    child: categoryState.isLoading
                        ? const ShapeLoading(
                            size: LoadingSize.small,
                            type: LoadingType.square,
                            backgroundColor: Colors.transparent,
                          )
                        : (videoState.error ?? '').isNotEmpty
                        ? _errorView(context, videoState.error ?? '')
                        : _videoItemUI(
                            context,
                            videoState.isLoading,
                            wideCover,
                            homeWaterfall && !wideCover,
                            wideCover
                                ? 1
                                : appState.value?.imageSize ?? 3,
                            0.69,
                            _currentSite,
                            videoState.canLoadMore,
                            videoState.videos,
                            ref.read(videoStateProvider.notifier).loadMore,
                            _videoScrollController,
                            searchableList,
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

Widget _videoItemUI(
  BuildContext context,
  bool isLoading,
  bool wideCover,
  bool waterfall,
  int crossAxisCount,
  double aspectRatio,
  Site? site,
  bool canLoadMore,
  List<Video> videos,
  VoidCallback loadMoreData,
  ScrollController scrollController,
  List<Site> searchableList,
) {
  final bottomPad = AppTokens.bottomNavClearance(context);
  final listPadding = EdgeInsets.fromLTRB(
    AppTokens.spaceXs,
    AppTokens.spaceSm,
    AppTokens.spaceXs,
    bottomPad,
  );

  if (videos.isEmpty && !isLoading) {
    return AppEmptyState(
      message: '这里暂时没有内容',
      subtitle: '换个站源 / 分类，或切换网络后再试',
      padding: EdgeInsets.only(bottom: bottomPad * 0.35),
    );
  }

  // 宽封面：一行一张，高度由真实宽高比决定（ListView，不用固定 childAspectRatio）
  if (wideCover) {
    if (isLoading) {
      return ListView.separated(
        controller: scrollController,
        padding: listPadding,
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(height: AppTokens.spaceMd),
        itemBuilder: (context, index) {
          return AspectRatio(
            aspectRatio: 1.85,
            child: ClipRRect(
              borderRadius: AppTokens.borderCard,
              child: Shimmer(
                child: Container(
                  color: Theme.of(context).colorScheme.surfaceDim,
                ),
              ),
            ),
          );
        },
      );
    }

    return ListView.separated(
      controller: scrollController,
      padding: listPadding,
      itemCount: videos.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppTokens.spaceMd),
      itemBuilder: (context, index) {
        if (index == videos.length - 2 && canLoadMore && !isLoading) {
          loadMoreData();
        }
        return VideoUI(
          video: videos[index],
          site: site!,
          sites: searchableList,
          onLongPress: (site, video) => showCustomMenu(context, site, video),
        );
      },
    );
  }

  // 瀑布流：列数跟随「封面大小」，高度按真实比例错落
  if (waterfall) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (!canLoadMore || isLoading) return false;
        final metrics = notification.metrics;
        if (metrics.pixels >= metrics.maxScrollExtent - 480) {
          loadMoreData();
        }
        return false;
      },
      child: CustomScrollView(
        controller: scrollController,
        slivers: [
          SliverPadding(
            padding: listPadding,
            sliver: SliverToBoxAdapter(
              child: isLoading
                  ? MasonryGrid(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: AppTokens.spaceSm,
                      crossAxisSpacing: AppTokens.spaceSm,
                      children: List.generate(crossAxisCount * 3, (index) {
                        const ratios = [0.69, 0.85, 0.58, 0.75];
                        return AspectRatio(
                          aspectRatio: ratios[index % ratios.length],
                          child: ClipRRect(
                            borderRadius: AppTokens.borderCard,
                            child: Shimmer(
                              child: Container(
                                color: Theme.of(
                                  context,
                                ).colorScheme.surfaceDim,
                              ),
                            ),
                          ),
                        );
                      }),
                    )
                  : MasonryGrid(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: AppTokens.spaceSm,
                      crossAxisSpacing: AppTokens.spaceSm,
                      children: [
                        for (final video in videos)
                          VideoUI(
                            video: video,
                            site: site!,
                            sites: searchableList,
                            waterfall: true,
                            onLongPress: (site, video) =>
                                showCustomMenu(context, site, video),
                          ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  final gridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: crossAxisCount,
    childAspectRatio: aspectRatio,
    mainAxisSpacing: AppTokens.spaceSm,
    crossAxisSpacing: AppTokens.spaceSm,
  );

  return isLoading
      ? GridView.builder(
          controller: scrollController,
          padding: listPadding,
          gridDelegate: gridDelegate,
          itemBuilder: (context, index) {
            return ClipRRect(
              borderRadius: AppTokens.borderCard,
              child: Shimmer(
                child: Container(
                  color: Theme.of(context).colorScheme.surfaceDim,
                ),
              ),
            );
          },
        )
      : GridView.builder(
          controller: scrollController,
          padding: listPadding,
          itemCount: videos.length,
          gridDelegate: gridDelegate,
          itemBuilder: (context, index) {
            if (index == videos.length - 2 && canLoadMore && !isLoading) {
              loadMoreData();
            }
            return VideoUI(
              video: videos[index],
              site: site!,
              sites: searchableList,
              onLongPress: (site, video) =>
                  showCustomMenu(context, site, video),
            );
          },
        );
}
