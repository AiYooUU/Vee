import 'package:flutter/foundation.dart';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/utils/db.dart';
import 'package:vee/core/spiders/spider.dart';
import 'package:vee/core/utils/spider_manager.dart';
import 'package:vee/features/search/models/result_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'result_provider.g.dart';

@riverpod
class ResultNotifier extends _$ResultNotifier {
  bool _isImageMode = false;
  bool _isDisposed = false;
  bool _loadingMore = false;
  int _searchTicket = 0;
  SpiderCancelToken? _searchCancel;
  String _content = '';
  final List<_SearchCursor> _cursors = [];
  final Set<String> _seen = {};

  @override
  ResultState build() {
    ref.onDispose(() {
      _isDisposed = true;
      _searchCancel?.cancel();
    });

    _loadSettings();
    return ResultState(isImageMode: _isImageMode);
  }

  /// 加载设置
  void _loadSettings() {
    _isImageMode = DB().get<bool>(CacheKeys.useImageResult) ?? false;
  }

  /// 初始化
  /// [sites] 站源列表
  /// [content] 搜索内容
  Future<void> onInitialization(List<Site> sites, String content) async {
    if (_isDisposed) return;

    // TV 点联想会先 ref.read 再 await；此时页面还没 watch，autoDispose 会拆掉本次搜索。
    final link = ref.keepAlive();
    final ticket = ++_searchTicket;
    try {
      _searchCancel?.cancel();
      _searchCancel = SpiderCancelToken();
      _loadingMore = false;
      _content = content;
      _seen.clear();
      _cursors
        ..clear()
        ..addAll([for (final site in sites) _SearchCursor(site)]);
      state = state.copyWith(isLoading: true, resultList: const []);

      await Future.wait(
        _cursors.map(
          (cursor) =>
              _fill(cursor, page: 1, ticket: ticket, cancel: _searchCancel),
        ),
      );

      if (_isDisposed || ticket != _searchTicket) return;
      state = state.copyWith(isLoading: false);
    } finally {
      link.close();
    }
  }

  /// 滑到底时，每个还有下一页的站源再取一页。谁先返回谁先接在列表后面。
  Future<void> loadMore() async {
    if (_isDisposed || _loadingMore || state.isLoading) return;
    final ticket = _searchTicket;
    final pending = _cursors.where((cursor) => cursor.hasMore).toList();
    if (pending.isEmpty) return;

    _loadingMore = true;
    state = state.copyWith(isLoading: true);
    try {
      await Future.wait(
        pending.map(
          (cursor) => _fill(cursor, page: cursor.nextPage, ticket: ticket, cancel: _searchCancel),
        ),
      );
    } finally {
      if (!_isDisposed && ticket == _searchTicket) {
        state = state.copyWith(isLoading: false);
      }
      if (ticket == _searchTicket) _loadingMore = false;
    }
  }

  Future<void> _fill(
    _SearchCursor cursor, {
    required int page,
    required int ticket,
    SpiderCancelToken? cancel,
  }) async {
    SearchSlice slice;
    try {
      slice = await _searchSlice(
        cursor.site,
        _content,
        page: page,
        pageUrl: page <= 1 ? null : cursor.nextUrl,
        cancel: cancel,
      );
    } on SpiderCancelled {
      return;
    } catch (e, st) {
      debugPrint('[search] ${cursor.site.key} p$page failed: $e\n$st');
      slice = SearchSlice.empty;
    }
    if (_isDisposed || ticket != _searchTicket) return;
    slice = _withoutUnrelated(cursor.site, slice);

    cursor.hasMore = slice.hasMore;
    cursor.nextUrl = slice.nextUrl;
    cursor.nextPage = page + 1;
    if (slice.videos.isEmpty) return;

    final fresh = <SearchItem>[];
    for (final video in slice.videos) {
      final key =
          '${cursor.site.key}|${video.vodId}|${video.vodPlayUrl ?? ''}|${video.vodName ?? ''}';
      if (!_seen.add(key)) continue;
      fresh.add(SearchItem(site: cursor.site, video: video));
    }
    if (fresh.isEmpty) return;
    state = state.copyWith(resultList: [...state.resultList, ...fresh]);
  }

  Future<SearchSlice> _searchSlice(
    Site site,
    String content, {
    required int page,
    String? pageUrl,
    SpiderCancelToken? cancel,
  }) async {
    final spider = instance(site.spider, site);
    if (spider == null) {
      throw StateError('no local spider for ${site.key}/${site.spider}');
    }
    return spider.searchPage(
      content,
      page: page,
      pageUrl: pageUrl,
      cancel: cancel,
    );
  }

  /// 切换显示模式
  void toggleDisplayMode() {
    state = state.copyWith(isImageMode: !state.isImageMode);
  }

  /// avhub 的搜索页会把推荐/热门和结果用同一套卡片吐出来，标题对不上关键词的丢掉。
  SearchSlice _withoutUnrelated(Site site, SearchSlice slice) {
    final id = '${site.key} ${site.name}'.toLowerCase().replaceAll(
      RegExp(r'[\s\-_]+'),
      '',
    );
    if (!id.contains('avhub')) return slice;
    final needle = _searchNeedle(_content);
    if (needle.isEmpty || slice.videos.isEmpty) return slice;
    final kept = [
      for (final video in slice.videos)
        if (_searchNeedle(video.vodName ?? '').contains(needle)) video,
    ];
    if (kept.length == slice.videos.length) return slice;
    return SearchSlice(
      videos: kept,
      hasMore: kept.isNotEmpty && slice.hasMore,
      nextUrl: kept.isEmpty ? null : slice.nextUrl,
    );
  }

  static String _searchNeedle(String raw) =>
      raw.toLowerCase().replaceAll(RegExp(r'[\s\-_·.。,，、/]+'), '');
}

class _SearchCursor {
  _SearchCursor(this.site);

  final Site site;
  bool hasMore = false;
  String? nextUrl;
  int nextPage = 2;
}
