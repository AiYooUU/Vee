import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/features/app/providers/app_state_provider.dart';
import 'package:vee/features/tv/push/tv_push_hub.dart';
import 'package:vee/features/tv/push/tv_push_server.dart';
import 'package:vee/features/tv/screens/tv_home_page.dart';
import 'package:vee/features/tv/screens/tv_library_page.dart';
import 'package:vee/features/tv/screens/tv_line_gate_page.dart';
import 'package:vee/features/tv/screens/tv_push_page.dart';
import 'package:vee/features/tv/screens/tv_search_page.dart';
import 'package:vee/features/tv/screens/tv_settings_page.dart';
import 'package:vee/features/tv/tv_routes.dart';
import 'package:vee/features/tv/tv_tokens.dart';
import 'package:vee/features/tv/widgets/tv_dialog.dart';
import 'package:vee/features/tv/widgets/tv_focus.dart';
import 'package:vee/features/tv/widgets/tv_glass.dart';
import 'package:vee/features/user/providers/resource_line_tick.dart';
import 'package:vee/features/user/providers/user_settings_provider.dart';
import 'package:vee/shared/ui/v_toast.dart';
import 'package:vee/shared/widgets/notice_alert.dart';
import 'package:vee/shared/widgets/update.dart';

enum _Tab {
  home('首页', Icons.home_rounded),
  search('搜索', Icons.search_rounded),
  history('历史', Icons.history_rounded),
  favorites('收藏', Icons.star_rounded),
  push('推送', Icons.cast_rounded),
  settings('设置', Icons.settings_rounded);

