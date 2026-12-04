import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/themes/theme.dart';
import 'package:vee/shared/providers/wallpaper_provider.dart';
import 'package:vee/shared/ui/app_wallpaper.dart';

/// Unified page shell: immersive system bars + optional floating-nav clearance.
///
/// 移动端设置了背景图时统一：
/// - 壁纸铺在整个 Scaffold 后（含状态栏 / AppBar）
/// - 强制 AppBar 透明，避免搜索/设置等页顶栏挡住沉浸背景
class AppScaffold extends ConsumerWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.drawer,
    this.endDrawer,
    this.onDrawerChanged,
    this.backgroundColor,
    this.extendBody = false,
    this.extendBodyBehindAppBar = false,
    this.resizeToAvoidBottomInset = true,
    this.padForBottomNav = false,
    this.bottomNavigationBar,
  });

  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final Widget? drawer;
  final Widget? endDrawer;
  final DrawerCallback? onDrawerChanged;
  final Color? backgroundColor;
  final bool extendBody;
  final bool extendBodyBehindAppBar;
  final bool resizeToAvoidBottomInset;
  final bool padForBottomNav;
  final Widget? bottomNavigationBar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final overlay = VeeTheme.overlayStyle(theme.brightness);
    final wallpaperUrl = ref.watch(effectiveWallpaperUrlProvider);
    final useWallpaper = wallpaperUrl.isNotEmpty;

    Widget content = body;
    if (padForBottomNav) {
      content = Padding(
        padding: EdgeInsets.only(bottom: AppTokens.bottomNavClearance(context)),
        child: body,
      );
    }

    final scaffold = Scaffold(
      backgroundColor: useWallpaper
          ? Colors.transparent
          : (backgroundColor ?? scheme.surface),
      appBar: useWallpaper ? _immersiveAppBar(appBar, overlay) : appBar,
      body: content,
      drawer: drawer,
      endDrawer: endDrawer,
      onDrawerChanged: onDrawerChanged,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
      bottomNavigationBar: bottomNavigationBar,
      extendBody: extendBody,
      extendBodyBehindAppBar: extendBodyBehindAppBar,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
    );

    final child = useWallpaper
        ? Stack(
            fit: StackFit.expand,
            children: [
              AppWallpaper(imageUrl: wallpaperUrl),
              scaffold,
            ],
          )
        : scaffold;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: useWallpaper
          ? Theme(
              data: theme.copyWith(
                appBarTheme: theme.appBarTheme.copyWith(
                  backgroundColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  shadowColor: Colors.transparent,
                  systemOverlayStyle: overlay,
                ),
              ),
              child: child,
            )
          : child,
    );
  }

  /// 有壁纸时包一层，强制透明并关掉 Material 遮罩（含页面显式写了底色的 AppBar）。
  PreferredSizeWidget? _immersiveAppBar(
    PreferredSizeWidget? appBar,
    SystemUiOverlayStyle overlay,
  ) {
    if (appBar == null) return null;
    return _ImmersiveAppBar(appBar: appBar, overlay: overlay);
  }
}

class _ImmersiveAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ImmersiveAppBar({required this.appBar, required this.overlay});

  final PreferredSizeWidget appBar;
  final SystemUiOverlayStyle overlay;

  @override
  Size get preferredSize => appBar.preferredSize;

  @override
  Widget build(BuildContext context) {
    final bar = appBar;
    if (bar is AppBar) {
      return AppBar(
        key: bar.key,
        leading: bar.leading,
        automaticallyImplyLeading: bar.automaticallyImplyLeading,
        title: bar.title,
        actions: bar.actions,
        flexibleSpace: bar.flexibleSpace,
        bottom: bar.bottom,
        elevation: 0,
        scrolledUnderElevation: 0,
        notificationPredicate: bar.notificationPredicate,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        backgroundColor: Colors.transparent,
        foregroundColor: bar.foregroundColor,
        iconTheme: bar.iconTheme,
        actionsIconTheme: bar.actionsIconTheme,
        primary: bar.primary,
        centerTitle: bar.centerTitle,
        excludeHeaderSemantics: bar.excludeHeaderSemantics,
        titleSpacing: bar.titleSpacing,
        toolbarOpacity: bar.toolbarOpacity,
        bottomOpacity: bar.bottomOpacity,
        toolbarHeight: bar.toolbarHeight,
        leadingWidth: bar.leadingWidth,
        toolbarTextStyle: bar.toolbarTextStyle,
        titleTextStyle: bar.titleTextStyle,
        systemOverlayStyle: overlay,
        forceMaterialTransparency: true,
        clipBehavior: bar.clipBehavior,
        actionsPadding: bar.actionsPadding,
      );
    }
    return Material(
      type: MaterialType.transparency,
      child: bar,
    );
  }
}
