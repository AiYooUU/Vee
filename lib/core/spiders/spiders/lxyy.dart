import 'dart:convert';

import 'package:vee/core/models/category.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/spiders/spider.dart';
import 'package:vee/core/utils/site_domain_resolver.dart';
import 'package:vee/core/utils/upstream_fetch.dart';
import 'package:vee/core/utils/vee.dart';

/// 洛雪TV（tv.lxyy.club）：JSON API 站源。
///
/// - 首页/分类：`/api/proxy.php?action=home`（当前几乎全是官采 `qilin`）
/// - 搜索：`/api/proxy.php?action=search`
/// - 详情：`/api/proxy.php?action=detail&source=&id=`
///
/// 官采详情常是腾讯/优酷等平台页，没有直链。提取时若当前源没有 `.m3u8`，
/// 会按片名再搜其它采集站，把能直播的线路拼出来。
class Lxyy extends ISpider {
  Lxyy(this.site);

  final Site site;

  /// `lxyy://source/id?name=标题`
  static const _tokenPrefix = 'lxyy://';

  static String _trimSlash(String raw) {
    var s = raw.trim();
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }

  Future<String> _liveBase() async {
    final live = await SiteDomainResolver.resolve(site);
    if (live.isNotEmpty) return _trimSlash(live);
    return _trimSlash(Vee.decodeSiteUrl(site.api));
  }

  @override
  Future<List<Video>> getVideosByCategory({
    Category? category,
    String? page,
    SpiderCancelToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    final pg = int.tryParse(page ?? '1') ?? 1;
    // home 接口没有翻页，第 2 页起直接空，避免重复。
    if (pg > 1) return [];

    final base = await _liveBase();
    final data = await _getJson(
      '$base/api/proxy.php?action=home',
      base: base,
      cancel: cancel,
    );
    if (data == null) return [];
    final categories = data['categories'];
    if (categories is! Map) return [];

    final id = (category?.id ?? '/').trim();
    final out = <Video>[];
    if (id.isEmpty || id == '/') {
      for (final entry in categories.entries) {
        final rows = entry.value;
        if (rows is! List) continue;
        for (final row in rows) {
          if (row is! Map) continue;
          final video = _videoFromCollect(
            row,
            fallbackType: entry.key.toString(),
          );
          if (video != null) out.add(video);
        }
      }
      return out;
    }

    final rows = categories[id];
    if (rows is! List) return [];
    for (final row in rows) {
      if (row is! Map) continue;
      final video = _videoFromCollect(row, fallbackType: id);
      if (video != null) out.add(video);
    }
    return out;
  }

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
    final keyword = content?.trim() ?? '';
    if (keyword.isEmpty || page < 1) return SearchSlice.empty;
    cancel?.throwIfCancelled();

    final base = await _liveBase();
    final data = await _getJson(
      '$base/api/proxy.php?action=search'
      '&wd=${Uri.encodeQueryComponent(keyword)}'
      '&page=$page',
      base: base,
      cancel: cancel,
    );
    if (data == null) return SearchSlice.empty;
    final results = data['results'];
    if (results is! List) return SearchSlice.empty;

    final videos = <Video>[];
    for (final row in results) {
      if (row is! Map) continue;
      final video = _videoFromCollect(row);
      if (video != null) videos.add(video);
    }
    return SearchSlice(videos: videos, hasMore: videos.isNotEmpty);
  }

  Video? _videoFromCollect(Map row, {String fallbackType = ''}) {
    final source = (row['source'] ?? '').toString().trim();
    final id = (row['id'] ?? '').toString().trim();
    if (source.isEmpty || id.isEmpty) return null;
    final name = (row['name'] ?? '').toString().trim();
    if (name.isEmpty) return null;
    final sourceName = (row['source_name'] ?? source).toString().trim();
    final pic = (row['pic'] ?? '').toString().trim();
    final year = (row['year'] ?? '').toString().trim();
    final remarks = (row['remarks'] ?? '').toString().trim();
    final type = (row['type'] ?? fallbackType).toString().trim();
    final numericId = int.tryParse(id) ?? id.hashCode & 0x7fffffff;

    return Video(
      vodId: numericId,
      vodName: name,
      vodPic: pic,
      vodYear: year.isEmpty ? null : year,
      vodRemarks: remarks.isEmpty ? sourceName : '$sourceName · $remarks',
      typeName: type.isEmpty ? null : type,
      vodPlayUrl: _tokenFor(source: source, id: id, name: name),
      vodActor: (row['actor'] ?? '不详').toString(),
      vodDirector: (row['director'] ?? '不详').toString(),
      vodArea: (row['area'] ?? '不详').toString(),
      vodLang: (row['lang'] ?? '不详').toString(),
      vodContent: (row['content'] ?? '').toString(),
      vodVendor: sourceName,
      vodDownUrl: '',
    );
  }

