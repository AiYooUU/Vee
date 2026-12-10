import 'dart:convert';
import 'package:vee/core/models/category.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/spiders/spider.dart';
import 'package:vee/core/utils/upstream_fetch.dart';
import 'package:vee/core/utils/vee.dart';

class Cms extends ISpider {
  final Site site;

  Cms(this.site);

  /// 从 `?ac=list` 的 `class` 构建分类树。
  ///
  /// `type_pid == 0` 为一级；有子项时只作展开标题，叶子（含无子一级）可点选拉片。
  Future<List<Category>> fetchCategories() async {
    final primary = Vee.decodeSiteUrl(site.api);
    final spare = Vee.decodeSiteUrl(site.spare);
    var data = await _loadJson(primary, '?ac=list');
    if (data == null && spare.isNotEmpty && spare != primary) {
      data = await _loadJson(spare, '?ac=list');
    }
    if (data == null) {
      throw StateError('CMS category request failed');
    }
    return buildCategoriesFromClass(data['class']);
  }

  /// 将苹果 CMS `class` 数组转成带「首页」的分类树（便于单测）。
  static List<Category> buildCategoriesFromClass(Object? raw) {
    if (raw is! List) {
      return const [Category(id: '/', name: '首页')];
    }

    final rows = <Map<String, dynamic>>[
      for (final e in raw)
        if (e is Map) Map<String, dynamic>.from(e),
    ];

    final childrenByPid = <String, List<Category>>{};
    for (final row in rows) {
      final pid = '${row['type_pid'] ?? 0}';
      if (pid == '0') continue;
      final id = '${row['type_id'] ?? ''}';
      final name = '${row['type_name'] ?? ''}'.trim();
      if (id.isEmpty || name.isEmpty) continue;
      childrenByPid.putIfAbsent(pid, () => []).add(Category(id: id, name: name));
    }

    final roots = <Category>[];
    for (final row in rows) {
      final pid = '${row['type_pid'] ?? 0}';
      if (pid != '0') continue;
      final id = '${row['type_id'] ?? ''}';
      final name = '${row['type_name'] ?? ''}'.trim();
      if (id.isEmpty || name.isEmpty) continue;
      roots.add(
        Category(
          id: id,
          name: name,
          children: List<Category>.unmodifiable(childrenByPid[id] ?? const []),
        ),
      );
    }

    return [
      const Category(id: '/', name: '首页'),
      ...roots,
    ];
  }

  /// 根据视频分类获取视频列表
  /// 分类：[category]
  /// 页码：[page]
  @override
  Future<List<Video>> getVideosByCategory({
    Category? category,
    String? page,
    SpiderCancelToken? cancel,
  }) async {
    try {
      final requestUrl =
          "?ac=detail${category?.id == "/" ? "&pg=${page ?? 1}" : "&t=${category?.id}&pg=${page ?? 1}"}";
      final primary = Vee.decodeSiteUrl(site.api);
      final spare = Vee.decodeSiteUrl(site.spare);
      var data = await _loadJson(primary, requestUrl);
      if (data == null && spare.isNotEmpty && spare != primary) {
        data = await _loadJson(spare, requestUrl);
      }
      if (data == null) {
        throw StateError('CMS request failed');
      }
      final videos = Videos.fromJsonWithKey(data, 'list');
      if (videos.code != null && videos.code! < 0) {
        throw StateError(videos.msg ?? 'CMS returned an error');
      }
      return videos.list;
    } catch (_) {
      rethrow;
    }
  }

  /// 根据名称搜索获取视频列表。只返回第一页。
  /// 名称：[content]
  @override
  Future<List<Video>> searchVideosByContent(String? content) async {
    return (await searchPage(content)).videos;
  }

  @override
  Future<SearchSlice> searchPage(
    String? content, {
    int page = 1,
    String? pageUrl,
    SpiderCancelToken? cancel,
  }) async {
    if (content == null || content.isEmpty || page < 1) {
      return SearchSlice.empty;
    }
    final primary = Vee.decodeSiteUrl(site.api);
    final spare = Vee.decodeSiteUrl(site.spare);
    final path = page <= 1
        ? '?ac=detail&wd=$content'
        : '?ac=detail&wd=$content&pg=$page';

    SearchSlice? slice;
    Object? error;
    try {
      slice = await _cmsSearchSlice(primary, path, page, content);
    } catch (e) {
      error = e;
    }
    if (slice != null) return slice;
    if (spare.isEmpty || spare == primary) {
      if (error != null) throw error;
      return SearchSlice.empty;
    }
    return _cmsSearchSlice(spare, path, page, content);
  }

