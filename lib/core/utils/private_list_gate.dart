import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/utils/db.dart';
import 'package:vee/core/utils/device_auth.dart';
import 'package:vee/features/user/providers/user_settings_provider.dart';
import 'package:vee/shared/ui/v_toast.dart';

/// Opens [routeName] after optional device auth when
/// [UserSettingsState.protectPrivateLists] is enabled.
Future<void> openPrivateListRoute(
  BuildContext context,
  WidgetRef ref,
  String routeName,
) async {
  final protect =
      ref.read(userSettingsProvider).value?.protectPrivateLists ?? false;
  if (protect) {
    final ok = await DeviceAuth.authenticate(reason: '请验证指纹或锁屏密码后查看内容');
    if (!context.mounted) return;
    if (!ok) {
      await VToast.show(context, message: '验证未通过，请重新尝试', ok: false);
      return;
    }
  }
  if (!context.mounted) return;
  await _explainPrivateList(context);
  if (!context.mounted) return;
  await Navigator.pushNamed(context, routeName);
}

Future<void> _explainPrivateList(BuildContext context) async {
  try {
    if (DB().get<bool>(CacheKeys.privateListExplained) == true) return;
  } catch (_) {
    return;
  }
  if (!context.mounted) return;

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('隐私记录'),
      content: const Text('标记为私密的站源，观看历史和收藏会放在这里，和普通列表分开。'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('知道了'),
        ),
      ],
    ),
  );

  try {
    await DB().save(CacheKeys.privateListExplained, true);
  } catch (_) {}
}
