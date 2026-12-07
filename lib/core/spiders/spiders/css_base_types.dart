part of 'css_base.dart';

enum CssListStatus { ok, empty, invalidSelector }

class CssListParse {
  const CssListParse.ok(this.videos)
    : status = CssListStatus.ok,
      selector = null;
  const CssListParse.empty()
    : status = CssListStatus.empty,
      videos = const [],
      selector = null;
  const CssListParse.invalid(this.selector)
    : status = CssListStatus.invalidSelector,
      videos = const [];

  final CssListStatus status;
  final List<Video> videos;
  final String? selector;
}

class _CachedClickMedia {
  _CachedClickMedia(this.future) : _at = DateTime.now();

  final Future<String> future;
  final DateTime _at;

  bool get expired =>
      DateTime.now().difference(_at) > const Duration(minutes: 5);
}

class _ClickToken {
  const _ClickToken({
    required this.base,
    required this.categoryId,
    required this.page,
    required this.key,
    this.episode,
    this.keyword,
  });

  final String base;
  final String categoryId;
  final String page;
  final String key;

  /// 分集号，例如 `5`（对应页面 `data-episode-number` / `第5集`）。
  final String? episode;

  /// 站内搜索关键词；有值时播放前先重新搜索再点卡片。
  final String? keyword;
}