import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/utils/resource_lines.dart';
import 'package:vee/features/app/providers/app_state_provider.dart';
import 'package:vee/features/tv/tv_tokens.dart';
import 'package:vee/features/tv/widgets/tv_dialog.dart';
import 'package:vee/features/tv/widgets/tv_focus.dart';
import 'package:vee/features/tv/widgets/tv_sub_page.dart';
import 'package:vee/features/user/providers/resource_line_tick.dart';
import 'package:vee/features/user/providers/user_settings_provider.dart';

/// 站源列表：确认键启用 / 停用或设为首页。
class TvSitesPage extends ConsumerWidget {
  const TvSitesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appState = ref.watch(appStateProvider);
    ref.watch(resourceLineTickProvider);
    final lineName = ResourceLines.label(
      ref.watch(userSettingsProvider).value?.resourceLine,
    );

    return TvSubPage(
      title: '站源管理',
      subtitle: '当前线路：$lineName',
      child: appState.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: TvTokens.accent),
        ),
        error: (error, _) => Center(child: Text('$error')),
        data: (_) {
          final list = ref.read(appStateProvider.notifier).managedSites();
          if (list.isEmpty) {
            return const Center(
              child: Text(
                '这条线路里没有站源',
                style: TextStyle(color: TvTokens.textTertiary),
              ),
            );
          }
          return ListView.separated(
            clipBehavior: Clip.none,
            padding: EdgeInsets.all(context.tvs(4)),
            itemCount: list.length,
            separatorBuilder: (_, _) => SizedBox(height: context.tvs(8)),
            itemBuilder: (context, index) {
              final site = list[index];
              return TvListTile(
                autofocus: index == 0,
                leading: Icon(
                  site.isHomeSite ? Icons.home_rounded : Icons.dns_outlined,
                  color: site.isHomeSite
                      ? TvTokens.accent
                      : site.enabled
                      ? TvTokens.textSecondary
                      : TvTokens.textTertiary,
                ),
                title: site.displayName,
                subtitle: _subtitle(site),
                trailing: Text(site.enabled ? '已启用' : '已停用'),
                onPressed: () => _editSite(context, ref, site),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _editSite(BuildContext context, WidgetRef ref, Site site) async {
    final action = await showTvChoice<String>(
      context: context,
      title: site.displayName,
      options: [
        TvChoice(value: 'toggle', label: site.enabled ? '停用' : '启用'),
        if (site.enabled && !site.isHomeSite)
          const TvChoice(value: 'home', label: '设为首页'),
      ],
    );
    if (action == 'toggle') {
      ref
          .read(appStateProvider.notifier)
          .setSiteEnabled(site.key, !site.enabled);
    } else if (action == 'home') {
      ref.read(appStateProvider.notifier).changeHomeSite(site);
    }
  }

  String _subtitle(Site site) {
    return [
      if (site.isHomeSite) '首页',
      if (site.searchable) '可搜索',
      if (site.isPrivate) '私密',
    ].join(' · ');
  }
}