  const _Tab(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// CatTV 壳：全屏内容上浮一条毛玻璃胶囊导航。
/// 页面放在 IndexedStack 里切换不重建；看不见的页面不参与焦点、不跑动画。
class TvShell extends ConsumerStatefulWidget {
  const TvShell({super.key});

  @override
  ConsumerState<TvShell> createState() => _TvShellState();
}

class _TvShellState extends ConsumerState<TvShell> {
  static const _exitWindow = Duration(seconds: 2);

  _Tab _tab = _Tab.home;
  final _visited = <_Tab>{_Tab.home};
  // parentScope：顶栏到底部内容可以按方向键穿出，不再把焦点锁死在导航里。
  final _navScope = FocusScopeNode(
    debugLabel: 'tvNav',
    directionalTraversalEdgeBehavior: TraversalEdgeBehavior.parentScope,
  );
  final _siteNode = FocusNode(debugLabel: 'nav-site');
  final _tabNodes = {
    for (final tab in _Tab.values)
      tab: FocusNode(debugLabel: 'tab-${tab.name}'),
  };
  final _searchRequest = ValueNotifier<TvSearchRequest?>(null);
  final _searchBack = TvBackHandler();
  StreamSubscription<TvPushEvent>? _pushSub;
  DateTime? _lastBack;
  bool _startupDone = false;

  @override
  void initState() {
    super.initState();
    final hub = ref.read(tvPushHubProvider);
    _pushSub = hub.events.listen(_handlePush);
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureFocus());
  }

  @override
  void dispose() {
    _pushSub?.cancel();
    _navScope.dispose();
    _siteNode.dispose();
    for (final node in _tabNodes.values) {
      node.dispose();
    }
    _searchRequest.dispose();
    super.dispose();
  }

  bool get _focusOnNav {
    final primary = FocusManager.instance.primaryFocus;
    if (primary == null) return false;
    return _navScope.hasFocus ||
        _siteNode.hasFocus ||
        _tabNodes.values.any((node) => node.hasFocus);
  }

  /// 还没有任何可聚焦控件时，才落到当前 tab，避免抢首页海报的 autofocus。
  void _ensureFocus() {
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      final primary = FocusManager.instance.primaryFocus;
      if (primary != null && primary is! FocusScopeNode) return;
      if (primary is FocusScopeNode && primary.focusedChild != null) return;
      _tabNodes[_tab]?.requestFocus();
    });
  }

  void _select(_Tab tab) {
    if (_tab == tab) return;
    setState(() {
      _tab = tab;
      _visited.add(tab);
    });
  }

  void _openSearch(String query) {
    _select(_Tab.search);
    _searchRequest.value = TvSearchRequest(query);
  }

  Future<void> _runStartup() async {
    if (_startupDone) return;
    _startupDone = true;
    unawaited(_autoUpdateSites());
    final notice = await Vee.checkNotice();
    if (mounted &&
        notice.shouldNotice &&
        notice.noticeContent.trim().isNotEmpty &&
        !Vee.isNoticeDismissed(notice)) {
      final confirmed = await NoticeAlert.show(context, notice);
      if (confirmed == true) await Vee.dismissNotice(notice);
    }
    if (!mounted) return;
    final update = await Vee.checkAppVersion();
    if (update == null || !mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => Update(
        version: update.latestVersion,
        changelog: update.releaseNotes,
        downloadUrl: update.downloadUrl,
      ),
    );
  }

  Future<void> _autoUpdateSites() async {
    try {
      final updated = await ref
          .read(appStateProvider.notifier)
          .maybeAutoUpdateSites();
      if (updated && mounted) {
        unawaited(VToast.show(context, message: '线路已自动更新'));
      }
    } catch (_) {}
  }

  void _handlePush(TvPushEvent event) {
    if (!mounted || !Vee.hasSelectedLine) return;
    switch (event.kind) {
      case TvPushKind.search:
        unawaited(popToTvShell(context).then((_) => _openSearch(event.text)));
      case TvPushKind.line:
        Navigator.of(context).push(
          tvRoute(
            TvLineGatePage(initialName: event.name, initialUrl: event.text),
          ),
        );
      case TvPushKind.play:
        unawaited(openTvPushedPlay(context, event));
    }
  }

  Future<void> _pickSite() async {
    final sites = ref.read(appStateProvider).value?.siteList ?? const <Site>[];
    if (sites.isEmpty) return;
    final current = sites.where((site) => site.isHomeSite).firstOrNull;
    final picked = await showTvChoice<String>(
      context: context,
      title: '首页站源',
      current: current?.key,
      options: [
        for (final site in sites)
          TvChoice(value: site.key, label: site.displayName),
      ],
    );
    if (picked == null || picked == current?.key) return;
    final site = sites.firstWhere((item) => item.key == picked);
    ref.read(appStateProvider.notifier).changeHomeSite(site);
    _select(_Tab.home);
  }

  void _onBack() {
    if (_tab == _Tab.search && _searchBack.handle()) return;
    if (_tab != _Tab.home) {
      _select(_Tab.home);
      _tabNodes[_Tab.home]?.requestFocus();
      return;
    }
    if (!_focusOnNav) {
      _tabNodes[_Tab.home]?.requestFocus();
      return;
    }
    final now = DateTime.now();
    final last = _lastBack;
    if (last != null && now.difference(last) < _exitWindow) {
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    unawaited(VToast.show(context, message: '再按一次返回键退出'));
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(resourceLineTickProvider);
    // 门禁阶段也挂住，避免确认写线路时 userSettings 被 autoDispose。
    ref.watch(userSettingsProvider);
    final appState = ref.watch(appStateProvider);
    final needsLine = !Vee.hasSelectedLine || ref.watch(tvGateHoldProvider);
    if (needsLine) {
      return const Scaffold(
        backgroundColor: TvTokens.background,
        body: TvLineGatePage(exitOnCancel: true),
      );
    }
    if (!_startupDone) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_runStartup());
      });
    }
    final homeSite = appState.value?.siteList
        .where((site) => site.isHomeSite)
        .firstOrNull;
    final navTop = context.tvs(TvTokens.navHeight);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        backgroundColor: TvTokens.background,
        body: Stack(
          children: [
            Positioned.fill(
              child: IndexedStack(
                index: _tab.index,
                sizing: StackFit.expand,
                children: [
                  for (final tab in _Tab.values)
                    _TabSlot(
                      active: tab == _tab,
                      // 首页背景铺到顶栏下面，其它页从顶栏下方开始
                      top: tab == _Tab.home ? 0 : navTop,
                      child: _visited.contains(tab)
                          ? _page(tab)
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
            Positioned(
              top: context.tvs(14),
              left: context.tvs(28),
              right: context.tvs(28),
              child: FocusScope(
                node: _navScope,
                child: _GlassNav(
                  tab: _tab,
                  nodes: _tabNodes,
                  siteNode: _siteNode,
                  siteName: homeSite?.displayName,
                  onSelected: _select,
                  onPickSite: _pickSite,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _page(_Tab tab) => switch (tab) {
    _Tab.home => TvHomePage(onOpenSearch: _openSearch),
    _Tab.search => TvSearchPage(request: _searchRequest, back: _searchBack),
    _Tab.history => const TvLibraryPage(favorites: false),
    _Tab.favorites => const TvLibraryPage(favorites: true),
    _Tab.push => TvPushPage(onReplay: _handlePush),
    _Tab.settings => const TvSettingsPage(),
  };
}

class _TabSlot extends StatelessWidget {
  const _TabSlot({
    required this.active,
    required this.top,
    required this.child,
  });

  final bool active;
  final double top;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ExcludeFocus(
      excluding: !active,
      child: TickerMode(
        enabled: active,
        child: Padding(
          padding: EdgeInsets.only(top: top),
          child: child,
        ),
      ),
    );
  }
}

class _GlassNav extends StatelessWidget {
  const _GlassNav({
    required this.tab,
    required this.nodes,
    required this.siteNode,
    required this.siteName,
    required this.onSelected,
    required this.onPickSite,
  });

  final _Tab tab;
  final Map<_Tab, FocusNode> nodes;
  final FocusNode siteNode;
  final String? siteName;
  final ValueChanged<_Tab> onSelected;
  final VoidCallback onPickSite;

  @override
  Widget build(BuildContext context) {
    final pillRadius = BorderRadius.circular(context.tvs(TvTokens.radiusChip));
    return Row(
      children: [
        // 原 Vee logo 位：站源 / 线路切换
        TvGlass(
          borderRadius: pillRadius,
          padding: EdgeInsets.all(context.tvs(4)),
          child: _NavButton(
            focusNode: siteNode,
            onPressed: onPickSite,
            selected: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: context.tvs(180)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      siteName ?? '站源',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: TvTokens.textPrimary,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: TvTokens.textSecondary,
                    size: context.tvs(18),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Spacer(),
        TvGlass(
          borderRadius: pillRadius,
          padding: EdgeInsets.all(context.tvs(4)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final item in _Tab.values)
                _NavButton(
                  focusNode: nodes[item]!,
                  selected: item == tab,
                  onPressed: () => onSelected(item),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.icon,
                        size: context.tvs(16),
                        color: item == tab
                            ? TvTokens.textPrimary
                            : TvTokens.textSecondary,
                      ),
                      SizedBox(width: context.tvs(5)),
                      Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: item == tab
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: item == tab
                              ? TvTokens.textPrimary
                              : TvTokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.child,
    required this.onPressed,
    required this.selected,
    this.focusNode,
  });

  final Widget child;
  final VoidCallback onPressed;
  final bool selected;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(context.tvs(TvTokens.radiusChip - 4));
    return TvFocusable(
      focusNode: focusNode,
      onPressed: onPressed,
      borderRadius: radius,
      glow: false,
      scrollAlignment: null,
      child: AnimatedContainer(
        duration: TvTokens.focusDuration,
        color: selected
            ? Colors.white.withValues(alpha: 0.16)
            : Colors.transparent,
        padding: EdgeInsets.symmetric(
          horizontal: context.tvs(14),
          vertical: context.tvs(7),
        ),
        child: child,
      ),
    );
  }
}
