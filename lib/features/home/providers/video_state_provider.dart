import 'dart:async';

import 'package:vee/core/models/category.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/spiders/spider.dart';
import 'package:vee/core/utils/media_enrichment.dart';
import 'package:vee/core/utils/spider_manager.dart';
import 'package:vee/features/home/models/video_state.dart';
import 'package:vee/features/home/providers/category_state_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'video_state_provider.g.dart';

@riverpod
class VideoStateNotifier extends _$VideoStateNotifier {
  /// 每次切站源/分类/刷新 +1；慢请求晚到时代次不符直接丢弃，避免覆盖当前分类。
  int _generation = 0;
  bool _loadingMore = false;
  SpiderCancelToken? _listCancel;
  SpiderCancelToken? _scoreCancel;

  @override
  VideoState build() {
    return const VideoState();
  }

  /// 切站时立刻清掉旧封面，等分类就绪后再进入封面骨架（由 [loadVideosByCategory]）。
  void prepareForSiteSwitch(Site site) {
    _generation++;
    _loadingMore = false;
    _listCancel?.cancel();
    _listCancel = null;
    _scoreCancel?.cancel();
    _scoreCancel = null;
    state = VideoState(
      isLoading: false,
      videos: const [],
      currentSite: site,
    );
  }

  /// 根据分类加载视频列表
  Future<void> loadVideosByCategory({bool isLoadMore = false}) async {
    final categoryState = ref.read(categoryStateProvider);
    final selectedCategory = categoryState.selected;
    final currentSite = categoryState.currentSite;

    if (selectedCategory == null || currentSite == null) return;

    if (isLoadMore) {
      if (_loadingMore) return;
      _loadingMore = true;
    } else {
      _generation++;
      _loadingMore = false;
      _listCancel?.cancel();
      _listCancel = SpiderCancelToken();
      _scoreCancel?.cancel();
      _scoreCancel = SpiderCancelToken();
    }
    final generation = _generation;
    final cancel = _listCancel;
    if (!isLoadMore) {
      state = VideoState(
        isLoading: true,
        currentSite: currentSite,
        currentCategory: selectedCategory,
      );
    }

    final currentPage = isLoadMore ? state.currentPage + 1 : 1;

    try {
      await _load(
        generation: generation,
        isLoadMore: isLoadMore,
        selectedCategory: selectedCategory,
        currentSite: currentSite,
        currentPage: currentPage,
        cancel: cancel,
      );
    } finally {
      if (isLoadMore && generation == _generation) _loadingMore = false;
    }
  }

  Future<void> _load({
    required int generation,
    required bool isLoadMore,
    required Category selectedCategory,
    required Site currentSite,
    required int currentPage,
    SpiderCancelToken? cancel,
  }) async {
    bool stale() => generation != _generation;

    try {
      final spider = instance(currentSite.spider, currentSite);
      if (spider == null) {
        throw StateError(
          'no local spider for ${currentSite.key}/${currentSite.spider}',
        );
      }

      final videos = await spider.getVideosByCategory(
        category: selectedCategory,
        page: '$currentPage',
        cancel: cancel,
      );
      if (stale()) return;

      final updatedVideos = isLoadMore ? [...state.videos, ...videos] : videos;

      state = VideoState(
        isLoading: false,
        canLoadMore: videos.isNotEmpty,
        videos: updatedVideos,
        currentSite: currentSite,
        currentCategory: selectedCategory,
        currentPage: currentPage,
      );

      // 列表先出，评分后台补；进播放页可直接复用 Video.scores。
      unawaited(
        _enrichScores(
          generation: generation,
          pageVideos: videos,
          pageStart: isLoadMore ? state.videos.length - videos.length : 0,
          cancel: _scoreCancel,
        ),
      );
    } on SpiderCancelled {
      return;
    } catch (e) {
      if (stale()) return;
      // 翻页失败时保留已有列表，避免「封面刚出来就变成资源获取失败」
      if (isLoadMore && state.videos.isNotEmpty) {
        state = state.copyWith(isLoading: false, canLoadMore: false);
        return;
      }
      state = VideoState(
        isLoading: false,
        error: e.toString(),
        currentSite: currentSite,
        currentCategory: selectedCategory,
      );
    }
  }

  /// 加载更多
  Future<void> loadMore() async {
    if (!state.canLoadMore || state.isLoading || _loadingMore) return;
    await loadVideosByCategory(isLoadMore: true);
  }

  Future<void> _enrichScores({
    required int generation,
    required List<Video> pageVideos,
    required int pageStart,
    SpiderCancelToken? cancel,
  }) async {
    if (pageVideos.isEmpty) return;
    try {
      await MediaEnrichment.fillAll(
        pageVideos,
        cancel: cancel,
        onProgress: (offset, video) {
          if (generation != _generation) return;
          final index = pageStart + offset;
          final current = state.videos;
          if (index < 0 || index >= current.length) return;
          if (current[index].vodId != video.vodId &&
              current[index].vodName != video.vodName) {
            return;
          }
          final next = List<Video>.from(current);
          next[index] = video;
          state = state.copyWith(videos: next);
        },
      );
    } on SpiderCancelled {
      return;
    } catch (_) {
      // 评分失败不影响列表
    }
  }
}
