import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/enums/video_decode_mode.dart';
import 'package:vee/core/utils/device_auth.dart';
import 'package:vee/core/utils/resource_lines.dart';
import 'package:vee/core/utils/tv_form.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/features/app/providers/app_state_provider.dart';
import 'package:vee/features/tv/screens/tv_library_page.dart';
import 'package:vee/features/tv/screens/tv_lines_page.dart';
import 'package:vee/features/tv/screens/tv_sites_page.dart';
import 'package:vee/features/tv/tv_routes.dart';
import 'package:vee/features/tv/tv_tokens.dart';
import 'package:vee/features/tv/widgets/tv_dialog.dart';
import 'package:vee/features/tv/widgets/tv_focus.dart';
import 'package:vee/features/user/providers/resource_line_tick.dart';
import 'package:vee/features/user/providers/user_provider.dart';
import 'package:vee/features/user/providers/user_settings_provider.dart';
import 'package:vee/shared/ui/v_toast.dart';
import 'package:vee/shared/widgets/update.dart';
import 'package:vee_core/vee_core.dart';

/// 电视设置：线路与站源、隐私记录、播放、界面、缓存与版本。
class TvSettingsPage extends ConsumerWidget {
  const TvSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(userSettingsProvider);
    final version = ref.watch(appVersionProvider);
    final cache = ref.watch(cacheSizeProvider);
    final glass = ref.watch(tvGlassEnabledProvider);
    ref.watch(resourceLineTickProvider);

