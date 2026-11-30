import 'package:flutter/material.dart';
import 'package:vee/core/themes/app_tokens.dart';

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
              TextButton(
                onPressed: onToggleAll,
                child: Text(allSelected ? '取消全选' : '全选'),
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
