import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/models/history.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/spiders/spider.dart';
import 'package:vee/core/utils/play_url_format_cache.dart';
import 'package:vee/core/utils/spider_manager.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/features/app/providers/app_state_provider.dart';
import 'package:vee/features/favorite/providers/favorite_provider.dart';
import 'package:vee/features/history/providers/history_provider.dart';
import 'package:vee/features/tv/tv_routes.dart';
import 'package:vee/features/tv/tv_tokens.dart';
import 'package:vee/features/tv/widgets/tv_backdrop.dart';
import 'package:vee/features/tv/widgets/tv_dialog.dart';
import 'package:vee/features/tv/widgets/tv_focus.dart';
import 'package:vee/features/tv/widgets/tv_hero_info.dart';
import 'package:vee/shared/ui/v_toast.dart';
import 'package:vee_core/vee_core.dart';

/// 详情页：背景 + 影片信息，播放 / 继续播放、收藏、换源，线路和选集。
/// 本页不创建播放器，只拿播放列表；选好集数后进入 [TvPlayerPage]。
class TvDetailPage extends ConsumerStatefulWidget {
  const TvDetailPage({super.key, required this.site, required this.video});

  final Site site;
  final Video video;

  @override
  ConsumerState<TvDetailPage> createState() => _TvDetailPageState();
}

class _TvDetailPageState extends ConsumerState<TvDetailPage> {
  static const _rangeSize = 24;
  static const _columns = 8;

  final _cancel = SpiderCancelToken();
  final _playNode = FocusNode(debugLabel: 'detail-play');
  late Video _video = widget.video;
  Map<String, List<PlayUrl>> _lines = const {};
  bool _loadingLines = true;
  int _vendor = 0;
  int _range = 0;
  bool _reverse = false;
  bool _swapping = false;
  bool _vendorFromHistory = false;

  Site get site => widget.site;

  @override
  void initState() {
    super.initState();
    unawaited(_loadDetail());
    unawaited(_loadLines());
  }

  @override
  void dispose() {
    _cancel.cancel();
    _playNode.dispose();
    super.dispose();
  }

  History? _history(List<History>? all) {
    if (all == null) return null;
    for (final item in all) {
      if (item.site.key == site.key && item.video.vodId == _video.vodId) {
        return item;
      }
    }
    return null;
  }

  Future<void> _loadDetail() async {
    final spider = instance(site.spider, site);
    if (spider == null) return;
    try {
      final next = await spider.completeDetail(
        widget.video,
        kinds: ScoreKind.values.toSet(),
        cancel: _cancel,
      );
      if (mounted) setState(() => _video = next);
    } catch (_) {}
  }

  Future<void> _loadLines() async {
    final history = _history(ref.read(historyProvider).value?.histories);
    Map<String, List<PlayUrl>> lines = const {};
    try {
      lines = await PlayUrlFormatCache.instance.obtain(
        site,
        widget.video,
        updatePlayUrl: history != null,
        cancel: _cancel,
      );
    } on SpiderCancelled {
      return;
    } catch (_) {}
    if (lines.isEmpty && history != null) lines = history.playUrls;
    if (!mounted) return;
    setState(() {
      _lines = lines;
      _loadingLines = false;
      _selectHistoryVendor(history);
    });
  }

  /// 有观看记录时先停在上次的线路和集数区间。
  void _selectHistoryVendor(History? history) {
    if (history == null || _vendorFromHistory || _lines.isEmpty) return;
    _vendorFromHistory = true;
    final keys = _lines.keys.toList();
    var vendor = keys.indexOf(history.vendorName ?? '');
    if (vendor < 0) vendor = (history.vendorIndex ?? 0).clamp(0, keys.length - 1);
    _vendor = vendor;
    final index = int.tryParse(history.videoIndex ?? '') ?? 0;
    _range = index ~/ _rangeSize;
  }

  List<PlayUrl> get _episodes {
    if (_lines.isEmpty) return const [];
    return _lines.values.elementAt(_vendor.clamp(0, _lines.length - 1));
  }

  Future<void> _play({required int index, History? resume}) async {
    final keys = _lines.keys.toList();
    final vendorName = keys.isEmpty ? null : keys[_vendor.clamp(0, keys.length - 1)];
    final historyIndex = int.tryParse(resume?.videoIndex ?? '');
    final sameEpisode =
        resume != null &&
        historyIndex == index &&
        (resume.vendorName == null || resume.vendorName == vendorName);
    await openTvPlayer(
      context,
      site: site,
      video: _video,
      videoIndex: index,
      vendorName: vendorName,
      vendorIndex: _vendor,
      position: sameEpisode
          ? Duration(milliseconds: int.tryParse(resume.position ?? '') ?? 0)
          : null,
      fromHistory: resume != null,
      playUrlMap: _lines.isEmpty ? resume?.playUrls : _lines,
    );
    if (!mounted) return;
    ref.invalidate(historyProvider);
    _playNode.requestFocus();
  }

