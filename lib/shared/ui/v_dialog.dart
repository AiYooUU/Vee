import 'package:flutter/material.dart';
import 'package:vee/shared/widgets/app_dialogs.dart';

/// Unified dialog entry. Delegates to [showAppConfirmDialog] / [showAppDialog].
abstract final class VDialog {
  static Future<bool?> confirm({
    required BuildContext context,
    required String message,
    String? title,
    String cancelLabel = '取消',
    String confirmLabel = '确定',
    bool isDestructive = false,
  }) {
    return showAppConfirmDialog(
      context: context,
      message: message,
      title: title,
      cancelLabel: cancelLabel,
      confirmLabel: confirmLabel,
      isDestructive: isDestructive,
    );
  }

  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool barrierDismissible = true,
  }) {
    return showAppDialog<T>(
      context: context,
      builder: builder,
      barrierDismissible: barrierDismissible,
    );
  }
}
