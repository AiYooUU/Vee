import 'package:flutter/material.dart';
import 'package:vee/core/themes/app_tokens.dart';

/// 设置类「单选列表」弹窗的选项
class SettingOption<T> {
  const SettingOption({
    required this.value,
    required this.label,
    this.subtitle,
  });

  final T value;
  final String label;
  final String? subtitle;
}

/// 通用设置选项弹窗（封面大小 / 更新间隔 / 解码模式等）
Future<T?> showSettingOptionDialog<T>({
  required BuildContext context,
  required String title,
  required List<SettingOption<T>> options,
  required T current,
  bool Function(T a, T b)? equals,
}) {
  bool same(T a, T b) => equals != null ? equals(a, b) : a == b;

  return showDialog<T>(
    context: context,
    builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      final textTheme = Theme.of(context).textTheme;
      final size = MediaQuery.sizeOf(context);
      final isLandscape = size.width > size.height;
      final dialogW = isLandscape ? 420.0 : (size.width * 0.86).clamp(280.0, 360.0);

      return AlertDialog(
        constraints: BoxConstraints(minWidth: dialogW, maxWidth: dialogW),
        title: Text(
          title,
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final option in options)
              InkWell(
                onTap: () => Navigator.pop(context, option.value),
                borderRadius: AppTokens.borderCard,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              option.label,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: same(option.value, current)
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ),
                            if (option.subtitle != null)
                              Text(
                                option.subtitle!,
                                style: textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (same(option.value, current))
                        Icon(Icons.check_rounded, color: scheme.primary)
                      else
                        const SizedBox(width: 24),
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

/// 整数滑块设置弹窗（弹幕区域 / 字号等）
Future<int?> showSettingSliderDialog({
  required BuildContext context,
  required String title,
  required int value,
  required int min,
  required int max,
  required String Function(int value) labelOf,
  int? divisions,
}) {
  var current = value.clamp(min, max);
  final div = divisions ?? (max - min);
  return showDialog<int>(
    context: context,
    builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      final textTheme = Theme.of(context).textTheme;
      return AlertDialog(
        title: Text(
          title,
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        content: StatefulBuilder(
          builder: (context, setLocal) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  labelOf(current),
                  style: textTheme.titleMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Slider(
                  min: min.toDouble(),
                  max: max.toDouble(),
                  divisions: div <= 0 ? 1 : div,
                  value: current.toDouble(),
                  label: labelOf(current),
                  onChanged: (v) => setLocal(() => current = v.round()),
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, current),
            child: const Text('确定'),
          ),
        ],
      );
    },
  );
}