  Future<void> _toggleFavorite(bool saved) async {
    final favorites = ref.read(favoriteProvider).value?.favorites ?? const [];
    if (saved) {
      final item = favorites.firstWhere(
        (entry) =>
            entry.site.key == site.key && entry.video.vodId == _video.vodId,
      );
      await ref.read(favoriteProvider.notifier).deleteFavorite(item);
      if (mounted) unawaited(VToast.show(context, message: '已取消收藏'));
    } else {
      Vee.addToFavorites(site, _video);
      ref.invalidate(favoriteProvider);
      if (mounted) unawaited(VToast.show(context, message: '已收藏', ok: true));
    }
  }

  static String _normalize(String? name) => (name ?? '')
      .toLowerCase()
      .replaceAll(RegExp(r'[\s·・:：\-—_,，.。!！?？()（）\[\]【】《》]'), '');

  /// 换源：并发搜各站同名影片，列出来选。
  Future<void> _swapSource() async {
    if (_swapping) return;
    final target = _normalize(_video.vodName);
    if (target.isEmpty) return;
    final sites = (ref.read(appStateProvider).value?.siteList ?? const <Site>[])
        .where((item) => item.searchable && item.key != site.key)
        .toList();
    if (sites.isEmpty) {
      await VToast.show(context, message: '没有其它可搜索的站源', ok: false);
      return;
    }
    setState(() => _swapping = true);
    final cancel = SpiderCancelToken();
    final found = <({Site site, Video video})>[];
    await Future.wait(
      sites.map((candidate) async {
        final spider = instance(candidate.spider, candidate);
        if (spider == null) return;
        try {
          final slice = await spider
              .searchPage(_video.vodName, cancel: cancel)
              .timeout(const Duration(seconds: 12));
          for (final video in slice.videos) {
            if (_normalize(video.vodName) == target) {
              found.add((site: candidate, video: video));
            }
          }
        } catch (_) {}
      }),
    );
    cancel.cancel();
    if (!mounted) return;
    setState(() => _swapping = false);
    if (found.isEmpty) {
      await VToast.show(context, message: '其它站源没有找到同名影片', ok: false);
      return;
    }
    final picked = await showTvChoice<int>(
      context: context,
      title: '换源 · ${found.length} 个结果',
      options: [
        for (var i = 0; i < found.length; i++)
          TvChoice(
            value: i,
            label: found[i].site.displayName,
            subtitle: tvMetaLine([
              found[i].video.vodYear,
              found[i].video.typeName,
              found[i].video.vodRemarks,
            ]),
          ),
      ],
    );
    if (picked == null || !mounted) return;
    final next = found[picked];
    PlayUrlFormatCache.instance.prefetch(next.site, next.video);
    await Navigator.of(context).pushReplacement(
      tvRoute<void>(TvDetailPage(site: next.site, video: next.video)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final history = _history(ref.watch(historyProvider).value?.histories);
    if (!_loadingLines && !_vendorFromHistory && history != null) {
      _selectHistoryVendor(history);
    }
    final favorites = ref.watch(favoriteProvider).value?.favorites ?? const [];
    final saved = favorites.any(
      (item) => item.site.key == site.key && item.video.vodId == _video.vodId,
    );
    final side = context.tvs(48);

    return Scaffold(
      backgroundColor: TvTokens.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          TvBackdrop(video: _video),
          ListView(
            clipBehavior: Clip.none,
            padding: EdgeInsets.fromLTRB(
              side,
              context.tvs(48),
              side,
              context.tvs(36),
            ),
            children: [
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: 0.6,
                child: TvHeroInfo(
                  video: _video,
                  synopsisLines: 3,
                  extraScores: _video.scores?.scores,
                ),
              ),
              SizedBox(height: context.tvs(20)),
              _actions(history, saved),
              SizedBox(height: context.tvs(26)),
              ..._linesSection(history),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actions(History? history, bool saved) {
    final historyIndex = int.tryParse(history?.videoIndex ?? '');
    final episodes = _episodes;
    String playLabel = '播放';
    if (history != null && historyIndex != null) {
      final ms = int.tryParse(history.position ?? '') ?? 0;
      final name = historyIndex < episodes.length
          ? episodes[historyIndex].name
          : '第${historyIndex + 1}集';
      playLabel = episodes.length > 1 || ms <= 0
          ? '继续播放 $name'
          : '继续播放 ${Vee.formatDuration(Duration(milliseconds: ms))}';
    }
    return Wrap(
      spacing: context.tvs(12),
      runSpacing: context.tvs(10),
      children: [
        TvChip(
          label: playLabel,
          icon: Icons.play_arrow_rounded,
          filled: true,
          autofocus: true,
          focusNode: _playNode,
          onPressed: _loadingLines && history == null
              ? null
              : () => _play(
                  index: history == null ? 0 : (historyIndex ?? 0),
                  resume: history,
                ),
        ),
        TvChip(
          label: saved ? '已收藏' : '收藏',
          icon: saved ? Icons.star_rounded : Icons.star_outline_rounded,
          onPressed: () => _toggleFavorite(saved),
        ),
        if (site.key != tvPushSiteKey)
          TvChip(
            label: _swapping ? '搜索中…' : '换源',
            icon: Icons.swap_horiz_rounded,
            onPressed: _swapping ? null : _swapSource,
          ),
      ],
    );
  }

  List<Widget> _linesSection(History? history) {
    if (_loadingLines) {
      return [
        const Text('正在获取线路…', style: TextStyle(color: TvTokens.textTertiary)),
      ];
    }
    if (_lines.isEmpty) {
      return [
        const Text(
          '没有获取到播放地址，可以试试换源',
          style: TextStyle(color: TvTokens.textTertiary),
        ),
      ];
    }
    final keys = _lines.keys.toList();
    final episodes = _episodes;
    final rangeCount = episodes.isEmpty
        ? 1
        : ((episodes.length - 1) ~/ _rangeSize) + 1;
    final range = _range.clamp(0, rangeCount - 1);
    final historyIndex = int.tryParse(history?.videoIndex ?? '');
    final historyVendor = history?.vendorName;
    final currentVendor = keys[_vendor.clamp(0, keys.length - 1)];
    final watchedHere =
        historyVendor == null || historyVendor == currentVendor;

    // 倒序时区间也从最后一集往前数
    final indices = <int>[];
    final start = range * _rangeSize;
    final end = (start + _rangeSize).clamp(0, episodes.length);
    if (_reverse) {
      final revStart = episodes.length - 1 - start;
      final revEnd = (episodes.length - end);
      for (var i = revStart; i >= revEnd; i--) {
        indices.add(i);
      }
    } else {
      for (var i = start; i < end; i++) {
        indices.add(i);
      }
    }

    String rangeLabel(int r) {
      final a = r * _rangeSize;
      final b = ((r + 1) * _rangeSize).clamp(0, episodes.length) - 1;
      if (!_reverse) return '${a + 1}-${b + 1}';
      return '${episodes.length - a}-${episodes.length - b}';
    }

    return [
      if (keys.length > 1) ...[
        TvSectionTitle('线路', trailing: Text(
          '${keys.length} 条',
          style: const TextStyle(color: TvTokens.textTertiary, fontSize: 12),
        )),
        SizedBox(height: context.tvs(10)),
        Wrap(
          spacing: context.tvs(10),
          runSpacing: context.tvs(10),
          children: [
            for (var i = 0; i < keys.length; i++)
              TvChip(
                label: '${keys[i]} (${_lines[keys[i]]!.length})',
                dense: true,
                selected: i == _vendor,
                onPressed: () => setState(() {
                  // 换线路留在同一区间，对齐手机端：集数下标不变
                  _vendor = i;
                  final count = _lines[keys[i]]!.length;
                  final maxRange = count == 0 ? 0 : (count - 1) ~/ _rangeSize;
                  _range = _range.clamp(0, maxRange);
                }),
              ),
          ],
        ),
        SizedBox(height: context.tvs(22)),
      ],
      TvSectionTitle(
        '选集',
        trailing: Row(
          children: [
            Text(
              '共 ${episodes.length} 集',
              style: const TextStyle(color: TvTokens.textTertiary, fontSize: 12),
            ),
            const Spacer(),
            if (episodes.length > 1)
              TvChip(
                label: _reverse ? '倒序' : '正序',
                icon: Icons.swap_vert_rounded,
                dense: true,
                onPressed: () => setState(() {
                  _reverse = !_reverse;
                  _range = 0;
                }),
              ),
          ],
        ),
      ),
      if (rangeCount > 1) ...[
        SizedBox(height: context.tvs(10)),
        SizedBox(
          height: context.tvs(36),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: rangeCount,
            separatorBuilder: (_, _) => SizedBox(width: context.tvs(10)),
            itemBuilder: (context, r) => TvChip(
              label: rangeLabel(r),
              dense: true,
              selected: r == range,
              onPressed: () => setState(() => _range = r),
            ),
          ),
        ),
      ],
      SizedBox(height: context.tvs(12)),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        clipBehavior: Clip.none,
        padding: EdgeInsets.zero,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: _columns,
          mainAxisExtent: context.tvs(40),
          mainAxisSpacing: context.tvs(10),
          crossAxisSpacing: context.tvs(10),
        ),
        itemCount: indices.length,
        itemBuilder: (context, offset) {
          final index = indices[offset];
          final watched = watchedHere && index == historyIndex;
          return TvChip(
            label: episodes[index].name,
            dense: true,
            expand: true,
            selected: watched,
            onPressed: () => _play(
              index: index,
              resume: watched ? history : null,
            ),
          );
        },
      ),
    ];
  }
}
