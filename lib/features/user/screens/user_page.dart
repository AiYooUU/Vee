import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/themes/theme.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/features/user/providers/user_provider.dart';
import 'package:vee/features/user/screens/widgets/account_sync_card.dart';
import 'package:vee/route.dart';
import 'package:vee/shared/ui/v_dialog.dart';
import 'package:vee/shared/ui/v_section.dart';
import 'package:vee/shared/ui/v_toast.dart';
import 'package:vee/shared/widgets/app_scaffold.dart';
import 'package:vee/shared/widgets/app_section_card.dart';
import 'package:vee/shared/widgets/icon_badge.dart';
import 'package:vee/shared/widgets/update.dart';

class UserPage extends ConsumerWidget {
  const UserPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final versionAsync = ref.watch(appVersionProvider);
    final cacheAsync = ref.watch(cacheSizeProvider);
    final scheme = Theme.of(context).colorScheme;
    final bottomPad = AppTokens.bottomNavClearance(context);

    return OrientationBuilder(
      builder: (context, orientation) {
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
          backgroundColor: scheme.surface,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            title: Text(
              '我的',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            centerTitle: false,
          ),
          body: ListView(
            padding: EdgeInsets.fromLTRB(
              AppTokens.spaceMd,
              AppTokens.spaceSm,
              AppTokens.spaceMd,
              bottomPad,
            ),
            children: [
              const AccountSyncCard(),
              const SizedBox(height: AppTokens.spaceLg),
              VSection(
                title: '内容',
                padding: EdgeInsets.zero,
                child: AppSectionCard(
                  child: Column(
                    children: [
                      _navTile(
                        context,
                        icon: Icons.history_rounded,
                        iconColor: const Color(0xFF8B5CF6),
                        title: '观看记录',
                        onTap: () =>
                            Navigator.pushNamed(context, AppRoute.history),
                      ),
                      _navTile(
                        context,
                        icon: Icons.save_alt_rounded,
                        iconColor: const Color(0xFF3B82F6),
                        title: '我的下载',
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoute.downloadManager,
                        ),
                      ),
                      _navTile(
                        context,
                        icon: Icons.favorite_rounded,
                        iconColor: const Color(0xFFEF4444),
                        title: '我的收藏',
                        onTap: () =>
                            Navigator.pushNamed(context, AppRoute.favorite),
                      ),
                      _navTile(
                        context,
                        icon: Icons.settings_rounded,
                        iconColor: const Color(0xFF64748B),
                        title: '设置',
                        onTap: () =>
                            Navigator.pushNamed(context, AppRoute.setting),
                        showDivider: false,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              VSection(
                title: '其他',
                padding: EdgeInsets.zero,
                child: AppSectionCard(
                  child: Column(
                    children: [
                      _navTile(
                        context,
                        icon: Icons.share_outlined,
                        iconColor: const Color(0xFF0EA5E9),
                        title: '分享',
                        trailing: _contactThumb('assets/images/shared.png'),
                        onTap: () => _showContactImage(
                          context,
                          title: '分享',
                          content: '扫一扫，打开App下载页',
                          assetPath: 'assets/images/shared.png',
                        ),
                      ),
                      _navTile(
                        context,
                        icon: Icons.wechat,
                        iconColor: const Color(0xFF07C160),
                        title: '关注',
                        trailing: _contactThumb('assets/images/naimo.jpg'),
                        onTap: () => _showContactImage(
                          context,
                          title: '关注',
                          content: '扫一扫，关注奈默',
                          assetPath: 'assets/images/naimo.jpg',
                        ),
                      ),
                      _navTile(
                        context,
                        icon: Icons.cleaning_services_outlined,
                        iconColor: const Color(0xFFFF8A3D),
                        title: '缓存',
                        trailing: cacheAsync.when(
                          data: (size) => Text(
                            _formatCache(size),
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                          error: (error, _) => const Text('计算失败'),
                          loading: () => Text(
                            '计算中…',
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ),
                        onTap: () => _clearCache(context, ref),
                      ),
                      _navTile(
                        context,
                        icon: Icons.file_upload_outlined,
                        iconColor: const Color(0xFF14B8A6),
                        title: '版本',
                        trailing: versionAsync.when(
                          data: (version) => Text(
                            version,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                          error: (err, _) => const Text('获取失败'),
                          loading: () => Text(
                            '…',
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ),
                        onTap: () => _checkVersion(context),
                        showDivider: false,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _navTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? iconColor,
    Widget? trailing,
    bool showDivider = true,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        ListTile(
          dense: true,
          leading: IconBadge(
            icon: icon,
            color: iconColor ?? scheme.primary,
          ),
          title: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w500),
          ),
          trailing:
              trailing ??
              Icon(Icons.chevron_right_rounded, color: scheme.outline),
          onTap: onTap,
        ),
        if (showDivider)
          Divider(
            height: 0.6,
            thickness: 0.6,
            indent: 72,
            endIndent: AppTokens.spaceLg,
            color: scheme.outlineVariant.withValues(alpha: 0.3),
          ),
      ],
    );
  }

  Future<void> _clearCache(BuildContext context, WidgetRef ref) async {
    final confirm = await VDialog.confirm(
      title: '缓存清除',
      context: context,
      message: '确定清理图片与切片缓存吗？\n（下载视频请到下载管理删除）',
      confirmLabel: '清理',
    );

    if (confirm == true) {
      await ref.read(clearAllCacheProvider.future);
      ref.invalidate(cacheSizeProvider);
      if (context.mounted) {
        await VToast.show(context, message: '缓存清理成功');
      }
    }
  }

  Future<void> _checkVersion(BuildContext context) async {
    final version = await Vee.checkAppVersion();

    if (version == null) {
      if (!context.mounted) return;
      await VToast.show(context, message: '已经是最新版了');
    } else {
      if (!context.mounted) return;
      await showDialog(
        context: context,
        builder: (context) => Update(
          version: version.latestVersion,
          changelog: version.releaseNotes,
          downloadUrl: version.downloadUrl,
        ),
      );
    }
  }

  String _formatCache(double gigabytes) {
    if (gigabytes < 0.1) {
      final mb = gigabytes * 1024;
      if (mb < 0.1) return '0 MB';
      final digits = mb < 10 ? 1 : 0;
      return '${mb.toStringAsFixed(digits)} MB';
    }
    return '${gigabytes.toStringAsFixed(2)} GB';
  }

  Widget _contactThumb(String assetPath) {
    return Image.asset(assetPath, width: 28, height: 28, fit: BoxFit.cover);
  }

  void _showContactImage(
    BuildContext context, {
    required String title,
    required String assetPath,
    required String content,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final maxW = MediaQuery.sizeOf(ctx).width * 0.78;
        return AlertDialog(
          title: title.isEmpty
              ? null
              : Text(
                  title,
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
          content: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxW),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: AppTokens.borderCard,
                  child: Image.asset(assetPath, fit: BoxFit.contain),
                ),
                const SizedBox(height: 5),
                Text(
                  content,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('关闭'),
            ),
          ],
        );
      },
    );
  }
}
