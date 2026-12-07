import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/enums/loading_size.dart';
import 'package:vee/core/enums/loading_type.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/themes/theme.dart';
import 'package:vee/core/utils/site_domain_resolver.dart';
import 'package:vee/core/utils/upstream_fetch.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/features/app/models/tab_icon_data.dart';
import 'package:vee/features/app/providers/app_state_provider.dart';
import 'package:vee/features/app/providers/nav_index_provider.dart';
import 'package:vee/features/app/screens/setup_gate_page.dart';
import 'package:vee/features/app/screens/widgets/animated_indexed_stack.dart';
import 'package:vee/features/app/screens/widgets/bottom_nav_bar.dart';
import 'package:vee/features/home/providers/home_drawer_provider.dart';
import 'package:vee/features/home/screens/home_page.dart';
import 'package:vee/features/search/screens/search_page.dart';
import 'package:vee/features/user/providers/cloud_sync_provider.dart';
import 'package:vee/features/user/providers/resource_line_tick.dart';
import 'package:vee/features/user/providers/user_settings_provider.dart';
import 'package:vee/features/user/screens/user_page.dart';
import 'package:vee/shared/providers/wallpaper_provider.dart';
import 'package:vee/shared/ui/app_wallpaper.dart';
import 'package:vee/shared/ui/v_toast.dart';
import 'package:vee/shared/widgets/shape_loading.dart';

class AppPage extends ConsumerStatefulWidget {
  const AppPage({super.key});

  @override
  ConsumerState<AppPage> createState() => _AppPageState();
}

class _AppPageState extends ConsumerState<AppPage> {
  @override
  void initState() {
    super.initState();
    UpstreamFetch.proxyFallbackTick.addListener(_onProxyFallback);
    SiteDomainResolver.lookupTick.addListener(_onPortalLookup);
  }

  @override
  void dispose() {
    UpstreamFetch.proxyFallbackTick.removeListener(_onProxyFallback);
    SiteDomainResolver.lookupTick.removeListener(_onPortalLookup);
    super.dispose();
  }

  void _onPortalLookup() {
    if (!mounted) return;
    unawaited(
      VToast.show(
        context,
        message: SiteDomainResolver.lookupNotice,
        duration: const Duration(seconds: 4),
        icon: Icons.sync_rounded,
      ),
    );
  }

  void _onProxyFallback() {
    if (!mounted) return;
    unawaited(
      VToast.show(
        context,
        message: UpstreamFetch.lastProxyNotice,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild when the selected line changes (add / switch / delete).
    ref.watch(resourceLineTickProvider);
    ref.watch(userSettingsProvider);
    // 门禁阶段也预热，避免首次添加线路时 saveNewSiteList 撞上未就绪状态。
    final appStateAsync = ref.watch(appStateProvider);

    final scheme = Theme.of(context).colorScheme;
    final overlay = VeeTheme.overlayStyle(Theme.of(context).brightness);

    if (!Vee.hasSelectedLine) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlay,
        child: const SetupGatePage(),
      );
    }
    ref.listen(cloudSyncProvider, (_, _) {});

    ref.listen(appStateProvider, (previous, next) {
      final msg = next.value?.snackBarMessage;
      final prevMsg = previous?.value?.snackBarMessage;

      if (msg != null && msg != prevMsg && msg.isNotEmpty) {
        unawaited(
          VToast.show(
            context,
            message: msg,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    });

    final tabIconsList = TabIconData.tabIconsList;
    final currentIndex = ref.watch(navIndexProvider);
    final drawerOpen = ref.watch(homeDrawerOpenProvider);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final wallpaperUrl = ref.watch(effectiveWallpaperUrlProvider);
    final wallpaperOn = wallpaperUrl.isNotEmpty;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Scaffold(
        // 悬浮底栏不随键盘上移；搜索页输入框在顶部，无需整体 resize
        resizeToAvoidBottomInset: false,
        backgroundColor: wallpaperOn ? Colors.transparent : scheme.surface,
        extendBody: true,
        body: Stack(
          children: [
            // 壳层先铺一层，避免子页透明顶栏在切 tab / 返回时透出系统黑底
            if (wallpaperOn)
              Positioned.fill(
                child: AppWallpaper(imageUrl: wallpaperUrl),
              ),
            Positioned.fill(
              child: appStateAsync.when(
                error: (error, stack) =>
                    _errorView(context, ref, error.toString()),
                loading: () => const ShapeLoading(
                  size: LoadingSize.medium,
                  type: LoadingType.square,
                  text: '配置加载中...',
                ),
                data: (appState) => AnimatedIndexedStack(
                  index: currentIndex,
                  children: const <Widget>[
                    SearchPage(),
                    HomePage(),
                    UserPage(),
                  ],
                ),
              ),
            ),
            Positioned(
              left: AppTokens.bottomNavContentGap,
              right: AppTokens.bottomNavContentGap,
              bottom: bottomInset + AppTokens.bottomNavBarBottomGap,
              child: IgnorePointer(
                ignoring: drawerOpen,
                child: AnimatedOpacity(
                  opacity: drawerOpen ? 0 : 1,
                  duration: AppTokens.durationNormal,
                  child: BottomNavBar(
                    currentIndex: currentIndex,
                    tabIconsList: tabIconsList,
                    changeIndex: (index) => ref
                        .read(navIndexProvider.notifier)
                        .changeNavIndex(index),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 错误视图
  Widget _errorView(BuildContext context, WidgetRef ref, String error) {
    final theme = Theme.of(context);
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
              '配置暂时打不开',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (error.trim().isNotEmpty) ...[
              const SizedBox(height: AppTokens.spaceSm),
              Text(
                error.trim(),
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
              onPressed: () => ref.invalidate(appStateProvider),
              child: const Text('重试'),
            ),
          ],
        ),
      ),
    );
  }
}
