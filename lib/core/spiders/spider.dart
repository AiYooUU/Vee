import 'package:vee/core/models/category.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee_core/vee_core.dart';

/// 离开页面或换一条请求时取消还在进行的抓取。
class SpiderCancelToken {
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() => _cancelled = true;

  void throwIfCancelled() {
    if (_cancelled) throw const SpiderCancelled();
  }
}

class SpiderCancelled implements Exception {
  const SpiderCancelled();

  @override
  String toString() => '已取消';
}

/// 选择器本身写错。和「这一页没有卡片」分开，避免首页被当成空列表。
class CssSelectorException implements Exception {
  const CssSelectorException(this.siteKey, this.selector);

  final String siteKey;
  final String selector;

  @override
  String toString() => '站源 $siteKey 的选择器无效：$selector';
}

/// 单站、单页的搜索结果。
class SearchSlice {
  const SearchSlice({required this.videos, this.hasMore = false, this.nextUrl});

  final List<Video> videos;
  final bool hasMore;

  /// 下一页的完整地址。编号翻页可以留空，调用方用页码再拼。
  final String? nextUrl;

  static const empty = SearchSlice(videos: <Video>[]);
}

class ISpider {
  /// 根据视频分类获取视频列表
  /// [category] 分类
  /// [page] 页码
  Future<List<Video>> getVideosByCategory({
    Category? category,
    String? page,
    SpiderCancelToken? cancel,
  }) async {
    return [];
  }

  /// 根据输入内容搜索视频
  /// [content] 输入内容
  Future<List<Video>> searchVideosByContent(String? content) async {
    return [];
  }

  /// 只取一页。默认实现只有第一页。
  Future<SearchSlice> searchPage(
    String? content, {
    int page = 1,
    String? pageUrl,
    SpiderCancelToken? cancel,
  }) async {
    if (page > 1) return SearchSlice.empty;
    final videos = await searchVideosByContent(content);
    return SearchSlice(videos: videos);
  }

  /// 从详情页提取播放线路字符串（可选）
  ///
  /// 返回格式与网络 API extract 一致：
  /// `线路名#url$$$线路名#url|||线路名#url`
  Future<String> extractPlayUrlFromDetailPage(
    String url, {
    SpiderCancelToken? cancel,
  }) async {
    return '';
  }

  /// 补详情页没有的简介、年份、演职员，以及豆瓣 / IMDb / 番茄等评分。
  ///
  /// 首页已补过 [Video.scores] 时直接复用，不再打远程。
  /// [kinds] 为空时取全部能拿到的评分。播放不依赖这次请求。
  Future<Video> completeDetail(
    Video video, {
    Set<ScoreKind>? kinds,
    SpiderCancelToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    if (video.scores?.primary != null && kinds == null) {
      return video;
    }
    final profile = await MediaScorebook.lookup(
      title: video.vodName ?? '',
      year: video.vodYear,
      kinds: kinds,
    );
    cancel?.throwIfCancelled();
    return video.mergeMedia(profile);
  }

  /// 从播放页提取真实可播地址（可选，如 iframe video.src / m3u8）
  Future<String> getPlayableUrlFromPage(
    String url, {
    SpiderCancelToken? cancel,
  }) async {
    return '';
  }
}
