import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/constants/const.dart';
import 'package:vee/core/utils/encrypted_cover.dart';
import 'package:vee/core/enums/loading_size.dart';
import 'package:vee/core/enums/loading_type.dart';
import 'package:vee/core/models/history.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/utils/custom_menu.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/core/utils/play_url_format_cache.dart';
import 'package:vee/core/utils/private_list_gate.dart';
import 'package:vee/features/app/providers/nav_index_provider.dart';
import 'package:vee/features/history/providers/history_provider.dart';
import 'package:vee/route.dart';
import 'package:vee/shared/widgets/app_dialogs.dart';
import 'package:vee/shared/widgets/selection_bottom_bar.dart';
import 'package:vee/shared/widgets/app_empty_state.dart';
import 'package:vee/shared/widgets/app_scaffold.dart';
import 'package:vee/shared/widgets/app_section_card.dart';
import 'package:vee/shared/widgets/shape_loading.dart';

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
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
      message: '确定要删除所选历史记录吗？',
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
    final historyStateAsync = ref.watch(historyProvider);

    return AppScaffold(
      appBar: AppBar(
        title: Text(
          '历史记录',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
        actions: [
          TextButton(
            onPressed: () {
              final showList = (historyStateAsync.asData?.value.histories ?? [])
                  .where((e) => !e.site.isPrivate)
                  .toList();
              if (showList.isEmpty) return;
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
      body: historyStateAsync.when(
        data: (historyState) =>
            _historyView(context, ref, historyState.histories),
        error: (error, stackTrace) => Center(child: Text('$error')),
        loading: () => const ShapeLoading(
          size: LoadingSize.small,
          type: LoadingType.file,
          text: '历史记录加载中...',
        ),
      ),
      floatingActionButton: _isManaging
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: AppTokens.spaceXl),
              child: FloatingActionButton(
                tooltip: '私密记录',
                onPressed: () => openPrivateListRoute(
                  context,
                  ref,
                  AppRoute.privateHistory,
                ),
                child: const Icon(Icons.fingerprint),
              ),
            ),
      bottomNavigationBar: _isManaging
          ? Builder(
              builder: (context) {
                final showList =
                    (historyStateAsync.asData?.value.histories ?? [])
                        .where((e) => !e.site.isPrivate)
                        .toList();
                final allSelected =
                    showList.isNotEmpty &&
                    _selectedIds.length == showList.length &&
                    showList.every(
                      (item) => _selectedIds.contains(_historyKey(item)),
                    );
                return SelectionBottomBar(
                  selectedCount: _selectedIds.length,
                  allSelected: allSelected,
                  onToggleAll: () => _toggleSelectAll(showList),
                  onDelete: _selectedIds.isEmpty
                      ? null
                      : () => _deleteSelected(showList),
                );
              },
            )
          : null,
    );
  }

  Widget _historyView(
    BuildContext context,
    WidgetRef ref,
    List<History> histories,
  ) {
    final showList = histories
        .where((element) => !element.site.isPrivate)
        .toList();
    if (showList.isEmpty) {
      final onlyPrivate = histories.isNotEmpty;
      return AppEmptyState(
        message: '还没有观看记录',
        subtitle: '去首页挑一部开始看吧',
        actionLabel: onlyPrivate ? null : '去首页',
        onAction: onlyPrivate
            ? null
            : () {
                ref.read(navIndexProvider.notifier).changeNavIndex(1);
                Navigator.of(context).pop();
              },
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.spaceSm,
        AppTokens.spaceSm,
        AppTokens.spaceSm,
        AppTokens.spaceXl,
      ),
      itemCount: showList.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppTokens.spaceSm),
      itemBuilder: (context, index) {
        return _historyItem(context, ref, showList[index], index);
      },
    );
  }

  Widget _historyItem(
    BuildContext context,
    WidgetRef ref,
    History item,
    int index,
  ) {
    String cachePath = item.video.vodPicCache ?? '';
    final key = _historyKey(item);
    final isSelected = _selectedIds.contains(key);
    final scheme = Theme.of(context).colorScheme;

    return AppSectionCard(
      padding: const EdgeInsets.all(AppTokens.spaceSm),
      child: InkWell(
        borderRadius: AppTokens.borderPanel,
        onTap: () {
          if (_isManaging) {
            _toggleSelection(key);
            return;
          }
          clickToPlay(context, ref, item);
        },
        onLongPress: () {
          if (_isManaging) {
            return;
          }
          showCustomMenu(context, item.site, item.video);
        },
        child: SizedBox(
          height: 120 * AppTokens.uiScale(context),
          child: Stack(
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: ClipRRect(
                      borderRadius: AppTokens.borderCard,
                      child: cachePath.isNotEmpty
                          ? Image.file(
                              File(cachePath),
                              fit: BoxFit.cover,
                              height: double.infinity,
                              errorBuilder: (context, error, stackTrace) =>
                                  Image.asset(
                                    'assets/images/404.png',
                                    fit: BoxFit.cover,
                                  ),
                            )
                          : CachedNetworkImage(
                              imageUrl: item.video.vodPic ?? '',
                              fit: BoxFit.cover,
                              cacheManager: coverCacheManager(
                                item.video.vodPic,
                              ),
                              errorWidget: (context, url, error) => Image.asset(
                                'assets/images/404.png',
                                fit: BoxFit.cover,
                              ),
                              httpHeaders: item.site.key == 'douban'
                                  ? Const.doubanHeader
                                  : null,
                            ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceMd),
                  Expanded(
                    flex: 6,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          maxLines: 2,
                          item.video.vodName ?? '',
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: AppTokens.spaceMd),
                        Text(
                          item.site.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: AppTokens.spaceXl),
                        Text(
                          () {
                            final episode = int.tryParse(item.videoIndex ?? '');
                            if (episode == null) return '最近播放';
                            return '第${episode + 1}集';
                          }(),
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: AppTokens.spaceXs),
                        Text(
                          '看到 ${Vee.formatDuration(Duration(milliseconds: int.tryParse(item.position ?? '') ?? 0))}',
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (_isManaging)
                Positioned(
                  top: 4,
                  right: 4,
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: isSelected
                        ? scheme.primary
                        : scheme.surfaceContainerHighest,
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
        ),
      ),
    );
  }

  /// 跳转播放页
  Future clickToPlay(BuildContext context, WidgetRef ref, History item) async {
    // 与转场并行拉最新详情选集，避免只靠过期的 vodRemarks / 历史 playUrls
    PlayUrlFormatCache.instance.prefetchLatest(item.site, item.video);

    final result = await Navigator.pushNamed(
      context,
      AppRoute.play,
      arguments: {
        'site': item.site,
        'video': item.video,
        'videoIndex': int.tryParse(item.videoIndex ?? '') ?? 0,
        'vendorName': item.vendorName,
        'vendorIndex': item.vendorIndex,
        'position': Duration(
          milliseconds: int.tryParse(item.position ?? '') ?? 0,
        ),
        'fromHistory': true,
        'playUrlMap': item.playUrls,
      },
    );

    if (result != null && result as bool) {
      ref.invalidate(historyProvider);
    }
  }
}