  static String _tokenFor({
    required String source,
    required String id,
    required String name,
  }) {
    return '$_tokenPrefix$source/$id?name=${Uri.encodeQueryComponent(name)}';
  }

  @override
  Future<String> extractPlayUrlFromDetailPage(
    String url, {
    SpiderCancelToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    final token = _parseToken(url);
    if (token == null) return '';

    final base = await _liveBase();

    // 1) 当前 source/id 详情里若已有直链，直接用。
    final direct = await _groupsFromDetail(
      base,
      source: token.source,
      id: token.id,
      cancel: cancel,
    );
    if (direct.groups.isNotEmpty) {
      return _formatGroups(direct.groups);
    }

    // 2) 官采等源只有平台页：按片名跨采集站再搜，拼出 m3u8 线路。
    final title = token.name.isNotEmpty
        ? token.name
        : (direct.title ?? '');
    if (title.isEmpty) return '';

    final fallback = await _groupsFromTitleSearch(
      base,
      title: title,
      skipSource: token.source,
      skipId: token.id,
      cancel: cancel,
    );
    return _formatGroups(fallback);
  }

  Future<({Map<String, List<String>> groups, String? title})> _groupsFromDetail(
    String base, {
    required String source,
    required String id,
    SpiderCancelToken? cancel,
  }) async {
    final data = await _getJson(
      '$base/api/proxy.php?action=detail'
      '&source=${Uri.encodeQueryComponent(source)}'
      '&id=${Uri.encodeQueryComponent(id)}',
      base: base,
      cancel: cancel,
    );
    if (data == null || data['success'] != true) {
      return (groups: <String, List<String>>{}, title: null);
    }
    final details = data['details'];
    if (details is! List || details.isEmpty) {
      return (groups: <String, List<String>>{}, title: null);
    }
    final detail = details.first;
    if (detail is! Map) {
      return (groups: <String, List<String>>{}, title: null);
    }

    final title = (detail['name'] ?? '').toString().trim();
    final sourceName =
        (detail['source_name'] ?? detail['source'] ?? source).toString().trim();
    final groups = <String, List<String>>{};

    final episodes = detail['episodes'];
    if (episodes is List) {
      for (final group in episodes) {
        if (group is! Map) continue;
        final groupName = (group['group'] ?? sourceName).toString().trim();
        final eps = group['episodes'];
        if (eps is! List) continue;
        final urls = <String>[];
        for (final ep in eps) {
          if (ep is! Map) continue;
          final u = (ep['url'] ?? '').toString().trim();
          if (_isDirectMedia(u)) urls.add(u);
        }
        if (urls.isEmpty) continue;
        final key = groupName.isEmpty ? sourceName : groupName;
        groups.putIfAbsent(key, () => <String>[]).addAll(urls);
      }
    }

    if (groups.isEmpty) {
      final playUrl = (detail['play_url'] ?? '').toString();
      final urls = _directFromCmsPlayUrl(playUrl);
      if (urls.isNotEmpty) {
        groups[sourceName.isEmpty ? source : sourceName] = urls;
      }
    }

    return (
      groups: groups,
      title: title.isEmpty ? null : title,
    );
  }

  Future<Map<String, List<String>>> _groupsFromTitleSearch(
    String base, {
    required String title,
    required String skipSource,
    required String skipId,
    SpiderCancelToken? cancel,
  }) async {
    final data = await _getJson(
      '$base/api/proxy.php?action=search'
      '&wd=${Uri.encodeQueryComponent(_cleanTitle(title))}'
      '&page=1',
      base: base,
      cancel: cancel,
    );
    if (data == null) return {};
    final results = data['results'];
    if (results is! List) return {};

    final candidates = <({String source, String id, String sourceName})>[];
    for (final row in results) {
      if (row is! Map) continue;
      final name = (row['name'] ?? '').toString().trim();
      if (!_titleMatches(title, name)) continue;
      final source = (row['source'] ?? '').toString().trim();
      final id = (row['id'] ?? '').toString().trim();
      if (source.isEmpty || id.isEmpty) continue;
      if (source == skipSource && id == skipId) continue;
      final sourceName =
          (row['source_name'] ?? source).toString().trim();
      candidates.add((source: source, id: id, sourceName: sourceName));
    }

    // 每个采集站最多跟一条最贴近的结果，避免同名衍生剧刷屏。
    final seenSource = <String>{};
    final groups = <String, List<String>>{};
    for (final c in candidates) {
      if (!seenSource.add(c.source)) continue;
      cancel?.throwIfCancelled();
      final detail = await _groupsFromDetail(
        base,
        source: c.source,
        id: c.id,
        cancel: cancel,
      );
      if (detail.groups.isEmpty) continue;
      for (final entry in detail.groups.entries) {
        final label = entry.key.isEmpty ? c.sourceName : entry.key;
        // 多源同线路名时加上站名区分
        final key = groups.containsKey(label) && label != c.sourceName
            ? '${c.sourceName}·$label'
            : label;
        groups.putIfAbsent(key, () => <String>[]).addAll(entry.value);
      }
      // 有几条可播线路就够用了，不必把所有站都打一遍。
      if (groups.length >= 4) break;
    }
    return groups;
  }

  static String _formatGroups(Map<String, List<String>> groups) {
    return groups.entries
        .map((e) => e.value.map((u) => '${e.key}#$u').join(r'$$$'))
        .where((s) => s.isNotEmpty)
        .join('|||');
  }

  static ({String source, String id, String name})? _parseToken(String raw) {
    final value = raw.trim();
    if (!value.startsWith(_tokenPrefix)) return null;
    final body = value.substring(_tokenPrefix.length);
    final uri = Uri.tryParse('https://x/$body');
    if (uri == null) return null;
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (segments.length < 2) return null;
    final source = segments.first;
    final id = segments.sublist(1).join('/');
    if (source.isEmpty || id.isEmpty) return null;
    final name = uri.queryParameters['name']?.trim() ?? '';
    return (source: source, id: id, name: name);
  }

  static String _cleanTitle(String raw) {
    return raw
        .replaceAll(RegExp(r'[（(]\d{4}[）)]\s*$'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static bool _titleMatches(String wanted, String candidate) {
    final a = _cleanTitle(wanted).toLowerCase();
    final b = _cleanTitle(candidate).toLowerCase();
    if (a.isEmpty || b.isEmpty) return false;
    return a == b || a.contains(b) || b.contains(a);
  }

  static bool _isDirectMedia(String url) {
    final lower = url.toLowerCase();
    return lower.contains('.m3u8') ||
        lower.contains('.mp4') ||
        lower.contains('.flv') ||
        lower.contains('.mkv');
  }

  static List<String> _directFromCmsPlayUrl(String playUrl) {
    if (playUrl.isEmpty) return const [];
    final out = <String>[];
    for (final group in playUrl.split(r'$$$')) {
      for (final ep in group.split('#')) {
        final dollar = ep.indexOf(r'$');
        final url = dollar >= 0 ? ep.substring(dollar + 1).trim() : ep.trim();
        if (_isDirectMedia(url)) out.add(url);
      }
    }
    return out;
  }

  Future<Map<String, dynamic>?> _getJson(
    String url, {
    required String base,
    SpiderCancelToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    final fetched = await UpstreamFetch.get(
      url,
      allowProxy: site.allowProxy,
      proxyNoticeKey: site.key,
      headers: {
        'user-agent': Vee.getRandomUA(),
        'accept': 'application/json,text/plain,*/*',
        'referer': '$base/',
      },
    );
    cancel?.throwIfCancelled();
    if (fetched == null ||
        fetched.statusCode < 200 ||
        fetched.statusCode >= 400) {
      return null;
    }
    try {
      final decoded = jsonDecode(fetched.text);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  @override
  Future<String> getPlayableUrlFromPage(
    String url, {
    SpiderCancelToken? cancel,
  }) async {
    if (_isDirectMedia(url)) return url;
    return '';
  }
}
