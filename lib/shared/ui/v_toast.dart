import 'package:another_flushbar/flushbar.dart';
import 'package:flutter/material.dart';

/// Unified toast entry. Wraps Flushbar; migrate call sites gradually.
abstract final class VToast {
  static Future<void> show(
    BuildContext context, {
    required String message,
    bool ok = true,
    Duration duration = const Duration(seconds: 3),
    IconData? icon,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Flushbar(
      flushbarPosition: FlushbarPosition.TOP,
      duration: duration,
      message: message,
      messageColor: ok ? scheme.onPrimaryContainer : scheme.onErrorContainer,
      backgroundColor: ok ? scheme.primaryContainer : scheme.errorContainer,
      icon: Icon(
        icon ?? (ok ? Icons.check_circle_outline : Icons.warning_amber_rounded),
        color: ok ? scheme.onPrimaryContainer : scheme.onErrorContainer,
      ),
    ).show(context);
  }
}
