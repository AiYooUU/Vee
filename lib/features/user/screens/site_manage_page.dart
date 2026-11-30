import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/utils/resource_lines.dart';
import 'package:vee/features/app/providers/app_state_provider.dart';
import 'package:vee/features/user/providers/resource_line_tick.dart';
import 'package:vee/features/user/providers/user_settings_provider.dart';
import 'package:vee/shared/widgets/app_empty_state.dart';
import 'package:vee/shared/widgets/app_scaffold.dart';
import 'package:vee/shared/widgets/app_section_card.dart';

/// 站源管理：展示缓存站源，可编辑「主页 / 使用」
class SiteManagePage extends ConsumerWidget {
  const SiteManagePage({super.key});

  static const _columnWidths = <int, TableColumnWidth>{
    0: FlexColumnWidth(2.8),
    1: FlexColumnWidth(1.6),
    2: FlexColumnWidth(1.6),
    3: FlexColumnWidth(1.4),
    4: FlexColumnWidth(1.6),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appState = ref.watch(appStateProvider);
    ref.watch(resourceLineTickProvider);
    final lineName = ResourceLines.label(
      ref.watch(userSettingsProvider).value?.resourceLine,
    );
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return AppScaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: Text(
          '站源管理',
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
      ),
      body: appState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败: $e')),
        data: (state) {
          final list = ref.read(appStateProvider.notifier).managedSites();
          if (list.isEmpty) {
            return AppEmptyState(
              message: '暂无站源',
              subtitle: '当前线路：$lineName\n更新线路后再回来管理',
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.spaceLg,
                  AppTokens.spaceSm,
                  AppTokens.spaceLg,
                  0,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '当前线路：$lineName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.spaceMd,
                  AppTokens.spaceSm,
                  AppTokens.spaceMd,
                  0,
                ),
                child: AppSectionCard(
                  shadow: false,
                  padding: EdgeInsets.zero,
                  radius: const BorderRadius.vertical(
                    top: Radius.circular(AppTokens.radiusPanel),
                  ),
                  child: Table(
                    columnWidths: _columnWidths,
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    children: [_headerRow(scheme, textTheme)],
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceXs),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.spaceMd,
                    0,
                    AppTokens.spaceMd,
                    AppTokens.spaceSm,
                  ),
                  child: AppSectionCard(
                    shadow: true,
                    padding: EdgeInsets.zero,
                    radius: const BorderRadius.vertical(
                      bottom: Radius.circular(AppTokens.radiusPanel),
                    ),
                    child: ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        indent: AppTokens.spaceLg,
                        endIndent: AppTokens.spaceLg,
                        color: scheme.outlineVariant.withValues(alpha: 0.45),
                      ),
                      itemBuilder: (context, index) {
                        final site = list[index];
                        return Table(
                          columnWidths: _columnWidths,
                          defaultVerticalAlignment:
                              TableCellVerticalAlignment.middle,
                          children: [
                            _dataRow(
                              context,
                              site: site,
                              onHomeChanged: () {
                                ref
                                    .read(appStateProvider.notifier)
                                    .changeHomeSite(site);
                              },
                              onEnabledChanged: (v) {
                                ref
                                    .read(appStateProvider.notifier)
                                    .setSiteEnabled(site.key, v);
                              },
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  TableRow _headerRow(ColorScheme scheme, TextTheme textTheme) {
    final style = textTheme.labelMedium?.copyWith(
      color: scheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );
    return TableRow(
      children: [
        _cell(
          Text('站源名称', style: style),
          align: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spaceLg,
            vertical: AppTokens.spaceMd,
          ),
        ),
        _cell(Text('隐私', style: style)),
        _cell(Text('可搜索', style: style)),
        _cell(Text('主页', style: style)),
        _cell(Text('启用', style: style)),
      ],
    );
  }

  TableRow _dataRow(
    BuildContext context, {
    required Site site,
    required VoidCallback onHomeChanged,
    required ValueChanged<bool> onEnabledChanged,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final nameStyle = textTheme.bodySmall?.copyWith(
      fontWeight: site.isHomeSite ? FontWeight.w600 : FontWeight.w400,
    );

    return TableRow(
      children: [
        _cell(
          Text(
            site.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: nameStyle,
          ),
          align: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spaceMd,
            vertical: AppTokens.spaceSm,
          ),
        ),
        _cell(
          Icon(
            site.isPrivate ? Icons.lock : Icons.lock_open,
            size: 18,
            color: site.isPrivate
                ? scheme.primary
                : scheme.outline.withValues(alpha: 0.6),
          ),
        ),
        _cell(
          Icon(
            site.searchable ? Icons.check_circle : Icons.cancel,
            size: 18,
            color: site.searchable
                ? scheme.primary
                : scheme.outline.withValues(alpha: 0.6),
          ),
        ),
        _cell(
          IconButton(
            tooltip: '设为主页',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            onPressed: site.enabled ? onHomeChanged : null,
            icon: Icon(
              site.isHomeSite ? Icons.home : Icons.home_outlined,
              size: 20,
              color: site.isHomeSite
                  ? scheme.primary
                  : scheme.outline.withValues(alpha: 0.5),
            ),
          ),
        ),
        _cell(
          Transform.scale(
            scale: 0.65,
            child: Switch(
              value: site.enabled,
              onChanged: onEnabledChanged,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ),
      ],
    );
  }

  Widget _cell(
    Widget child, {
    Alignment align = Alignment.center,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      horizontal: AppTokens.spaceXs,
      vertical: 0.6,
    ),
  }) {
    return Padding(
      padding: padding,
      child: Align(alignment: align, child: child),
    );
  }
}
