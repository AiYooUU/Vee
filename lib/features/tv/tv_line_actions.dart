import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/utils/resource_lines.dart';
import 'package:vee/features/app/providers/app_state_provider.dart';
import 'package:vee/features/user/providers/resource_line_tick.dart';
import 'package:vee/features/user/providers/user_settings_provider.dart';
import 'package:vee/shared/ui/v_toast.dart';

/// 切换或重新拉取一条线路。
/// async 间隙后重新 [ref.read] notifier，避免 autoDispose 后仍拿着已 disposed 的实例。
Future<bool> applyTvResourceLine(
  WidgetRef ref,
  BuildContext context,
  String key, {
  String? success,
}) async {
  final app = ref.read(appStateProvider.notifier);
  final tick = ref.read(resourceLineTickProvider.notifier);
  final current = ref.read(userSettingsProvider).value?.resourceLine ?? '';
  try {
    if (key != current) {
      await app.rememberHomeForLine(current);
      if (!context.mounted) return false;
      ref.read(userSettingsProvider.notifier).setResourceLine(key);
    }
    await app.saveNewSiteList();
    if (!context.mounted) return false;
    tick.bump();
    if (success != null) {
      await VToast.show(context, message: success, ok: true);
    }
    return true;
  } catch (_) {
    if (key != current && context.mounted) {
      ref.read(userSettingsProvider.notifier).setResourceLine(
        current.isEmpty ? '' : ResourceLines.normalizeKey(current),
      );
    }
    if (context.mounted) {
      await VToast.show(context, message: '线路拉取失败', ok: false);
    }
    return false;
  }
}