  /// 部分 CMS 的 `wd` 会匹配简介/演员；搜索列表只保留片名含关键字的条目。
  static List<Video> filterSearchByName(List<Video> videos, String keyword) {
    final needle = keyword.trim().toLowerCase();
    if (needle.isEmpty) return videos;
    return [
      for (final v in videos)
        if ((v.vodName ?? '').toLowerCase().contains(needle)) v,
    ];
  }

  Future<SearchSlice> _cmsSearchSlice(
    String base,
    String path,
    int page,
    String keyword,
  ) async {
    final data = await _cmsGet(base, path);
    if (data == null) throw StateError('CMS search request failed');
    final videos = Videos.fromJsonWithKey(data, 'list');
    if (videos.code != null && videos.code! < 0) {
      throw StateError(videos.msg ?? 'CMS search returned an error');
    }
    final pages = videos.pagecount ?? 1;
    final filtered = filterSearchByName(videos.list, keyword);
    return SearchSlice(
      videos: filtered,
      // 用服务端本页是否有数据判断翻页，避免片名过滤后空页截断后续命中
      hasMore: videos.list.isNotEmpty && page < pages,
    );
  }

  /// 每次按完整地址请求，避免并发搜索时改全局 baseUrl 互相覆盖。
  /// 流量下直连经常失败或被换成拦截页，配置了服务端时改由服务器把 JSON 取回来。
  Future<Map<String, dynamic>?> _cmsGet(String base, String path) =>
      _loadJson(base, path);

  Future<Map<String, dynamic>?> _loadJson(String base, String path) async {
    if (base.isEmpty) return null;
    final root = base.endsWith('/') ? base.substring(0, base.length - 1) : base;
    final url = path.startsWith('?') ? '$root$path' : '$root/$path';
    // 直连失败/被拦时改由服务器转发 JSON。
    final fetched = await _fetchCms(url, forceProxy: false);
    if (fetched == null) return null;
    final decoded = _finishCms(_decodeCms(fetched.text), root);
    if (decoded != null || fetched.viaProxy) return decoded;
    final forced = await _fetchCms(url, forceProxy: true);
    if (forced == null) return null;
    return _finishCms(_decodeCms(forced.text), root);
  }

  Map<String, dynamic>? _finishCms(Map<String, dynamic>? data, String apiRoot) {
    if (data == null || !site.coverReferer) return data;
    final origin = Uri.tryParse(apiRoot)?.origin ?? '';
    if (origin.isEmpty) return data;
    final list = data['list'];
    if (list is! List) return data;
    final referer = origin.endsWith('/') ? origin : '$origin/';
    for (final item in list) {
      if (item is! Map) continue;
      final raw = item['vod_pic'] ?? item['vodPic'];
      if (raw is! String || raw.isEmpty || raw.contains('#nm-ref:')) continue;
      final marked = '$raw#nm-ref:${Uri.encodeComponent(referer)}';
      if (item.containsKey('vod_pic')) {
        item['vod_pic'] = marked;
      } else {
        item['vodPic'] = marked;
      }
    }
    return data;
  }

  Future<UpstreamResponse?> _fetchCms(String url, {required bool forceProxy}) {
    return UpstreamFetch.get(
      url,
      allowProxy: true,
      forceProxy: forceProxy,
      proxyNoticeKey: site.key,
      headers: {
        'user-agent': Vee.getRandomUA(),
        'accept': 'application/json,text/plain,*/*',
      },
    );
  }

  Map<String, dynamic>? _decodeCms(Object? data) {
    final text = data is String ? data.trim() : null;
    final dynamic decoded;
    if (text != null) {
      if (text.isEmpty || (!text.startsWith('{') && !text.startsWith('['))) {
        return null;
      }
      try {
        decoded = jsonDecode(text);
      } catch (_) {
        return null;
      }
    } else {
      decoded = data;
    }
    if (decoded is! Map) return null;
    return Map<String, dynamic>.from(decoded);
  }

  @override
  Future<String> extractPlayUrlFromDetailPage(
    String url, {
    SpiderCancelToken? cancel,
  }) async => '';

  @override
  Future<String> getPlayableUrlFromPage(
    String url, {
    SpiderCancelToken? cancel,
  }) async => '';
}
