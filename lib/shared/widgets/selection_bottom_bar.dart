import 'package:flutter/material.dart';
import 'package:vee/core/themes/app_tokens.dart';

/// Radio-style control: circular indicator + 全选 / 取消全选.
class SelectAllControl extends StatelessWidget {
  const SelectAllControl({
    super.key,
    required this.allSelected,
    required this.onToggle,
    this.enabled = true,
  });

  final bool allSelected;
  final VoidCallback onToggle;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final labelStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
      color: enabled ? null : scheme.onSurface.withValues(alpha: 0.38),
    );
    return InkWell(
      onTap: enabled ? onToggle : null,
      borderRadius: BorderRadius.circular(AppTokens.radiusCapsule),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.spaceXs,
          vertical: AppTokens.spaceXs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: RadioGroup<bool>(
                groupValue: allSelected,
                onChanged: (_) {},
                child: IgnorePointer(
                  child: Radio<bool>(
                    value: true,
                    enabled: enabled,
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppTokens.spaceXs),
            Text(
              allSelected ? '取消全选' : '全选',
              style: labelStyle,
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom bar for multi-select lists: count, select-all, and a disabled-until-chosen delete.
class SelectionBottomBar extends StatelessWidget {
  const SelectionBottomBar({
    super.key,
    required this.selectedCount,
    required this.allSelected,
    required this.onToggleAll,
    required this.onDelete,
  });

  final int selectedCount;
  final bool allSelected;
  final VoidCallback onToggleAll;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spaceMd,
            vertical: AppTokens.spaceSm,
          ),
          child: Row(
            children: [
              Text(
                '已选 $selectedCount',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: AppTokens.spaceSm),
              SelectAllControl(
                allSelected: allSelected,
                onToggle: onToggleAll,
              ),
              const Spacer(),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                  disabledBackgroundColor: scheme.error.withValues(alpha: 0.38),
                  disabledForegroundColor: scheme.onError.withValues(
                    alpha: 0.7,
                  ),
                ),
                onPressed: onDelete,
                child: const Text('删除'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
