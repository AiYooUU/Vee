import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/models/favorite.dart';
import 'package:vee/core/models/history.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/utils/play_url_format_cache.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/features/favorite/providers/favorite_provider.dart';
import 'package:vee/features/history/providers/history_provider.dart';
import 'package:vee/features/tv/tv_routes.dart';
import 'package:vee/features/tv/tv_tokens.dart';
import 'package:vee/features/tv/widgets/tv_dialog.dart';
import 'package:vee/features/tv/widgets/tv_focus.dart';
import 'package:vee/features/tv/widgets/tv_poster.dart';
import 'package:vee/shared/ui/v_toast.dart';

enum _ItemAction { delete, clear }

/// 历史 / 收藏。OK 打开详情，长按确认键或菜单键删除、清空。
/// 线路声明为私密的站源只出现在 [isPrivate] 页，入口在设置里。
class TvLibraryPage extends ConsumerWidget {
  const TvLibraryPage({
    super.key,
    required this.favorites,
    this.isPrivate = false,
  });

  final bool favorites;
  final bool isPrivate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (favorites) {
      final state = ref.watch(favoriteProvider);
      return state.when(
        loading: () => const _Hint('正在加载…'),
        error: (error, _) => _Hint('$error'),
        data: (data) {
          final items = data.favorites
              .where((item) => item.site.isPrivate == isPrivate)
              .toList();
          return _Body(
            title: isPrivate ? '私密收藏' : '我的收藏',
            empty: '还没有收藏',
            count: items.length,
            itemBuilder: (context, index) =>
                _favoriteCard(context, ref, items[index], items),
          );
        },
      );
    }

    final state = ref.watch(historyProvider);
    return state.when(
      loading: () => const _Hint('正在加载…'),
      error: (error, _) => _Hint('$error'),
      data: (data) {
        final items = data.histories
            .where((item) => item.site.isPrivate == isPrivate)
            .toList();
        return _Body(
          title: isPrivate ? '隐私历史' : '观看历史',
          empty: '还没有观看记录',
          count: items.length,
          itemBuilder: (context, index) =>
              _historyCard(context, ref, items[index], autofocus: index == 0),
        );
      },
    );
  }

  Widget _favoriteCard(
    BuildContext context,
    WidgetRef ref,
    Favorite item,
    List<Favorite> visible,
  ) {
    return TvPoster(
      autofocus: identical(item, visible.firstOrNull),
      title: item.video.vodName ?? '未知',
      subtitle: item.site.displayName,
      score: item.video.displayScore,
      imageUrl: item.video.vodPic,
      cachePath: item.video.vodPicCache,
      onPressed: () => openTvDetail(context, item.site, item.video),
      onLongPress: () async {
        final action = await _askAction(context, item.video.vodName);
        if (action == null || !context.mounted) return;
        final notifier = ref.read(favoriteProvider.notifier);
        if (action == _ItemAction.delete) {
          await notifier.deleteFavorite(item);
        } else if (await _confirmClear(context, '收藏')) {
          await notifier.deleteFavorites(visible);
        }
      },
    );
  }

  Widget _historyCard(
    BuildContext context,
    WidgetRef ref,
    History item, {
    bool autofocus = false,
  }) {
    final index = int.tryParse(item.videoIndex ?? '') ?? 0;
    final ms = int.tryParse(item.position ?? '') ?? 0;
    final List<PlayUrl> episodes = item.playUrls.isEmpty
        ? const []
        : (item.playUrls[item.vendorName] ?? item.playUrls.values.first);
    final episodeName = index < episodes.length
        ? episodes[index].name
        : '第${index + 1}集';
    final progressText = tvMetaLine([
      if (episodes.length > 1) episodeName,
      if (ms > 0) Vee.formatDuration(Duration(milliseconds: ms)),
    ]);
    return TvPoster(
      autofocus: autofocus,
      title: item.video.vodName ?? '未知',
      subtitle: progressText.isEmpty ? item.site.displayName : progressText,
      badge: item.site.displayName,
      imageUrl: item.video.vodPic,
      cachePath: item.video.vodPicCache,
      // 历史没有存时长，多集时用集数表示进度
      progress: episodes.length > 1 ? (index + 1) / episodes.length : null,
      onPressed: () {
        PlayUrlFormatCache.instance.prefetchLatest(item.site, item.video);
        unawaited(openTvDetail(context, item.site, item.video));
      },
      onLongPress: () async {
        final action = await _askAction(context, item.video.vodName);
        if (action == null || !context.mounted) return;
        final notifier = ref.read(historyProvider.notifier);
        if (action == _ItemAction.delete) {
          await notifier.deleteHistory(item);
        } else if (await _confirmClear(context, '观看记录')) {
          await notifier.deleteAllHistories(isPrivate: isPrivate);
        }
      },
    );
  }

  Future<_ItemAction?> _askAction(BuildContext context, String? name) {
    return showTvChoice<_ItemAction>(
      context: context,
      title: name ?? '操作',
      options: const [
        TvChoice(value: _ItemAction.delete, label: '删除这一条'),
        TvChoice(value: _ItemAction.clear, label: '全部清空'),
      ],
    );
  }

  Future<bool> _confirmClear(BuildContext context, String what) async {
    final ok = await showTvConfirm(
      context: context,
      title: '清空$what',
      message: '清空后无法恢复。',
      confirmLabel: '清空',
    );
    if (ok && context.mounted) {
      unawaited(VToast.show(context, message: '已清空', ok: true));
    }
    return ok;
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.title,
    required this.empty,
    required this.count,
    required this.itemBuilder,
  });

  final String title;
  final String empty;
  final int count;
  final Widget Function(BuildContext, int) itemBuilder;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            context.tvs(36),
            context.tvs(8),
            context.tvs(36),
            context.tvs(4),
          ),
          child: TvSectionTitle(
            title,
            trailing: Text(
              count == 0 ? '' : '$count 部 · 长按确认键或菜单键可删除',
              style: const TextStyle(
                fontSize: 12,
                color: TvTokens.textTertiary,
              ),
            ),
          ),
        ),
        Expanded(
          child: count == 0
              ? _Hint(empty)
              : TvPosterGrid(itemCount: count, itemBuilder: itemBuilder),
        ),
      ],
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(text, style: const TextStyle(color: TvTokens.textTertiary)),
    );
  }
}
