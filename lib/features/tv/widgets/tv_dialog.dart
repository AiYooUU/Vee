import 'package:flutter/material.dart';
import 'package:vee/features/tv/tv_tokens.dart';
import 'package:vee/features/tv/widgets/tv_focus.dart';
import 'package:vee/features/tv/widgets/tv_glass.dart';

class TvChoice<T> {
  const TvChoice({required this.value, required this.label, this.subtitle});

  final T value;
  final String label;
  final String? subtitle;
}

/// 居中的毛玻璃面板，弹窗统一外观。
class TvDialogPanel extends StatelessWidget {
  const TvDialogPanel({
    super.key,
    required this.title,
    required this.child,
    this.width = 460,
  });

  final String title;
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: context.tvs(width),
          maxHeight: size.height * 0.84,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: TvGlass(
            borderRadius: BorderRadius.circular(context.tvs(TvTokens.radiusPanel)),
            tint: TvTokens.glassTintSolid,
            padding: EdgeInsets.all(context.tvs(22)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: TvTokens.textPrimary,
                  ),
                ),
                SizedBox(height: context.tvs(16)),
                Flexible(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<T?> showTvPanel<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: '关闭',
    barrierColor: Colors.black.withValues(alpha: 0.55),
    transitionDuration: const Duration(milliseconds: 160),
    pageBuilder: (context, _, _) => FocusScope(autofocus: true, child: builder(context)),
    transitionBuilder: (context, animation, _, child) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween(begin: 0.96, end: 1.0).animate(animation),
        child: child,
      ),
    ),
  );
}

/// 遥控器可聚焦的单选弹窗；选项多时可滚动，当前项自动聚焦。
Future<T?> showTvChoice<T>({
  required BuildContext context,
  required String title,
  required List<TvChoice<T>> options,
  T? current,
}) {
  final currentIndex = current == null
      ? 0
      : options.indexWhere((option) => option.value == current);
  return showTvPanel<T>(
    context: context,
    builder: (context) => TvDialogPanel(
      title: title,
      child: ListView.separated(
        shrinkWrap: true,
        clipBehavior: Clip.none,
        padding: EdgeInsets.all(context.tvs(4)),
        itemCount: options.length,
        separatorBuilder: (_, _) => SizedBox(height: context.tvs(8)),
        itemBuilder: (context, i) {
          final selected = current != null && options[i].value == current;
          return TvListTile(
            autofocus: i == (currentIndex < 0 ? 0 : currentIndex),
            title: options[i].label,
            subtitle: options[i].subtitle,
            trailing: selected
                ? const Icon(Icons.check_rounded, color: TvTokens.accent)
                : null,
            onPressed: () => Navigator.pop(context, options[i].value),
          );
        },
      ),
    ),
  );
}

Future<bool> showTvConfirm({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = '确认',
}) async {
  final result = await showTvPanel<bool>(
    context: context,
    builder: (context) => TvDialogPanel(
      title: title,
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            message,
            style: const TextStyle(
              fontSize: 15,
              height: 1.5,
              color: TvTokens.textSecondary,
            ),
          ),
          SizedBox(height: context.tvs(22)),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TvChip(
                label: '取消',
                onPressed: () => Navigator.pop(context, false),
              ),
              SizedBox(width: context.tvs(12)),
              TvChip(
                label: confirmLabel,
                filled: true,
                autofocus: true,
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  return result == true;
}
