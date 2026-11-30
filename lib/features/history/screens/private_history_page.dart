import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/models/history.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/utils/custom_menu.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/shared/widgets/adaptive_aspect_cover.dart';
import 'package:vee/core/utils/play_url_format_cache.dart';
import 'package:vee/features/history/providers/history_provider.dart';
import 'package:vee/route.dart';
import 'package:vee/shared/widgets/app_dialogs.dart';
import 'package:vee/shared/widgets/selection_bottom_bar.dart';
import 'package:vee/shared/widgets/app_empty_state.dart';
import 'package:vee/shared/widgets/app_poster_card.dart';
import 'package:vee/shared/widgets/app_scaffold.dart';

class PrivateHistoryPage extends ConsumerStatefulWidget {
  const PrivateHistoryPage({super.key});

  @override
  ConsumerState<PrivateHistoryPage> createState() => _PrivateHistoryPageState();
}

class _PrivateHistoryPageState extends ConsumerState<PrivateHistoryPage> {
  bool _isManaging = false;
  final Set<String> _selectedIds = {};

  String _historyKey(History item) {
    return '${item.site.key}-${item.video.vodId}';
  }

  void _toggleSelection(String key) {
    setState(() {
      if (_selectedIds.contains(key)) {
        _selectedIds.remove(key);
      } else {
        _selectedIds.add(key);
      }
    });
  }

  void _exitManagement() {
    setState(() {
      _isManaging = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelectAll(List<History> histories) {
    setState(() {
      final keys = histories.map(_historyKey).toSet();
      if (_selectedIds.length == keys.length &&
          keys.every(_selectedIds.contains)) {
        _selectedIds.clear();
      } else {
        _selectedIds
          ..clear()
          ..addAll(keys);
      }
    });
  }

  Future<void> _deleteSelected(List<History> histories) async {
    if (_selectedIds.isEmpty) return;

    final confirm = await showAppConfirmDialog(
      title: '历史记录',
      context: context,
      message: '确定要删除所选记录吗？',
      confirmLabel: '删除',
      isDestructive: true,
    );

    if (confirm == true) {
      final deleteItems = histories
          .where((history) => _selectedIds.contains(_historyKey(history)))
          .toList();
      await ref.read(historyProvider.notifier).deleteHistories(deleteItems);
      _exitManagement();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(historyProvider);
    final scheme = Theme.of(context).colorScheme;

    final showList =
        state.value?.histories.where((item) => item.site.isPrivate).toList() ??
        [];

    return AppScaffold(
      appBar: AppBar(
        title: Text(
          '隐私记录',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: scheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
        actions: [
          TextButton(
            onPressed: showList.isEmpty
                ? null
                : () {
                    if (_isManaging) {
                      _exitManagement();
                    } else {
                      setState(() => _isManaging = true);
                    }
                  },
            child: Text(_isManaging ? '取消' : '管理'),
          ),
        ],
      ),
      bottomNavigationBar: _isManaging
          ? SelectionBottomBar(
              selectedCount: _selectedIds.length,
              allSelected:
                  showList.isNotEmpty &&
                  _selectedIds.length == showList.length &&
                  showList.every(
                    (item) => _selectedIds.contains(_historyKey(item)),
                  ),
              onToggleAll: () => _toggleSelectAll(showList),
              onDelete: _selectedIds.isEmpty
                  ? null
                  : () => _deleteSelected(showList),
            )
          : null,
      body: showList.isEmpty
          ? const AppEmptyState(
              message: '还没有隐私观看记录',
              subtitle: '私密站源的观看会出现在这里',
            )
          : _historyGrid(context, ref, showList, scheme),
    );
  }

  Widget _historyGrid(
    BuildContext context,
    WidgetRef ref,
    List<History> showList,
    ColorScheme scheme,
  ) {
    final width = MediaQuery.sizeOf(context).width;
    final itemWidth =
        (width - AppTokens.spaceMd * 2 - AppTokens.spaceMd) / 2;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.spaceMd,
        AppTokens.spaceSm,
        AppTokens.spaceMd,
        AppTokens.spaceXl,
      ),
      child: Wrap(
        spacing: AppTokens.spaceMd,
        runSpacing: AppTokens.spaceMd,
        children: [
          for (final item in showList)
            SizedBox(
              width: itemWidth,
              child: _historyCard(context, ref, item, scheme),
            ),
        ],
      ),
    );
  }

  Widget _historyCard(
    BuildContext context,
    WidgetRef ref,
    History item,
    ColorScheme scheme,
  ) {
    final key = _historyKey(item);
    final isSelected = _selectedIds.contains(key);
    final progress = Vee.formatDuration(
      Duration(milliseconds: int.parse(item.position ?? '0')),
    );

    return AppPosterCard(
      onTap: () {
        if (_isManaging) {
          _toggleSelection(key);
          return;
        }
        clickToPlay(context, ref, item);
      },
      onLongPress: () {
        if (_isManaging) return;
        showCustomMenu(context, item.site, item.video);
      },
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AdaptiveAspectCover(
                    cachePath: item.video.vodPicCache,
                    imageUrl: item.video.vodPic,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.spaceSm,
                  AppTokens.spaceXs,
                  AppTokens.spaceSm,
                  AppTokens.spaceSm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.video.vodName ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.site.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ),
                        const SizedBox(width: AppTokens.spaceXs),
                        Text(
                          progress,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_isManaging)
            Positioned(
              top: 8,
              right: 8,
              child: CircleAvatar(
                radius: 12,
                backgroundColor: isSelected
                    ? scheme.primary
                    : scheme.surfaceContainerHighest.withValues(alpha: 0.92),
                child: Icon(
                  isSelected ? Icons.check : Icons.radio_button_unchecked,
                  size: 16,
                  color: isSelected
                      ? scheme.onPrimary
                      : scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future clickToPlay(BuildContext context, WidgetRef ref, History item) async {
    PlayUrlFormatCache.instance.prefetchLatest(item.site, item.video);

    final result = await Navigator.pushNamed(
      context,
      AppRoute.play,
      arguments: {
        'site': item.site,
        'video': item.video,
        'videoIndex': int.parse(item.videoIndex ?? '0'),
        'vendorName': item.vendorName,
        'vendorIndex': item.vendorIndex,
        'position': Duration(milliseconds: int.parse((item.position ?? '0'))),
        'fromHistory': true,
        'playUrlMap': item.playUrls,
      },
    );

    if (result != null && result as bool) {
      ref.invalidate(historyProvider);
    }
  }
}
