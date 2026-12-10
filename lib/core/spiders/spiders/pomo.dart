import 'dart:convert';

import 'package:html/parser.dart' as html_parser;
import 'package:vee/core/models/category.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/spiders/dom_selector.dart';
import 'package:vee/core/spiders/spider.dart';
import 'package:vee/core/utils/site_domain_resolver.dart';
import 'package:vee/core/utils/upstream_fetch.dart';
import 'package:vee/core/utils/vee.dart';

/// pomo.mom：emlog 列表页 + plyr_player 聚合播放接口。
///
/// 列表/搜索走 HTML；播放走 `/content/plugins/plyr_player/api.php`
///（`auto_search`），优先取 `.m3u8`。
class Pomo extends ISpider {
  Pomo(this.site);

  final Site site;

  static const _listItem = 'a.block.h-full.flex.flex-col';
  static const _titleSel = 'h3';
  static const _picSel = 'img';
  static const _ratingSel = '.tag .highlight';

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
    final base = await _liveBase();
    final pg = int.tryParse(page ?? '1') ?? 1;
    final id = (category?.id ?? '/').trim();
    final html = await _getText(
      _listUrl(base, id, pg),
      base: base,
      cancel: cancel,
    );
    if (html == null || html.isEmpty) return [];
    return _parseList(html, base);
  }

  String _listUrl(String base, String categoryId, int page) {
    if (categoryId.isEmpty || categoryId == '/') {
      return page <= 1 ? '$base/' : '$base/page/$page';
    }
    if (page <= 1) return '$base/$categoryId';
    return '$base/$categoryId/page/$page';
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
    final encoded = Uri.encodeQueryComponent(keyword);
    final url = page <= 1
        ? '$base/?keyword=$encoded'
        : '$base/page/$page?keyword=$encoded';
    final html = await _getText(url, base: base, cancel: cancel);
    if (html == null || html.isEmpty) return SearchSlice.empty;
    final videos = _parseList(html, base);
    return SearchSlice(videos: videos, hasMore: videos.isNotEmpty);
  }

  List<Video> _parseList(String html, String base) {
    final doc = html_parser.parse(html);
    final items = DomSelector.queryAll(doc, _listItem);
    final out = <Video>[];
    var index = 0;
    for (final item in items) {
      final href = (item.attributes['href'] ?? '').trim();
      if (href.isEmpty) continue;
      final play = _absoluteUrl(base, href);
      if (play.isEmpty) continue;
      final idMatch = RegExp(r'/(\d+)(?:[/?#]|$)').firstMatch(play);
      final vodId = int.tryParse(idMatch?.group(1) ?? '') ?? index;
      final titleEl = DomSelector.query(item, _titleSel);
      var title = (titleEl?.text ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
      if (title.isEmpty) {
        title = (DomSelector.query(item, _picSel)?.attributes['alt'] ?? '')
            .trim();
      }
      if (title.isEmpty) continue;
      final pic = _absoluteUrl(
        base,
        DomSelector.query(item, _picSel)?.attributes['src'] ?? '',
      );
      final rating = DomSelector.query(item, _ratingSel)?.text.trim() ?? '';
      out.add(
        Video(
          vodId: vodId,
          vodName: title,
          vodPic: pic,
          vodPlayUrl: play,
          vodScore: rating.isEmpty ? '0.0' : rating,
          vodActor: '不详',
          vodDirector: '不详',
          vodArea: '不详',
          vodLang: '不详',
          vodDownUrl: '',
        ),
      );
      index++;
    }
    return out;
  }

  @override
  Future<String> extractPlayUrlFromDetailPage(
    String url, {
    SpiderCancelToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    if (url.isEmpty) return '';

    final base = await _liveBase();
    final title = await _titleFromDetail(url, base: base, cancel: cancel);
    if (title.isEmpty) return '';

    final search = await _plyrJson(
      base,
      'type=auto_search&wd=${Uri.encodeQueryComponent(_cleanTitle(title))}',
      cancel: cancel,
    );
    if (search == null) return '';
    final data = search['data'];
    if (data is! Map) return '';

    final groups = <String, List<String>>{};
    for (final entry in data.entries) {
      final sourceName = entry.key.toString().trim();
      if (sourceName.isEmpty) continue;
      final rows = entry.value;
      if (rows is! List) continue;
      for (final row in rows) {
        if (row is! Map) continue;
        final name = (row['name'] ?? '').toString().trim();
        if (!_titleMatches(title, name)) continue;
        final urls = _m3u8FromCmsPlayUrl((row['play_url'] ?? '').toString());
        if (urls.isEmpty) continue;
        groups.putIfAbsent(sourceName, () => <String>[]).addAll(urls);
      }
    }

    if (groups.isEmpty) {
      for (final entry in data.entries) {
        final sourceName = entry.key.toString().trim();
        final rows = entry.value;
        if (rows is! List || rows.isEmpty) continue;
        final row = rows.first;
        if (row is! Map) continue;
        final urls = _m3u8FromCmsPlayUrl((row['play_url'] ?? '').toString());
        if (urls.isEmpty) continue;
        groups[sourceName] = urls;
      }
    }

    return groups.entries
        .map((e) => e.value.map((u) => '${e.key}#$u').join(r'$$$'))
        .where((s) => s.isNotEmpty)
        .join('|||');
  }

  Future<String> _titleFromDetail(
    String url, {
    required String base,
    SpiderCancelToken? cancel,
  }) async {
    final html = await _getText(url, base: base, cancel: cancel);
    if (html == null || html.isEmpty) return '';
    final doc = html_parser.parse(html);
    final h2 = DomSelector.query(doc, 'h2.x-dbjs-title')?.text.trim() ?? '';
    if (h2.isNotEmpty) return h2;
    final h1 = DomSelector.query(doc, 'h1')?.text.trim() ?? '';
    if (h1.isNotEmpty) return h1;
    return DomSelector.query(doc, 'meta[property="og:title"]')
            ?.attributes['content']
            ?.trim() ??
        '';
  }

  static String _cleanTitle(String raw) {
    return raw
        .replaceAll(RegExp(r'\(\d{4}\)\s*$'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static bool _titleMatches(String wanted, String candidate) {
    final a = _cleanTitle(wanted).toLowerCase();
    final b = _cleanTitle(candidate).toLowerCase();
    if (a.isEmpty || b.isEmpty) return false;
    return a.contains(b) || b.contains(a);
  }

  /// CMS `名$地址#名$地址$$$名$地址` → 只留 m3u8。
  static List<String> _m3u8FromCmsPlayUrl(String playUrl) {
    if (playUrl.isEmpty) return const [];
    final out = <String>[];
    for (final group in playUrl.split(r'$$$')) {
      for (final ep in group.split('#')) {
        final dollar = ep.indexOf(r'$');
        final url = dollar >= 0 ? ep.substring(dollar + 1).trim() : ep.trim();
        if (url.toLowerCase().contains('.m3u8')) out.add(url);
      }
    }
    return out;
  }

  Future<Map<String, dynamic>?> _plyrJson(
    String base,
    String query, {
    SpiderCancelToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    final text = await _getText(
      '$base/content/plugins/plyr_player/api.php?$query',
      base: base,
      cancel: cancel,
      accept: 'application/json,text/plain,*/*',
    );
    if (text == null || text.isEmpty) return null;
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  Future<String?> _getText(
    String url, {
    required String base,
    SpiderCancelToken? cancel,
    String accept =
        'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
  }) async {
    cancel?.throwIfCancelled();
    final fetched = await UpstreamFetch.get(
      url,
      allowProxy: site.allowProxy,
      proxyNoticeKey: site.key,
      headers: {
        'user-agent': Vee.getRandomUA(),
        'accept': accept,
        'referer': '$base/',
      },
    );
    cancel?.throwIfCancelled();
    if (fetched == null ||
        fetched.statusCode < 200 ||
        fetched.statusCode >= 400) {
      return null;
    }
    return fetched.text;
  }

  static String _absoluteUrl(String baseUrl, String raw) {
    final value = raw.trim();
    if (value.isEmpty ||
        value.startsWith('data:') ||
        value.startsWith('blob:')) {
      return '';
    }
    final base = Uri.tryParse(baseUrl.endsWith('/') ? baseUrl : '$baseUrl/');
    if (base == null) return value;
    return base.resolve(value).toString();
  }

  @override
  Future<String> getPlayableUrlFromPage(
    String url, {
    SpiderCancelToken? cancel,
  }) async {
    final lower = url.toLowerCase();
    if (lower.contains('.m3u8') || lower.contains('.mp4')) return url;
    return '';
  }
}
