import 'package:flutter/material.dart';
import 'package:vee/core/themes/app_tokens.dart';

/// Shared confirm dialog shell: large radius, capped width, landscape-safe.
Future<bool?> showAppConfirmDialog({
  required BuildContext context,
  required String message,
  String? title,
  String cancelLabel = '取消',
  String confirmLabel = '确定',
  bool isDestructive = false,
}) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) {
      final scheme = Theme.of(ctx).colorScheme;
      final maxW = MediaQuery.sizeOf(ctx).width;
      final isLandscape = maxW > MediaQuery.sizeOf(ctx).height;

      return AlertDialog(
        constraints: BoxConstraints(
          maxWidth: isLandscape ? 420 : (maxW * 0.86).clamp(280.0, 360.0),
        ),
        title: title == null
            ? null
            : Text(
                title,
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
        content: Text(
          message,
          style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            style: isDestructive
                ? FilledButton.styleFrom(
                    backgroundColor: scheme.error,
                    foregroundColor: scheme.onError,
                  )
                : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
}

/// Constrains any custom dialog body to the shared max width / radius.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (ctx) {
      final maxW = MediaQuery.sizeOf(ctx).width;
      final isLandscape = maxW > MediaQuery.sizeOf(ctx).height;
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: AppTokens.borderPanel),
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.spaceXl,
          vertical: AppTokens.spaceXl,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isLandscape ? 480 : (maxW * 0.9).clamp(280.0, 400.0),
          ),
          child: builder(ctx),
        ),
      );
    },
  );
}
