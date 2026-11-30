import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/enums/loading_size.dart';
import 'package:vee/core/enums/loading_type.dart';
import 'package:vee/core/models/favorite.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/shared/widgets/adaptive_aspect_cover.dart';
import 'package:vee/core/utils/custom_menu.dart';
import 'package:vee/core/utils/play_url_format_cache.dart';
import 'package:vee/core/utils/private_list_gate.dart';
import 'package:vee/features/favorite/providers/favorite_provider.dart';
import 'package:vee/route.dart';
import 'package:vee/shared/widgets/app_dialogs.dart';
import 'package:vee/shared/widgets/selection_bottom_bar.dart';
import 'package:vee/shared/widgets/app_empty_state.dart';
import 'package:vee/shared/widgets/app_poster_card.dart';
import 'package:vee/shared/widgets/app_scaffold.dart';
import 'package:vee/shared/widgets/shape_loading.dart';

/// 收藏页。[isPrivate] 为 true 时只展示私密站源的收藏，
/// 否则只展示普通站源的收藏。
class FavoritePage extends ConsumerStatefulWidget {
  const FavoritePage({super.key, this.isPrivate = false});

  final bool isPrivate;

  @override
  ConsumerState<FavoritePage> createState() => _FavoritePageState();
}

class _FavoritePageState extends ConsumerState<FavoritePage> {
  bool _isManaging = false;
  final Set<String> _selectedIds = {};

  String _favoriteKey(Favorite favorite) {
    return '${favorite.site.key}_${favorite.video.vodId}';
  }

  List<Favorite> _visible(List<Favorite> favorites) {
    return favorites
        .where((f) => f.site.isPrivate == widget.isPrivate)
        .toList();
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

  void _toggleSelectAll(List<Favorite> favorites) {
    setState(() {
      final keys = favorites.map(_favoriteKey).toSet();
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

  Future<void> _deleteSelected(List<Favorite> favorites) async {
    if (_selectedIds.isEmpty) return;

    final confirm = await showAppConfirmDialog(
      title: widget.isPrivate ? '隐私收藏' : '收藏',
      context: context,
      message: '确定要删除所选收藏吗？',
      confirmLabel: '删除',
      isDestructive: true,
    );

    if (confirm == true) {
      final deleteItems = favorites
          .where((favorite) => _selectedIds.contains(_favoriteKey(favorite)))
          .toList();
      await ref.read(favoriteProvider.notifier).deleteFavorites(deleteItems);
      _exitManagement();
    }
  }

  @override
  Widget build(BuildContext context) {
    final stateAsync = ref.watch(favoriteProvider);
    final showList = _visible(stateAsync.asData?.value.favorites ?? []);
    final allSelected =
        showList.isNotEmpty &&
        _selectedIds.length == showList.length &&
        showList.every((f) => _selectedIds.contains(_favoriteKey(f)));

    return AppScaffold(
      appBar: AppBar(
        title: Text(
          widget.isPrivate ? '隐私记录' : '收藏',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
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
      body: stateAsync.when(
        data: (state) =>
            _favoritesView(context, ref, _visible(state.favorites)),
        error: (error, stackTrace) => Center(child: Text('$error')),
        loading: () => const ShapeLoading(
          size: LoadingSize.small,
          type: LoadingType.file,
          text: '收藏列表加载中...',
        ),
      ),
      floatingActionButton: !widget.isPrivate && !_isManaging
          ? Padding(
              padding: const EdgeInsets.only(bottom: AppTokens.spaceXl),
              child: FloatingActionButton(
                tooltip: '隐私记录',
                onPressed: () => openPrivateListRoute(
                  context,
                  ref,
                  AppRoute.privateFavorite,
                ),
                child: const Icon(Icons.fingerprint),
              ),
            )
          : null,
      bottomNavigationBar: _isManaging
          ? SelectionBottomBar(
              selectedCount: _selectedIds.length,
              allSelected: allSelected,
              onToggleAll: () => _toggleSelectAll(showList),
              onDelete: _selectedIds.isEmpty
                  ? null
                  : () => _deleteSelected(showList),
            )
          : null,
    );
  }

  Widget _favoritesView(
    BuildContext context,
    WidgetRef ref,
    List<Favorite> favorites,
  ) {
    if (favorites.isEmpty) {
      return AppEmptyState(
        message: widget.isPrivate ? '还没有隐私收藏' : '还没有收藏',
        subtitle: widget.isPrivate
            ? '私密站源的收藏会出现在这里'
            : '点片名旁边的更多，可以把喜欢的片子收进来',
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final itemWidth = (width - AppTokens.spaceLg * 2 - AppTokens.spaceMd) / 2;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.spaceLg,
        AppTokens.spaceSm,
        AppTokens.spaceLg,
        AppTokens.spaceXl,
      ),
      child: Wrap(
        spacing: AppTokens.spaceMd,
        runSpacing: AppTokens.spaceMd,
        children: favorites.map((favorite) {
          final key = _favoriteKey(favorite);
          final isSelected = _selectedIds.contains(key);

          return SizedBox(
            width: itemWidth,
            child: AppPosterCard(
              onTap: () {
                if (_isManaging) {
                  _toggleSelection(key);
                  return;
                }
                clickToPlay(context, ref, favorite);
              },
              onLongPress: () {
                if (_isManaging) return;
                showCustomMenu(
                  context,
                  favorite.site,
                  favorite.video,
                  isFavorited: true,
                );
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
                            cachePath: favorite.video.vodPicCache,
                            imageUrl: favorite.video.vodPic,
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
                              favorite.video.vodName ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              favorite.site.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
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
                            : scheme.surfaceContainerHighest.withValues(
                                alpha: 0.92,
                              ),
                        child: Icon(
                          isSelected
                              ? Icons.check
                              : Icons.radio_button_unchecked,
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
          );
        }).toList(),
      ),
    );
  }

  /// 跳转播放页
  Future clickToPlay(BuildContext context, WidgetRef ref, Favorite item) async {
    PlayUrlFormatCache.instance.prefetch(item.site, item.video);
    final result = await Navigator.pushNamed(
      context,
      AppRoute.play,
      arguments: {'site': item.site, 'video': item.video},
    );

    if (result != null && result as bool) {
      ref.invalidate(favoriteProvider);
    }
  }
}
