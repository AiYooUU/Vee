import 'package:flutter/material.dart';
import 'package:vee/core/models/notice.dart';
import 'package:vee/core/themes/app_tokens.dart';

/// 远程 JSON 驱动的通知弹窗。
///
/// 返回值：
/// - `true`：用户点击「确认」（调用方应持久化，不再弹出）
/// - `false` / `null`：稍后提醒或关闭（下次启动仍弹出）
class NoticeAlert extends StatelessWidget {
  final Notice notice;

  const NoticeAlert({super.key, required this.notice});

  static Future<bool?> show(BuildContext context, Notice notice) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: notice.normalizedButtonCount > 1,
      builder: (_) => NoticeAlert(notice: notice),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final size = MediaQuery.sizeOf(context);
    final isLandscape = size.width > size.height;
    final contentHeight = (size.height * (isLandscape ? 0.5 : 0.38))
        .clamp(200.0, isLandscape ? 340.0 : 400.0);
    final dualButtons = notice.normalizedButtonCount > 1;

    return AlertDialog(
      backgroundColor: scheme.surfaceContainerLow,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      title: Text(
        notice.noticeTitle.isEmpty ? '通知' : notice.noticeTitle,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: (size.width * 0.9).clamp(280.0, 440.0),
        child: Container(
          padding: const EdgeInsets.all(AppTokens.spaceMd),
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            borderRadius: AppTokens.borderPanel,
          ),
          height: contentHeight,
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Text(
              notice.noticeContent,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: scheme.onSurface,
                height: 1.45,
              ),
            ),
          ),
        ),
      ),
      actions: [
        if (dualButtons)
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              '稍后提醒',
              style: TextStyle(color: scheme.onSurface),
            ),
          ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('确认'),
        ),
      ],
    );
  }
}
