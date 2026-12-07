import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/utils/cloud_sync.dart';
import 'package:vee/features/user/providers/cloud_sync_provider.dart';
import 'package:vee/features/user/providers/profile_avatar_provider.dart';
import 'package:vee/shared/ui/v_toast.dart';

/// 我的页顶部账号卡：头像与云同步（配置了后端时）。
class AccountSyncCard extends ConsumerWidget {
  const AccountSyncCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(cloudSyncProvider);
    final avatar = profileAvatarById(ref.watch(profileAvatarProvider));
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = _CardPalette.forAvatar(avatar.accent, scheme, isDark);

    return Container(
      decoration: BoxDecoration(
        borderRadius: AppTokens.borderPanel,
        boxShadow: AppTokens.softShadowSm(scheme),
      ),
      child: ClipRRect(
        borderRadius: AppTokens.borderPanel,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: palette.background,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 48,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: palette.gloss),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 16,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withValues(alpha: isDark ? 0.16 : 0.04),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: CloudSyncService.isAvailable ? 156 : 108,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: _Avatar(
                          asset: avatar.asset,
                          onTap: () => _pickAvatar(context, ref),
                        ),
                      ),
                      const SizedBox(width: AppTokens.spaceMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (CloudSyncService.isAvailable) ...[
                              _SyncButton(
                                syncing: sync.syncing,
                                background: palette.button,
                                foreground: palette.onButton,
                                onPressed: () => _sync(context, ref),
                              ),
                              const Spacer(),
                              Text(
                                sync.syncing
                                    ? '正在同步…'
                                    : _formatSyncTime(sync.lastSyncAt),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: palette.muted,
                                      fontWeight: FontWeight.w500,
                                    ),
                              ),
                              if (sync.error != null && !sync.syncing)
                                Text(
                                  sync.error!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(color: palette.muted),
                                ),
                            ] else
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  'Vee·映',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        color: palette.title,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _pickAvatar(BuildContext context, WidgetRef ref) {
    final current = ref.read(profileAvatarProvider);
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(
            '选择头像',
            style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final choice in profileAvatars)
                _Avatar(
                  asset: choice.asset,
                  selected: choice.id == current,
                  accent: choice.accent,
                  onTap: () {
                    ref.read(profileAvatarProvider.notifier).select(choice.id);
                    Navigator.of(ctx).pop();
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _sync(BuildContext context, WidgetRef ref) async {
    final attempt = await ref
        .read(cloudSyncProvider.notifier)
        .sync(manual: true);
    if (!context.mounted || attempt.skipped) return;
    final ok = attempt.ok;
    unawaited(
      VToast.show(
        context,
        ok: ok,
        message: ok ? '同步完成' : (attempt.message ?? '同步失败'),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.asset,
    required this.onTap,
    this.selected = false,
    this.accent,
  });

  final String asset;
  final VoidCallback onTap;
  final bool selected;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '选择头像',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 76,
          height: 76,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? accent?.withValues(alpha: 0.16)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Image.asset(asset, fit: BoxFit.contain),
        ),
      ),
    );
  }
}

class _SyncButton extends StatelessWidget {
  const _SyncButton({
    required this.syncing,
    required this.background,
    required this.foreground,
    required this.onPressed,
  });

  final bool syncing;
  final Color background;
  final Color foreground;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.28),
      borderRadius: BorderRadius.circular(AppTokens.radiusCapsule),
      child: InkWell(
        onTap: syncing ? null : onPressed,
        borderRadius: BorderRadius.circular(AppTokens.radiusCapsule),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (syncing)
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: foreground,
                  ),
                )
              else
                Icon(Icons.sync_rounded, size: 18, color: foreground),
              const SizedBox(width: 4),
              Text(
                syncing ? '同步中' : '同步',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatSyncTime(DateTime? time) {
  if (time == null) return '尚未同步';
  String two(int value) => value.toString().padLeft(2, '0');
  return '上次同步 ${time.year}-${two(time.month)}-${two(time.day)} ${two(time.hour)}:${two(time.minute)}';
}

class _CardPalette {
  const _CardPalette({
    required this.background,
    required this.title,
    required this.muted,
    required this.button,
    required this.onButton,
    required this.gloss,
  });

  factory _CardPalette.forAvatar(Color accent, ColorScheme scheme, bool isDark) {
    Color mix(double strength) {
      final base = isDark ? scheme.surface : Colors.white;
      return Color.alphaBlend(accent.withValues(alpha: strength), base);
    }

    return _CardPalette(
      background: isDark
          ? [mix(0.24), mix(0.36), mix(0.48)]
          : [mix(0.14), mix(0.26), mix(0.38)],
      title: scheme.onSurface,
      muted: scheme.onSurfaceVariant,
      button: scheme.primary,
      onButton: scheme.onPrimary,
      gloss: isDark ? 0.08 : 0.45,
    );
  }

  final List<Color> background;
  final Color title;
  final Color muted;
  final Color button;
  final Color onButton;
  final double gloss;
}