    return settings.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: TvTokens.accent),
      ),
      error: (error, _) => Center(child: Text('$error')),
      data: (s) {
        final notifier = ref.read(userSettingsProvider.notifier);
        Widget onOff(bool value) => Text(value ? '开启' : '关闭');
        return ListView(
          clipBehavior: Clip.none,
          padding: EdgeInsets.fromLTRB(
            context.tvs(120),
            context.tvs(8),
            context.tvs(120),
            context.tvs(28),
          ),
          children: [
            _Group('线路与站源', [
              TvListTile(
                autofocus: true,
                leading: const Icon(Icons.alt_route_rounded),
                title: '资源线路',
                subtitle: '添加、编辑或切换线路',
                trailing: Text(ResourceLines.label(s.resourceLine)),
                onPressed: () => Navigator.of(
                  context,
                ).push(tvRoute<void>(const TvLinesPage())),
              ),
              TvListTile(
                leading: const Icon(Icons.dns_rounded),
                title: '站源管理',
                subtitle: '启用或停用站源、设为首页',
                trailing: const Icon(Icons.chevron_right_rounded),
                onPressed: () => Navigator.of(
                  context,
                ).push(tvRoute<void>(const TvSitesPage())),
              ),
              TvListTile(
                leading: const Icon(Icons.cloud_sync_rounded),
                title: '更新线路',
                subtitle: '每天首次打开会自动更新',
                trailing: const Icon(Icons.refresh_rounded),
                onPressed: () => _refreshLine(context, ref),
              ),
            ]),
            _Group('记录', [
              TvListTile(
                leading: const Icon(Icons.history_rounded),
                title: '观看记录',
                trailing: onOff(s.useHistory),
                onPressed: notifier.toggleHistory,
              ),
              TvListTile(
                leading: const Icon(Icons.lock_outline_rounded),
                title: '私密历史',
                subtitle: '线路标记为私密的站源单独存放',
                trailing: const Icon(Icons.chevron_right_rounded),
                onPressed: () => _openPrivate(context, ref, favorites: false),
              ),
              TvListTile(
                leading: const Icon(Icons.star_outline_rounded),
                title: '私密收藏',
                trailing: const Icon(Icons.chevron_right_rounded),
                onPressed: () => _openPrivate(context, ref, favorites: true),
              ),
            ]),
            _Group('播放', [
              TvListTile(
                leading: const Icon(Icons.block_rounded),
                title: '去除广告',
                subtitle: '去广告时播放异常请关闭',
                trailing: onOff(s.skipAd),
                onPressed: () => notifier.setSkipAd(!s.skipAd),
              ),
              TvListTile(
                leading: const Icon(Icons.play_circle_outline_rounded),
                title: '自动播放',
                trailing: onOff(s.autoPlay),
                onPressed: notifier.toggleAutoPlay,
              ),
              TvListTile(
                leading: const Icon(Icons.subtitles_outlined),
                title: '弹幕',
                trailing: onOff(s.danmakuEnabled),
                onPressed: () => notifier.setDanmakuEnabled(!s.danmakuEnabled),
              ),
              TvListTile(
                leading: const Icon(Icons.memory_rounded),
                title: '解码方式',
                trailing: Text(s.decodeMode.label),
                onPressed: () async {
                  final selected = await showTvChoice<VideoDecodeMode>(
                    context: context,
                    title: '解码方式',
                    current: s.decodeMode,
                    options: [
                      for (final mode in VideoDecodeMode.values)
                        TvChoice(
                          value: mode,
                          label: mode.label,
                          subtitle: switch (mode) {
                            VideoDecodeMode.auto => '优先硬解，失败后自动软解',
                            VideoDecodeMode.hardware => '仅硬解，兼容一般但省电',
                            VideoDecodeMode.software => '强制软解，兼容更好更耗电',
                          },
                        ),
                    ],
                  );
                  if (selected != null) notifier.setDecodeMode(selected);
                },
              ),
            ]),
            _Group('界面', [
              TvListTile(
                leading: const Icon(Icons.tv_rounded),
                title: '界面模式',
                subtitle: '切到手机界面后可在「设置」里切回',
                trailing: Text(TvForm.mode.label),
                onPressed: () => _pickUiMode(context),
              ),
              TvListTile(
                leading: const Icon(Icons.blur_on_rounded),
                title: '毛玻璃效果',
                subtitle: '低配盒子卡顿时可以关闭',
                trailing: onOff(glass),
                onPressed: () =>
                    ref.read(tvGlassEnabledProvider.notifier).set(!glass),
              ),
              TvListTile(
                leading: const Icon(Icons.grid_view_rounded),
                title: '搜索结果',
                trailing: Text(s.useImageResult ? '海报' : '列表'),
                onPressed: () =>
                    notifier.setSearchResultMode(!s.useImageResult),
              ),
            ]),
            _Group('其它', [
              TvListTile(
                leading: const Icon(Icons.cleaning_services_outlined),
                title: '清除缓存',
                subtitle: '封面、去广告播放列表、TMDB 剧照',
                trailing: Text(
                  cache.when(
                    data: _formatCache,
                    loading: () => '…',
                    error: (_, _) => '—',
                  ),
                ),
                onPressed: () => _clearCache(context, ref),
              ),
              TvListTile(
                leading: const Icon(Icons.system_update_rounded),
                title: '检查更新',
                trailing: Text(
                  version.when(
                    data: (value) => 'v$value',
                    loading: () => '…',
                    error: (_, _) => '—',
                  ),
                ),
                onPressed: () => _checkVersion(context),
              ),
            ]),
          ],
        );
      },
    );
  }

  static String _formatCache(double gigabytes) {
    if (gigabytes < 0.1) {
      final mb = gigabytes * 1024;
      if (mb < 0.1) return '0 MB';
      return '${mb.toStringAsFixed(mb < 10 ? 1 : 0)} MB';
    }
    return '${gigabytes.toStringAsFixed(2)} GB';
  }

  Future<void> _openPrivate(
    BuildContext context,
    WidgetRef ref, {
    required bool favorites,
  }) async {
    final protect =
        ref.read(userSettingsProvider).value?.protectPrivateLists ?? false;
    if (protect) {
      final ok = await DeviceAuth.authenticate(reason: '请验证后查看私密记录');
      if (!context.mounted) return;
      if (!ok) {
        await VToast.show(context, message: '验证未通过', ok: false);
        return;
      }
    }
    await Navigator.of(context).push(
      tvRoute<void>(
        Scaffold(
          backgroundColor: TvTokens.background,
          body: Padding(
            padding: EdgeInsets.only(top: context.tvs(24)),
            child: TvLibraryPage(favorites: favorites, isPrivate: true),
          ),
        ),
      ),
    );
  }

  Future<void> _pickUiMode(BuildContext context) async {
    final selected = await showTvChoice<UiMode>(
      context: context,
      title: '界面模式',
      current: TvForm.mode,
      options: const [
        TvChoice(
          value: UiMode.auto,
          label: '自动',
          subtitle: 'Android TV 用电视界面，其它设备用手机界面',
        ),
        TvChoice(value: UiMode.tv, label: '电视', subtitle: '遥控器操作'),
        TvChoice(value: UiMode.phone, label: '手机', subtitle: '触屏操作'),
      ],
    );
    if (selected == null || selected == TvForm.mode) return;
    await applyUiMode(selected);
  }

  Future<void> _clearCache(BuildContext context, WidgetRef ref) async {
    final ok = await showTvConfirm(
      context: context,
      title: '清除缓存',
      message: '会删除已缓存的封面和播放列表，观看记录和收藏不受影响。',
      confirmLabel: '清除',
    );
    if (!ok) return;
    await ref.read(clearAllCacheProvider.future);
    TmdbArtwork.clearCache();
    ref.invalidate(cacheSizeProvider);
    if (context.mounted) {
      await VToast.show(context, message: '缓存已清除', ok: true);
    }
  }

  Future<void> _refreshLine(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(appStateProvider.notifier).saveNewSiteList();
      if (!context.mounted) return;
      await VToast.show(context, message: '线路已更新', ok: true);
    } catch (_) {
      if (!context.mounted) return;
      await VToast.show(context, message: '更新失败', ok: false);
    }
  }

  Future<void> _checkVersion(BuildContext context) async {
    final version = await Vee.checkAppVersion();
    if (!context.mounted) return;
    if (version == null) {
      await VToast.show(context, message: '已经是最新版了');
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => Update(
        version: version.latestVersion,
        changelog: version.releaseNotes,
        downloadUrl: version.downloadUrl,
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.children);

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.tvs(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TvSectionTitle(title),
          SizedBox(height: context.tvs(10)),
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: context.tvs(6)),
            children[i],
          ],
        ],
      ),
    );
  }
}
