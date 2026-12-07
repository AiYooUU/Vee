import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart' as dio;
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:pool/pool.dart';
import 'package:vee/core/models/category.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/models/css_config.dart';
import 'package:vee/core/spiders/dom_selector.dart';
import 'package:vee/core/spiders/mac_play_config.dart';
import 'package:vee/core/spiders/headless_browser_pool.dart';
import 'package:vee/core/spiders/site_browser_profile.dart';
import 'package:vee/core/spiders/spider.dart';
import 'package:vee/core/utils/encrypted_cover.dart';
import 'package:vee/core/utils/http.dart';
import 'package:vee/core/utils/site_domain_resolver.dart';
import 'package:vee/core/utils/site_portal.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/core/utils/upstream_fetch.dart';
import 'package:vee_core/vee_core.dart';

part 'css_base_types.dart';

/// 基于 [CssConfig] 的通用 Headless Web Spider（配置来自 sites.json）。
///
/// 列表 / 搜索 / 详情 / 封面逻辑仍在本类中（相互调用紧密）；
/// 共享结果类型见 [css_base_types.dart]。选择器默认是 CSS，以 `/` 或 `xpath:` 开头时按 XPath 解析。
class CssBase extends ISpider {
  CssBase(this.site, this.config);

  final Site site;
  final CssConfig config;
  final HeadlessBrowserPool pool = HeadlessBrowserPool.instance;

  SiteBrowserProfile get _profile =>
      SiteBrowserProfiles.instance.profileFor(site.key);

  static final Map<String, int> _categoryTickets = {};
  // --- list: category / clickCard listing ---
  @override
  Future<List<Video>> getVideosByCategory({
    Category? category,
    String? page,
    SpiderCancelToken? cancel,
  }) async {
    if (category == null || category.id.isEmpty) return [];
    cancel?.throwIfCancelled();
    final pageNum = page ?? '1';

    final ticket = (_categoryTickets[site.key] ?? 0) + 1;
    _categoryTickets[site.key] = ticket;
    Future<List<Video>> load() => withBaseUrls((baseUrl) async {
      cancel?.throwIfCancelled();
      if (_categoryTickets[site.key] != ticket) return <Video>[];
      if (config.playAction != 'clickCard') {
        final httpVideos = await _categoryByHttp(baseUrl, category, pageNum);
        if (httpVideos != null) {
          return attachDecryptedCovers(httpVideos, referer: baseUrl);
        }
      }
      if (_categoryTickets[site.key] != ticket) return <Video>[];
      return _withPage((controller, session) async {
        cancel?.throwIfCancelled();
        // 排队期间用户已切到别的分类：不再占用页面去加载过期内容
        if (_categoryTickets[site.key] != ticket) return <Video>[];
        final raw = await fetchCategoryPage(
          controller,
          session,
          baseUrl,
          category,
          pageNum,
        );
        return attachDecryptedCovers(raw, referer: baseUrl);
      }, cancel: cancel);
    });
    try {
      var videos = await load();
      // 冷启动 WebView 首次打开站点常超时；第一页空就再试一次（翻页到底的空页不重试）
      if (videos.isEmpty &&
          pageNum == '1' &&
          _categoryTickets[site.key] == ticket) {
        debugPrint('[css] category ${site.key}/${category.id} empty, retry');
        videos = await load();
      }
      debugPrint(
        '[css] category ${site.key}/${category.id} p$pageNum -> ${videos.length}',
      );
      return videos;
    } on CssSelectorException {
      rethrow;
    } on SpiderCancelled {
      rethrow;
    } catch (e, st) {
      debugPrint('[css] category failed ${site.key}: $e\n$st');
      return [];
    }
  }

  Future<List<Video>> fetchCategoryPage(
    InAppWebViewController controller,
    HeadlessPageSession session,
    String baseUrl,
    Category category,
    String pageNumStr,
  ) async {
    if (config.playAction == 'clickCard') {
      return fetchClickCardPage(
        controller,
        session,
        baseUrl,
        category,
        pageNumStr,
      );
    }
    if (config.categoryPageRepeatsFirst(
      baseUrl: baseUrl,
      category: category,
      page: pageNumStr,
    )) {
      return [];
    }
    final targetUrl = config.buildCategoryUrl(
      baseUrl: baseUrl,
      category: category,
      page: pageNumStr,
    );
    final listSel = config.effectiveListSelector(forSearch: false);
    final ok = await pool.navigateUntil(
      controller,
      session,
      targetUrl,
      listSel,
    );
    if (!ok) return [];
    return parseVideoList(
      controller,
      baseUrl,
      forSearch: false,
      categoryId: category.id,
      page: pageNumStr,
    );
  }

  Future<List<Video>> parseVideoList(
    InAppWebViewController controller,
    String baseUrl, {
    required bool forSearch,
    String categoryId = '',
    String page = '1',
    String keyword = '',
  }) async {
    final parsed = parseListHtml(
      await _documentHtml(
        controller,
        markVisible: config.playAction == 'clickCard',
        visibleSelector: config.effectiveListSelector(forSearch: forSearch),
      ),
      baseUrl: baseUrl,
      forSearch: forSearch,
      categoryId: categoryId,
      page: page,
      keyword: keyword,
      onlyMarkedVisible: config.playAction == 'clickCard',
    );
    if (parsed.status == CssListStatus.invalidSelector) {
      throw CssSelectorException(
        site.key,
        parsed.selector ?? config.effectiveListSelector(forSearch: forSearch),
      );
    }
    return parsed.videos;
  }

  Future<String> _documentHtml(
    InAppWebViewController controller, {
    bool markVisible = false,
    String visibleSelector = '',
  }) async {
    final mark = markVisible && visibleSelector.isNotEmpty
        ? '''
  try {
    ${DomSelector.jsAll(visibleSelector)}.forEach((el) => {
      if (el.getClientRects().length > 0) el.setAttribute('data-nm-visible', '1');
    });
  } catch (e) {}
'''
        : '';
    final raw = await controller.evaluateJavascript(
      source:
          '''
(() => {
  $mark
  return document.documentElement ? document.documentElement.outerHTML : '';
})()
''',
    );
    return jsString(raw);
  }

  /// 详情页线路。选择器无效时抛出 [CssSelectorException]，没有集数时返回空字符串。
  Future<List<Video>> fetchClickCardPage(
    InAppWebViewController controller,
    HeadlessPageSession session,
    String baseUrl,
    Category category,
    String pageNumStr,
  ) async {
    final home = _homeUrl(baseUrl);
    await pool.navigate(controller, session, home);
    final listSel = config.effectiveListSelector(forSearch: false);
    final ready = await pool.waitForSelector(
      controller,
      listSel,
      timeout: const Duration(seconds: 20),
    );
    if (!ready) return [];
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    await _selectClickCategory(controller, category.id);
    final pageNum = int.tryParse(pageNumStr) ?? 1;
    if (pageNum > 1 && !await _gotoClickPage(controller, pageNum)) return [];
    return parseVideoList(
      controller,
      baseUrl,
      forSearch: false,
      categoryId: category.id,
      page: pageNumStr,
    );
  }

  Future<bool> _openClickCard(
    InAppWebViewController controller,
    HeadlessPageSession session,
    _ClickToken token,
  ) async {
    final home = _homeUrl(token.base);
    await pool.navigate(controller, session, home);
    final listSel = config.effectiveListSelector(forSearch: false);
    final ready = await pool.waitForSelector(
      controller,
      listSel,
      timeout: const Duration(seconds: 20),
    );
    if (!ready) return false;
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (token.keyword != null && token.keyword!.isNotEmpty) {
      if (!await _runClickSearch(controller, token.keyword!)) return false;
    } else {
      await _selectClickCategory(controller, token.categoryId);
      final pageNum = int.tryParse(token.page) ?? 1;
      if (pageNum > 1 && !await _gotoClickPage(controller, pageNum)) {
        return false;
      }
    }
    if (!await _clickCard(controller, token.key)) return false;
    return _waitForText(
      controller,
      config.detailReady.isNotEmpty ? config.detailReady : '#detailTitle',
      const Duration(seconds: 10),
    );
  }

  /// 已在详情页：选集 → 点播放步骤 → 抓媒体地址。
  String _homeUrl(String baseUrl) {
    final home = config.homeUrl;
    final raw = (home == null || home.isEmpty) ? baseUrl : home;
    return raw.replaceAll('{base}', CssConfig.siteBase(baseUrl));
  }

  Future<void> _selectClickCategory(
    InAppWebViewController controller,
    String categoryId,
  ) async {
    if (categoryId.isEmpty || categoryId == '/' || categoryId == 'all') {
      return;
    }
    final tpl = config.categoryButton;
    if (tpl == null || tpl.isEmpty) return;
    final before = await _firstCardKey(controller);
    final clicked = await _clickSelector(
      controller,
      tpl.replaceAll('{id}', categoryId),
    );
    if (!clicked || before.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      return;
    }
    final deadline = DateTime.now().add(const Duration(seconds: 8));
    while (DateTime.now().isBefore(deadline)) {
      final now = await _firstCardKey(controller);
      if (now.isNotEmpty && now != before) return;
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
  }

  /// 点页码翻到 [pageNum]；页码按钮没显示出来时逐次点「下一页」。
  /// 每一步都等到第一张可见卡片变化，避免解析到旧页。
  Future<bool> _gotoClickPage(
    InAppWebViewController controller,
    int pageNum,
  ) async {
    var current = 1;
    while (current < pageNum) {
      final before = await _firstCardKey(controller);
      var clicked = await _clickLabeled(
        controller,
        config.pageButton,
        '$pageNum',
      );
      final target = clicked ? pageNum : current + 1;
      if (!clicked) {
        clicked = await _clickLabeled(controller, config.pageButton, '下一页');
      }
      if (!clicked) return false;
      if (!await _waitFirstCardChange(controller, before)) return false;
      current = target;
    }
    return true;
  }

  Future<bool> _waitFirstCardChange(
    InAppWebViewController controller,
    String before,
  ) async {
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      final now = await _firstCardKey(controller);
      if (now.isNotEmpty && now != before) return true;
    }
    return false;
  }

  Future<String> _firstCardKey(InAppWebViewController controller) async {
    final attr = _escapeJs(config.keyAttr ?? 'data-media-key');
    return jsString(
      await controller.evaluateJavascript(
        source:
            '''
(() => {
  const el = Array.from(document.querySelectorAll('[$attr]'))
    .find((n) => n.getClientRects().length > 0);
  return el ? (el.getAttribute('$attr') || '') : '';
})()
''',
      ),
    );
  }

  Future<bool> _clickCard(InAppWebViewController controller, String key) async {
    final attr = _escapeJs(config.keyAttr ?? 'data-media-key');
    final open = config.openTarget ?? '.card-title';
    final keyLit = jsonEncode(key);
    final deadline = DateTime.now().add(const Duration(seconds: 8));
    while (DateTime.now().isBefore(deadline)) {
      final clicked = jsString(
        await controller.evaluateJavascript(
          source:
              '''
(() => {
  const key = $keyLit;
  const cards = Array.from(document.querySelectorAll('[$attr]'));
  const card = cards.find((el) =>
    el.getAttribute('$attr') === key && el.getClientRects().length > 0);
  if (!card) return '0';
  const target = ${DomSelector.jsFirst(open, root: 'card')} || card;
  target.click();
  return '1';
})()
''',
        ),
      );
      if (clicked == '1') return true;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    return false;
  }

  Future<bool> _clickSelector(
    InAppWebViewController controller,
    String selector,
  ) async {
    if (selector.isEmpty) return false;
    final clicked = jsString(
      await controller.evaluateJavascript(
        source:
            '''
(() => {
  const nodes = ${DomSelector.jsAll(selector)};
  const el = nodes.find((n) => n.getClientRects().length > 0);
  if (!el) return '0';
  el.click();
  return '1';
})()
''',
      ),
    );
    return clicked == '1';
  }

  Future<bool> _clickLabeled(
    InAppWebViewController controller,
    String? selector,
    String label,
  ) async {
    if (selector == null || selector.isEmpty) return false;
    final labelLit = jsonEncode(label);
    final clicked = jsString(
      await controller.evaluateJavascript(
        source:
            '''
(() => {
  const label = $labelLit;
  const nodes = ${DomSelector.jsAll(selector)}
    .filter((n) => n.getClientRects().length > 0);
  const el = nodes.find((n) => (n.textContent || '').trim() === label);
  if (!el) return '0';
  el.click();
  return '1';
})()
''',
      ),
    );
    return clicked == '1';
  }

  Future<bool> _waitForText(
    InAppWebViewController controller,
    String selector,
    Duration timeout,
  ) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      final text = jsString(
        await controller.evaluateJavascript(
          source:
              '''
(() => {
  const el = ${DomSelector.jsFirst(selector)};
  return el ? (el.textContent || '').trim() : '';
})()
''',
        ),
      );
      if (text.isNotEmpty) return true;
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    return false;
  }

  String clickTokenUrl({
    required String baseUrl,
    required String categoryId,
    required String page,
    required String key,
    String? episode,
    String? keyword,
  }) {
    final origin = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final params = <String, String>{
      'nmkey': key,
      'nmcat': categoryId,
      'nmpage': page,
    };
    if (episode != null && episode.isNotEmpty) {
      params['nmep'] = episode;
    }
    if (keyword != null && keyword.isNotEmpty) {
      params['nmwd'] = keyword;
    }
    return Uri.parse(origin).replace(queryParameters: params).toString();
  }

  _ClickToken? _clickToken(String url) {
    if (config.playAction != 'clickCard') return null;
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    final key = uri.queryParameters['nmkey'];
    if (key == null || key.isEmpty) return null;
    return _ClickToken(
      base: uri.origin,
      categoryId: uri.queryParameters['nmcat'] ?? '/',
      page: uri.queryParameters['nmpage'] ?? '1',
      key: key,
      episode: uri.queryParameters['nmep'],
      keyword: uri.queryParameters['nmwd'],
    );
  }

  /// 站内搜索：点输入框解锁 → 填关键词 → 点提交。
  Future<List<Video>?> _categoryByHttp(
    String baseUrl,
    Category category,
    String pageNum,
  ) async {
    if (config.categoryPageRepeatsFirst(
      baseUrl: baseUrl,
      category: category,
      page: pageNum,
    )) {
      return const <Video>[];
    }
    final target = config.buildCategoryUrl(
      baseUrl: baseUrl,
      category: category,
      page: pageNum,
    );
    final page = await _loadListPage(target, baseUrl, forSearch: false);
    if (page == null) return null;
    final videos = _acceptedList(
      parseListHtml(
        page.html,
        baseUrl: baseUrl,
        forSearch: false,
        categoryId: category.id,
        page: pageNum,
      ),
    );
    if (videos == null) return null;
    debugPrint(
      '[css] http category ${site.key}/${category.id} -> ${videos.length}',
    );
    return videos;
  }

  List<Video>? _acceptedList(CssListParse parsed) {
    if (parsed.status == CssListStatus.invalidSelector) {
      throw CssSelectorException(site.key, parsed.selector ?? config.listItem);
    }
    if (parsed.status != CssListStatus.ok) return null;
    return parsed.videos;
  }

  /// 用站点配置里的 CSS 或 XPath 解析列表。选择器无效或页面里没有列表节点时返回 null。
  List<Video>? videosFromHtml(
    String html, {
    required String baseUrl,
    required bool forSearch,
    String categoryId = '',
    String page = '1',
    String keyword = '',
  }) {
    final parsed = parseListHtml(
      html,
      baseUrl: baseUrl,
      forSearch: forSearch,
      categoryId: categoryId,
      page: page,
      keyword: keyword,
    );
    if (parsed.status != CssListStatus.ok) return null;
    return parsed.videos;
  }

  List<Video> _videosFromMaps(
    List<Map<String, dynamic>> rawList, {
    required String baseUrl,
    required String categoryId,
    required String page,
    String keyword = '',
  }) {
    final result = <Video>[];
    var index = 0;
    for (final map in rawList) {
      final rawHref = (map['href'] ?? '').toString();
      final key = (map['key'] ?? '').toString();
      final href = rawHref.isNotEmpty
          ? rawHref
          : (key.isEmpty
                ? ''
                : clickTokenUrl(
                    baseUrl: baseUrl,
                    categoryId: categoryId,
                    page: page,
                    key: key,
                    keyword: keyword,
                  ));
      final play = pageUrl(baseUrl, href);
      if (play.isEmpty) continue;
      final idMatch = RegExp(r'\d+').firstMatch(href);
      final vodId = int.tryParse(idMatch?.group(0) ?? '') ?? index;
      final title = (map['title'] ?? '')
          .toString()
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();

      final year = (map['year'] ?? '').toString();
      result.add(
        withVideoDefaults(
          Video(
            vodId: vodId,
            vodName: title,
            vodPic: absoluteUrl(baseUrl, (map['pic'] ?? '').toString()),
            vodPlayUrl: play,
            vodScore: (map['rating'] ?? '').toString(),
            vodRemarks: (map['status'] ?? '').toString(),
            vodYear: year.isEmpty ? null : year,
            vodActor: '不详',
            vodDirector: '不详',
            vodArea: '不详',
            vodLang: '不详',
            vodDownUrl: '',
          ),
        ),
      );
      index++;
    }
    return result;
  }

  CssListParse parseListHtml(
    String html, {
    required String baseUrl,
    required bool forSearch,
    String categoryId = '',
    String page = '1',
    String keyword = '',
    bool onlyMarkedVisible = false,
  }) {
    final doc = html_parser.parse(html);
    final listSel = config.effectiveListSelector(forSearch: forSearch);
    List<Element> items;
    try {
      items = DomSelector.queryAll(doc, listSel);
    } catch (e) {
      debugPrint('[css] html selector ${site.key} $listSel: $e');
      return CssListParse.invalid(listSel);
    }
    if (items.isEmpty) return const CssListParse.empty();

    final linkSel = config.link ?? config.thumb;
    final maps = <Map<String, dynamic>>[];
    for (final item in items) {
      if (onlyMarkedVisible && item.attributes['data-nm-visible'] != '1') {
        continue;
      }
      final link =
          _pickElement(item, linkSel) ?? _pickElement(item, config.thumb);
      final key = config.keyAttr == null || config.keyAttr!.isEmpty
          ? ''
          : (item.attributes[config.keyAttr!] ?? '');
      if (link == null && key.isEmpty) continue;
      var title = config.titleSelector == null || config.titleSelector!.isEmpty
          ? ''
          : _textOf(_query(item, config.titleSelector!));
      if (title.isEmpty && link != null) {
        title = (link.attributes['title'] ?? '').trim();
      }
      if (title.isEmpty) {
        title = (_query(item, 'img')?.attributes['alt'] ?? '').trim();
      }
      title = _cleanTitle(title);
      final picEl = config.picSelector == null || config.picSelector!.isEmpty
          ? null
          : _query(item, config.picSelector!);
      var pic = _readPic(picEl);
      if (pic.isEmpty) pic = _readPic(link);
      if (pic.isEmpty) pic = _readPic(_query(item, 'img'));
      if (pic.isEmpty) pic = _picFromItemHtml(item.outerHtml);
      final rating = _readRating(item, link);
      final status = config.status == null || config.status!.isEmpty
          ? ''
          : _textOf(_query(item, config.status!));
      final year = config.yearSelector == null || config.yearSelector!.isEmpty
          ? ''
          : _textOf(_query(item, config.yearSelector!));
      maps.add({
        'href': link?.attributes['href'] ?? '',
        'key': key,
        'title': title,
        'pic': pic,
        'rating': rating.isEmpty ? '0.0' : rating,
        'status': status,
        'year': year,
      });
    }
    final videos = _videosFromMaps(
      maps,
      baseUrl: baseUrl,
      categoryId: categoryId,
      page: page,
      keyword: keyword,
    );
    if (videos.isEmpty) return const CssListParse.empty();
    return CssListParse.ok(videos);
  }

  // --- search: page search + searchApi ---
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

    try {
      final api = config.searchApi;
      if (api != null) return await _searchByApi(api, keyword, page, cancel);

      if (page > 1 && pageUrl != null && pageUrl.isNotEmpty) {
        final slice = await _sliceFromListUrl(
          pageUrl,
          _originOf(pageUrl),
          keyword,
          page,
        );
        return slice ?? SearchSlice.empty;
      }

      if (SitePortal.of(site) != null) {
        final live = await SiteDomainResolver.resolve(site);
        if (live.isNotEmpty) {
          final first = await _searchSliceAt(
            live,
            keyword,
            page: page,
            pageUrl: pageUrl,
            cancel: cancel,
          );
          if (first != null && first.videos.isNotEmpty) return first;
          final refreshed = await SiteDomainResolver.refresh(site);
          if (refreshed != null && refreshed.isNotEmpty && refreshed != live) {
            final retry = await _searchSliceAt(
              refreshed,
              keyword,
              page: page,
              pageUrl: pageUrl,
              cancel: cancel,
            );
            if (retry != null && retry.videos.isNotEmpty) return retry;
          }
          if (first != null) return first;
        }
      }

      final primary = Vee.decodeSiteUrl(site.api);
      final first = await _searchSliceAt(
        primary,
        keyword,
        page: page,
        pageUrl: pageUrl,
        cancel: cancel,
      );
      if (first != null && first.videos.isNotEmpty) return first;

      final spare = Vee.decodeSiteUrl(site.spare);
      if (spare.isEmpty || spare == primary) {
        return first ?? SearchSlice.empty;
      }
      final second = await _searchSliceAt(
        spare,
        keyword,
        page: page,
        pageUrl: pageUrl,
        cancel: cancel,
      );
      if (second != null && second.videos.isNotEmpty) return second;
      return second ?? first ?? SearchSlice.empty;
    } on CssSelectorException {
      rethrow;
    } on SpiderCancelled {
      rethrow;
    } catch (_) {
      return SearchSlice.empty;
    }
  }

  /// [CssConfig.searchApi]：当前域名 → 发布页刷新后的域名 → 备用域名。
  Future<SearchSlice> _searchByApi(
    SearchApiConfig api,
    String keyword,
    int page,
    SpiderCancelToken? cancel,
  ) async {
    if (page > config.searchMaxPages) return SearchSlice.empty;
    final hasPortal = SitePortal.of(site) != null;
    var first = hasPortal ? await SiteDomainResolver.resolve(site) : '';
    if (first.isEmpty) first = Vee.decodeSiteUrl(site.api);

    var slice = await _searchApiAt(api, first, keyword, page, cancel);
    if (slice != null) return slice;
    if (hasPortal) {
      final refreshed = await SiteDomainResolver.refresh(site);
      if (refreshed != null && refreshed.isNotEmpty && refreshed != first) {
        slice = await _searchApiAt(api, refreshed, keyword, page, cancel);
        if (slice != null) return slice;
      }
    }
    final spare = Vee.decodeSiteUrl(site.spare);
    if (spare.isNotEmpty && spare != first) {
      slice = await _searchApiAt(api, spare, keyword, page, cancel);
    }
    return slice ?? SearchSlice.empty;
  }

  /// 请求失败返回 null，调用方换域名重试；接口正常但没结果返回空切片。
  Future<SearchSlice?> _searchApiAt(
    SearchApiConfig api,
    String baseUrl,
    String keyword,
    int page,
    SpiderCancelToken? cancel,
  ) async {
    cancel?.throwIfCancelled();
    if (baseUrl.isEmpty) return null;
    final base = CssConfig.siteBase(baseUrl);
    String fill(String tpl) => tpl
        .replaceAll('{base}', base)
        .replaceAll('{wd}', keyword)
        .replaceAll('{page}', '$page');
    final url = api.url
        .replaceAll('{base}', base)
        .replaceAll('{wd}', Uri.encodeQueryComponent(keyword))
        .replaceAll('{page}', '$page');
    final body = <String, String>{
      for (final e in (api.body ?? const <String, String>{}).entries)
        e.key: fill(e.value),
    };
    final headers = <String, String>{
      'user-agent': _profile.userAgent,
      'accept': 'application/json, text/plain, */*',
      'referer': '$base/',
      'origin': base,
      'x-requested-with': 'XMLHttpRequest',
      for (final e in (api.headers ?? const <String, String>{}).entries)
        e.key.toLowerCase(): fill(e.value),
    };
    final isGet = api.method.toUpperCase() == 'GET';
    Object? data;
    String? contentType;
    if (!isGet) {
      switch (api.bodyType) {
        case 'multipart':
          data = dio.FormData.fromMap(body);
        case 'json':
          data = body;
          contentType = dio.Headers.jsonContentType;
        default:
          data = body;
          contentType = dio.Headers.formUrlEncodedContentType;
      }
    }

    final client = Http().createDio();
    dynamic decoded;
    try {
      final response = await client.request<String>(
        url,
        data: data,
        queryParameters: isGet && body.isNotEmpty ? body : null,
        options: dio.Options(
          method: isGet ? 'GET' : 'POST',
          headers: headers,
          contentType: contentType,
          responseType: dio.ResponseType.plain,
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 12),
        ),
      );
      if (response.statusCode != 200) return null;
      decoded = jsonDecode(response.data ?? '');
    } catch (e) {
      debugPrint('[css] search api ${site.key} $url: $e');
      return null;
    } finally {
      client.close();
    }
    cancel?.throwIfCancelled();

    final list = jsonPath(decoded, api.list);
    if (list is! List) return SearchSlice.empty;
    String read(Object? item, String? path) => path == null || path.isEmpty
        ? ''
        : (jsonPath(item, path)?.toString().trim() ?? '');

    final videos = <Video>[];
    for (final item in list) {
      if (item is! Map) continue;
      final id = read(item, api.id);
      if (id.isEmpty) continue;
      final title = read(item, api.title);
      final pic = read(item, api.pic);
      final year = _formatApiDate(read(item, api.year));
      final content = read(item, api.content);
      videos.add(
        withVideoDefaults(
          Video(
            vodId: int.tryParse(id) ?? id.hashCode,
            vodName: title.isEmpty ? '未知' : title,
            vodPic: pic.isEmpty ? '' : absoluteUrl(baseUrl, pic),
            vodYear: year.isEmpty ? null : year,
            vodContent: content.isEmpty ? title : content,
            vodPlayUrl: api.detailUrl
                .replaceAll('{base}', base)
                .replaceAll('{id}', id),
            vodActor: '不详',
            vodDirector: '不详',
            vodArea: '不详',
            vodLang: '不详',
            vodScore: '',
            vodDownUrl: '',
          ),
        ),
      );
    }
    if (videos.isEmpty) return SearchSlice.empty;

    final totalRaw = read(decoded, api.totalPages);
    final total = num.tryParse(totalRaw)?.toInt() ?? 1;
    final cap = total < config.searchMaxPages ? total : config.searchMaxPages;
    debugPrint('[css] search api ${site.key} p$page -> ${videos.length}');
    return SearchSlice(
      videos: attachDecryptedCovers(videos, referer: baseUrl),
      hasMore: page < cap,
    );
  }

  static String _formatApiDate(String raw) {
    if (raw.isEmpty) return '';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    final m = parsed.month.toString().padLeft(2, '0');
    final d = parsed.day.toString().padLeft(2, '0');
    return '${parsed.year}-$m-$d';
  }

  /// 按点号路径取 JSON 值，例如 `data.list`、`items.0.title`。
  Future<SearchSlice?> _searchSliceAt(
    String baseUrl,
    String keyword, {
    required int page,
    String? pageUrl,
    SpiderCancelToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    if (page > 1) {
      final url = (pageUrl != null && pageUrl.isNotEmpty)
          ? pageUrl
          : (_hasNumberedSearchPages
                ? _buildSearchPageUrl(baseUrl, keyword, page)
                : null);
      if (url == null || url.isEmpty) return SearchSlice.empty;
      return _sliceFromListUrl(url, baseUrl, keyword, page);
    }

    if (config.playAction != 'clickCard') {
      final http = await _searchFirstHttpSlice(baseUrl, keyword);
      if (http != null) return http;
    }

    final raw = await _withPage((controller, session) async {
      cancel?.throwIfCancelled();
      return fetchSearchPages(controller, session, baseUrl, keyword, 1);
    }, cancel: cancel);
    return SearchSlice(videos: attachDecryptedCovers(raw, referer: baseUrl));
  }

  Future<List<Video>> fetchSearchPages(
    InAppWebViewController controller,
    HeadlessPageSession session,
    String baseUrl,
    String content,
    int maxPages,
  ) async {
    if (config.playAction == 'clickCard') {
      return fetchClickCardSearch(controller, session, baseUrl, content);
    }

    final firstUrl = _buildSearchUrl(baseUrl, content);
    final listSel = config.effectiveListSelector(forSearch: true);
    final ok = await pool.navigateUntil(controller, session, firstUrl, listSel);
    if (!ok) return [];
    // 再拦一层：若被重定向到首页/分类，不要把分类卡片当搜索结果
    if (!await _isOnSearchPage(controller, firstUrl)) {
      debugPrint('[css] search landed off-target: $firstUrl');
      return [];
    }

    final all = <Video>[];
    all.addAll(await parseVideoList(controller, baseUrl, forSearch: true));

    switch (_effectiveSearchPagination) {
      case SearchPaginationMode.linkHrefs:
        all.addAll(
          await _paginateByHrefs(
            controller,
            session,
            baseUrl,
            maxPages,
            listSel,
          ),
        );
      case SearchPaginationMode.numberedPages:
        all.addAll(
          await _paginateByPageCount(
            controller,
            session,
            baseUrl,
            content,
            maxPages,
            listSel,
          ),
        );
    }

    return all;
  }

  /// 当前页是否仍是搜索目标（防止重定向到首页/分类后误解析）。
  Future<bool> _isOnSearchPage(
    InAppWebViewController controller,
    String searchUrl,
  ) async {
    final target = Uri.tryParse(searchUrl);
    if (target == null) return true;
    try {
      final href = (await controller.getUrl())?.toString() ?? '';
      if (href.isEmpty || href == 'about:blank') return false;
      final cur = Uri.tryParse(href);
      if (cur == null) return false;
      return uriMatchesSearch(target, cur);
    } catch (_) {
      return false;
    }
  }

  /// SPA 站内搜索：填输入框 → 点提交 → 只读搜索结果轨里的卡片。
  Future<List<Video>> fetchClickCardSearch(
    InAppWebViewController controller,
    HeadlessPageSession session,
    String baseUrl,
    String keyword,
  ) async {
    final home = _homeUrl(baseUrl);
    await pool.navigate(controller, session, home);
    final listSel = config.effectiveListSelector(forSearch: false);
    final ready = await pool.waitForSelector(
      controller,
      listSel,
      timeout: const Duration(seconds: 20),
    );
    if (!ready) return [];
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!await _runClickSearch(controller, keyword)) return [];
    final searchSel = config.effectiveListSelector(forSearch: true);
    final ok = await pool.waitForSelector(
      controller,
      searchSel,
      timeout: const Duration(seconds: 12),
    );
    if (!ok) return [];
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return parseVideoList(
      controller,
      baseUrl,
      forSearch: true,
      keyword: keyword,
    );
  }

  Future<List<Video>> _paginateByHrefs(
    InAppWebViewController controller,
    HeadlessPageSession session,
    String baseUrl,
    int maxPages,
    String listSel,
  ) async {
    if (config.searchPageLinks == null || config.searchPageLinks!.isEmpty) {
      return [];
    }
    final hrefs = _searchPageHrefs(
      html_parser.parse(await _documentHtml(controller)),
    );
    final actualPageCount = hrefs.length < maxPages ? hrefs.length : maxPages;
    final extra = <Video>[];

    for (var i = 1; i < actualPageCount; i++) {
      final nextUrl = pageUrl(baseUrl, hrefs[i]);
      if (nextUrl.isEmpty) continue;
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await pool.navigate(controller, session, nextUrl);
      await pool.waitForSelector(
        controller,
        listSel,
        timeout: const Duration(seconds: 20),
      );
      extra.addAll(await parseVideoList(controller, baseUrl, forSearch: true));
    }
    return extra;
  }

  Future<List<Video>> _paginateByPageCount(
    InAppWebViewController controller,
    HeadlessPageSession session,
    String baseUrl,
    String content,
    int maxPages,
    String listSel,
  ) async {
    final pageCount = _numberedPageCount(
      html_parser.parse(await _documentHtml(controller)),
    );
    final actual = pageCount < maxPages ? pageCount : maxPages;
    final extra = <Video>[];
    for (var i = 2; i <= actual; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final nextUrl = _buildSearchPageUrl(baseUrl, content, i);
      await pool.navigate(controller, session, nextUrl);
      await pool.waitForSelector(
        controller,
        listSel,
        timeout: const Duration(seconds: 20),
      );
      extra.addAll(await parseVideoList(controller, baseUrl, forSearch: true));
    }
    return extra;
  }

  /// WebView 只负责把渲染后的 HTML 交出来，选择器和 HTTP 列表用同一份 Dart 解析。
  Future<bool> _runClickSearch(
    InAppWebViewController controller,
    String keyword,
  ) async {
    final inputSel = (config.searchInput ?? '').trim();
    final submitSel = (config.searchSubmit ?? '').trim();
    if (inputSel.isEmpty || submitSel.isEmpty || keyword.isEmpty) return false;

    final filled = jsString(
      await controller.evaluateJavascript(
        source:
            '''
(() => {
  const input = ${DomSelector.jsFirst(inputSel)};
  if (!input) return '0';
  input.click();
  input.focus();
  input.readOnly = false;
  const setter = Object.getOwnPropertyDescriptor(
    window.HTMLInputElement.prototype, 'value'
  )?.set;
  if (setter) setter.call(input, '');
  else input.value = '';
  input.dispatchEvent(new InputEvent('input', { bubbles: true }));
  if (setter) setter.call(input, '${_escapeJs(keyword)}');
  else input.value = '${_escapeJs(keyword)}';
  input.dispatchEvent(new InputEvent('input', {
    bubbles: true,
    data: '${_escapeJs(keyword)}',
    inputType: 'insertText'
  }));
  return '1';
})()
''',
      ),
    );
    if (filled != '1') return false;
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (!await _clickSelector(controller, submitSel)) return false;
    await Future<void>.delayed(const Duration(milliseconds: 800));
    return true;
  }

  /// clickCard：打开卡片后从 [playlist.link]（如 `button.episode-card`）抽全集。
  /// 没有分集时退回单条 `播放#token`。
  SearchPaginationMode get _effectiveSearchPagination =>
      config.searchPagination;

  int get _effectiveSearchMaxPages => config.searchMaxPages;

  bool get _hasNumberedSearchPages =>
      config.searchPageUrl != null && config.searchPageUrl!.isNotEmpty;

  String _buildSearchUrl(String baseUrl, String keyword) {
    return config.buildSearchUrl(baseUrl: baseUrl, keyword: keyword);
  }

  String _buildSearchPageUrl(String baseUrl, String keyword, int page) {
    return config.buildSearchPageUrl(
      baseUrl: baseUrl,
      keyword: keyword,
      page: page,
    );
  }

  Future<SearchSlice?> _searchFirstHttpSlice(
    String baseUrl,
    String keyword,
  ) async {
    final firstUrl = _buildSearchUrl(baseUrl, keyword);
    final loaded = await _loadListPage(firstUrl, baseUrl, forSearch: true);
    if (loaded == null) return null;
    final target = Uri.tryParse(firstUrl);
    if (target != null && !uriMatchesSearch(target, loaded.finalUri)) {
      debugPrint('[css] http search off-target ${loaded.finalUri}');
      return SearchSlice.empty;
    }
    final videos = _acceptedList(
      parseListHtml(
        loaded.html,
        baseUrl: baseUrl,
        forSearch: true,
        keyword: keyword,
      ),
    );
    if (videos == null) return null;
    if (videos.isEmpty) return SearchSlice.empty;
    final next = _nextSearchUrl(
      html_parser.parse(loaded.html),
      baseUrl,
      keyword,
      1,
    );
    debugPrint('[css] http search ${site.key} -> ${videos.length}');
    return SearchSlice(
      videos: attachDecryptedCovers(videos, referer: baseUrl),
      hasMore: next != null,
      nextUrl: next,
    );
  }

  Future<SearchSlice?> _sliceFromListUrl(
    String url,
    String baseUrl,
    String keyword,
    int page,
  ) async {
    final loaded = await _loadListPage(url, baseUrl, forSearch: true);
    if (loaded == null) return SearchSlice.empty;
    final target = Uri.tryParse(url);
    if (target != null && !uriMatchesSearch(target, loaded.finalUri)) {
      debugPrint('[css] http search off-target ${loaded.finalUri}');
      return SearchSlice.empty;
    }
    final videos = _acceptedList(
      parseListHtml(
        loaded.html,
        baseUrl: baseUrl,
        forSearch: true,
        keyword: keyword,
      ),
    );
    if (videos == null || videos.isEmpty) return SearchSlice.empty;
    final next = _nextSearchUrl(
      html_parser.parse(loaded.html),
      baseUrl,
      keyword,
      page,
    );
    return SearchSlice(
      videos: attachDecryptedCovers(videos, referer: baseUrl),
      hasMore: next != null,
      nextUrl: next,
    );
  }

  String? _nextSearchUrl(
    Document doc,
    String baseUrl,
    String keyword,
    int currentPage,
  ) {
    final maxPages = _effectiveSearchMaxPages;
    if (currentPage >= maxPages) return null;
    if (_effectiveSearchPagination == SearchPaginationMode.numberedPages &&
        _hasNumberedSearchPages) {
      final count = _numberedPageCount(doc);
      final cap = count < maxPages ? count : maxPages;
      if (currentPage >= cap) return null;
      return _buildSearchPageUrl(baseUrl, keyword, currentPage + 1);
    }
    final hrefs = _searchPageHrefs(doc);
    if (hrefs.length <= currentPage) return null;
    final cap = hrefs.length < maxPages ? hrefs.length : maxPages;
    if (currentPage >= cap) return null;
    return pageUrl(baseUrl, hrefs[currentPage]);
  }

  List<String> _searchPageHrefs(Document doc) {
    final sel = config.searchPageLinks;
    if (sel == null || sel.isEmpty) return const [];
    try {
      return DomSelector.queryAll(doc, sel)
          .map((a) => a.attributes['href'] ?? '')
          .where((href) => href.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  int _numberedPageCount(Document doc) {
    final sel = config.searchLastPageLink;
    final maxPages = _effectiveSearchMaxPages;
    if (sel == null || sel.isEmpty) return maxPages;
    List<Element> links;
    try {
      links = DomSelector.queryAll(doc, sel);
    } catch (_) {
      return maxPages;
    }
    if (links.isEmpty) return maxPages;
    var pageNum = 0;
    final fracRe = RegExp(r'(\d+)/(\d+)');
    final pageRe = RegExp(r'/page/(\d+)');
    final tailRe = RegExp(r'''[/\-_=](\d+)(?:\.html?)?/?(?:[?#].*)?$''');
    for (final a in links) {
      final text = a.text.replaceAll(RegExp(r'\s+'), '');
      final frac = fracRe.firstMatch(text);
      if (frac != null) {
        final n = int.tryParse(frac.group(2) ?? '') ?? 0;
        if (n > pageNum) pageNum = n;
      }
      final href = a.attributes['href'] ?? '';
      final match = pageRe.firstMatch(href) ?? tailRe.firstMatch(href);
      if (match != null) {
        final n = int.tryParse(match.group(1) ?? '') ?? 0;
        if (n > pageNum) pageNum = n;
      }
    }
    return pageNum <= 0 ? maxPages : pageNum;
  }

  /// 流量下直连可能拿到运营商的拦截页。允许转发的站源解析不出列表时再强制走一次转发。

  // --- detail: playlist / followLinks / play ---
  @override
  Future<Video> completeDetail(
    Video video, {
    Set<ScoreKind>? kinds,
    SpiderCancelToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    final parsed = await _applyDetailSelectors(video);
    if (parsed.scores?.primary != null && kinds == null) {
      return parsed;
    }
    final profile = await MediaScorebook.lookup(
      title: parsed.vodName ?? '',
      year: parsed.vodYear,
      kinds: kinds,
    );
    cancel?.throwIfCancelled();
    return parsed.mergeMedia(profile);
  }

  Future<Video> _applyDetailSelectors(Video video) async {
    final meta = config.meta;
    if (meta == null || meta.isEmpty) return video;
    final page = video.vodPlayUrl ?? '';
    if (!page.startsWith('http')) return video;
    final html = await _detailHtml(page);
    if (html == null || html.isEmpty) return video;
    final doc = html_parser.parse(html);
    String? read(String? selector) {
      if (selector == null || selector.trim().isEmpty) return null;
      try {
        final text = (DomSelector.query(doc, selector)?.text ?? '')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        return text.isEmpty ? null : text;
      } catch (_) {
        return null;
      }
    }

    final content = read(meta.content);
    final actor = read(meta.actor);
    final director = read(meta.director);
    final year = read(meta.year);
    final area = read(meta.area);
    final score = read(meta.score);
    return video.copyWith(
      vodContent: content ?? video.vodContent,
      vodActor: actor ?? video.vodActor,
      vodDirector: director ?? video.vodDirector,
      vodYear: year ?? video.vodYear,
      vodArea: area ?? video.vodArea,
      vodScore: score ?? video.vodScore,
    );
  }

  Future<String?> _detailHtml(String url) async {
    final client = Http().createDio();
    try {
      final response = await client.get<String>(
        url,
        options: dio.Options(
          responseType: dio.ResponseType.plain,
          headers: {'user-agent': _profile.userAgent, 'referer': url},
          sendTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
        ),
      );
      if (response.statusCode != 200) return null;
      return response.data;
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  @override
  Future<String> extractPlayUrlFromDetailPage(
    String url, {
    SpiderCancelToken? cancel,
  }) async {
    if (url.isEmpty) return '';
    cancel?.throwIfCancelled();
    if (config.playAction == 'clickCard') {
      return _extractClickCardPlaylist(url, cancel: cancel);
    }
    // 有合集导航时先整表进播放列表；否则读本页 .dplayer.video.url。
    // 必须在 detailSelf 之前处理，否则会变成「整页嗅探」并误抓 post_ads 广告 m3u8。
    final fromSeriesOrDplayer = await _playlistFromSeriesOrDplayerPage(
      url,
      cancel: cancel,
    );
    if (fromSeriesOrDplayer.isNotEmpty) return fromSeriesOrDplayer;

    if (config.playlist.mode == PlaylistMode.detailSelf) {
      return '播放#$url';
    }
    try {
      return await _withPage((controller, session) async {
        cancel?.throwIfCancelled();
        await pool.navigate(controller, session, url);
        cancel?.throwIfCancelled();
        final ok = await pool.waitForSelector(
          controller,
          config.detailReady,
          timeout: const Duration(seconds: 15),
        );
        if (!ok) return '';
        final html = await _documentHtml(controller);
        final fromSeries = _playlistFromSeriesEpisodeNav(html, pageUrl: url);
        if (fromSeries.isNotEmpty) return fromSeries;
        final fromDom = _playlistFromDplayerHtml(html);
        if (fromDom.isNotEmpty) return fromDom;
        return playlistFromHtml(html, pageUrl: url);
      }, cancel: cancel);
    } on CssSelectorException {
      rethrow;
    } on SpiderCancelled {
      rethrow;
    } catch (_) {
      return '';
    }
  }

  /// 播放页：优先 DOM 直链，否则拦截网络中的 m3u8/mp4
  @override
  Future<String> getPlayableUrlFromPage(
    String url, {
    SpiderCancelToken? cancel,
  }) async {
    if (url.isEmpty) return '';
    cancel?.throwIfCancelled();
    if (looksLikeDirectMedia(url)) {
      debugPrint('[stream] ${site.key} direct $url');
      return url;
    }
    final click = _clickToken(url);
    if (click != null) {
      final cached = await _cachedClickMedia(url);
      if (cached != null) {
        debugPrint('[stream] ${site.key} cached $cached');
        return cached;
      }
      try {
        return await _withPage((controller, session) async {
          cancel?.throwIfCancelled();
          session.logMedia = true;
          final found = await _playByClickingCard(controller, session, click);
          _logResolved(url, found, session);
          return found;
        }, cancel: cancel);
      } on SpiderCancelled {
        rethrow;
      } catch (e) {
        debugPrint('[stream] ${site.key} click failed $url: $e');
        return '';
      }
    }

    // 详情页源码里已有 m3u8/hlsUrl 时，先走 HTTP，避免 WebView（TV/投影仪尤其卡）
    final viaHttp = await _playableFromStaticHtml(url);
    if (viaHttp.isNotEmpty) {
      debugPrint('[stream] ${site.key} static $viaHttp');
      return viaHttp;
    }

    try {
      return await _withPage((controller, session) async {
        cancel?.throwIfCancelled();
        session.logMedia = true;
        await pool.navigate(controller, session, url);
        cancel?.throwIfCancelled();

        // 有 mediaHint 时不必干等播放器节点；先快速扫脚本里的地址。
        final playWait =
            (config.mediaHint != null && config.mediaHint!.isNotEmpty)
            ? const Duration(seconds: 4)
            : const Duration(seconds: 20);
        await pool.waitForSelector(
          controller,
          config.playIframe,
          timeout: playWait,
        );

        // 页面里写着 hlsUrl=/media/xxx 时直接用 HTTP 拉 playlist，比等 WebView 拦截更稳。
        final earlyScript = jsString(
          await controller.evaluateJavascript(source: _hlsUrlScanJs()),
        );
        final early = await _ensurePlayableMedia(controller, url, earlyScript);
        if (early.isNotEmpty) {
          _logResolved(url, early, session);
          return early;
        }

        final deadline = DateTime.now().add(const Duration(seconds: 20));
        while (DateTime.now().isBefore(deadline)) {
          final fromScript = jsString(
            await controller.evaluateJavascript(source: _hlsUrlScanJs()),
          );
          final scriptPlayable = await _ensurePlayableMedia(
            controller,
            url,
            fromScript,
          );
          if (scriptPlayable.isNotEmpty) {
            _logResolved(url, scriptPlayable, session);
            return scriptPlayable;
          }

          final fromDom = jsString(
            await controller.evaluateJavascript(
              source:
                  '''
(() => {
  const pick = (doc) => {
    if (!doc) return '';
    const v = doc.querySelector('video');
    if (v && v.src) return v.src;
    const source = doc.querySelector('video source');
    if (source && source.src) return source.src;
    return '';
  };
  const main = pick(document);
  if (main) return main;
  const frames = [];
  ${DomSelector.jsAll(config.playIframe)}.forEach((el) => {
    if (el.tagName === 'IFRAME') frames.push(el);
    else el.querySelectorAll('iframe').forEach((f) => frames.push(f));
  });
  let best = '';
  let bestScore = -1;
  for (const f of frames) {
    try {
      const inner = pick(f.contentDocument);
      if (inner) return inner;
    } catch (e) {}
    const src = f.src || '';
    if (!/^https?:/.test(src) || src.split('#')[0] === location.href.split('#')[0]) continue;
    const r = f.getBoundingClientRect();
    const score = r.width * r.height + (/[?&](url|vid|v)=/.test(src) ? 1e7 : 0);
    if (score > bestScore) {
      bestScore = score;
      best = src;
    }
  }
  return best;
})()
''',
            ),
          );

          final domPlayable = await _ensurePlayableMedia(
            controller,
            url,
            fromDom,
          );
          if (domPlayable.isNotEmpty) {
            _logResolved(url, domPlayable, session);
            return domPlayable;
          }

          final fromPerf = jsString(
            await controller.evaluateJavascript(source: _mediaScanJs()),
          );
          final perfPlayable = await _ensurePlayableMedia(
            controller,
            url,
            fromPerf,
          );
          if (perfPlayable.isNotEmpty) {
            _logResolved(url, perfPlayable, session);
            return perfPlayable;
          }

          final captured = _bestMedia(session);
          if (captured != null && captured.isNotEmpty) {
            final capPlayable = await _ensurePlayableMedia(
              controller,
              url,
              captured,
            );
            if (capPlayable.isNotEmpty) {
              _logResolved(url, capPlayable, session);
              return capPlayable;
            }
          }

          final follow =
              fromDom.startsWith('blob:') || fromDom.startsWith('data:')
              ? ''
              : fromDom;
          if (follow.isNotEmpty &&
              follow.startsWith('http') &&
              !looksLikeDirectMedia(follow) &&
              !_matchesMediaHint(follow)) {
            await pool.navigate(controller, session, follow);
          } else if (follow.isNotEmpty &&
              follow.startsWith('/') &&
              !looksLikeDirectMedia(follow) &&
              !_matchesMediaHint(follow)) {
            final origin = Uri.parse(url).origin;
            await pool.navigate(controller, session, '$origin$follow');
          }

          await Future<void>.delayed(const Duration(milliseconds: 400));
        }

        final last = _bestMedia(session, allowPreview: true) ?? '';
        final found = await _ensurePlayableMedia(controller, url, last);
        _logResolved(url, found, session);
        return found;
      }, cancel: cancel);
    } on SpiderCancelled {
      rethrow;
    } catch (e, st) {
      debugPrint('[stream] ${site.key} getPlayable failed $url: $e\n$st');
      return '';
    }
  }

  String playlistFromHtml(String html, {required String pageUrl}) {
    final playlist = config.playlist;
    if (playlist.mode == PlaylistMode.detailSelf) {
      final fromSeries = _playlistFromSeriesEpisodeNav(html, pageUrl: pageUrl);
      if (fromSeries.isNotEmpty) return fromSeries;
      final fromDplayer = _playlistFromDplayerHtml(html);
      if (fromDplayer.isNotEmpty) return fromDplayer;
      return '播放#$pageUrl';
    }
    final doc = html_parser.parse(html);
    final pageUri = Uri.tryParse(pageUrl);

    String abs(String? href) {
      final value = (href ?? '').trim();
      if (value.isEmpty || value.startsWith('javascript:')) return '';
      if (value.startsWith('http://') || value.startsWith('https://')) {
        return value;
      }
      if (value.startsWith('//')) return 'https:$value';
      if (value.startsWith('/') && pageUri != null) {
        final resolved = pageUri.resolve(value);
        return Uri(
          scheme: resolved.scheme,
          host: resolved.host,
          port: resolved.hasPort ? resolved.port : null,
          path: resolved.path,
          query: resolved.hasQuery ? resolved.query : null,
        ).toString();
      }
      return '';
    }

    List<Element> queryAll(Node? root, String selector) {
      if (selector.isEmpty) return const [];
      try {
        if (root is Document || root is Element) {
          return DomSelector.queryAll(root!, selector);
        }
        return DomSelector.queryAll(doc, selector);
      } catch (_) {
        throw CssSelectorException(site.key, selector);
      }
    }

    String textOf(Element? el) =>
        el == null ? '' : el.text.replaceAll(RegExp(r'\s+'), ' ').trim();

    switch (playlist.mode) {
      case PlaylistMode.detailSelf:
        return '播放#$pageUrl';
      case PlaylistMode.panelsWithHeading:
        final headingSel = playlist.heading ?? 'h3';
        final panels = queryAll(doc, playlist.panel);
        final groups = <String>[];
        var vendorIndex = 0;
        for (final div in panels) {
          final heading = queryAll(div, headingSel);
          if (heading.isEmpty) continue;
          vendorIndex++;
          final vendor = textOf(heading.first);
          final items = <String>[];
          for (final link in queryAll(div, playlist.link)) {
            final full = abs(link.attributes['href']);
            if (full.isEmpty) continue;
            items.add('${vendor.isEmpty ? '线路$vendorIndex' : vendor}#$full');
          }
          if (items.isNotEmpty) groups.add(items.join(r'$$$'));
        }
        return groups.join('|||');
      case PlaylistMode.tabsWithPanels:
        final tabs = playlist.tab == null || playlist.tab!.isEmpty
            ? const <Element>[]
            : queryAll(doc, playlist.tab!);
        final panels = queryAll(doc, playlist.panel);
        if (panels.isEmpty && tabs.isEmpty) return '';
        String nameOf(Element? tab, int index) {
          if (tab == null) return '线路${index + 1}';
          final nameSel = playlist.tabNameSelector ?? '';
          if (nameSel.isNotEmpty) {
            final named = queryAll(tab, nameSel);
            final text = named.isEmpty ? '' : textOf(named.first);
            if (text.isNotEmpty) return text;
          }
          if ((playlist.tabNameAttr ?? 'alt') == 'text') {
            final text = textOf(tab);
            return text.isEmpty ? '线路${index + 1}' : text;
          }
          final attr = tab.attributes[playlist.tabNameAttr ?? 'alt'] ?? '';
          final text = attr.trim();
          return text.isEmpty ? '线路${index + 1}' : text;
        }

        Element? panelFor(Element? tab, int index) {
          final attrName = playlist.tabTargetAttr ?? '';
          if (tab != null && attrName.isNotEmpty) {
            final rawId = tab.attributes[attrName] ?? '';
            final id = rawId.startsWith('#') ? rawId.substring(1) : rawId;
            if (id.isNotEmpty) {
              final byId = doc.getElementById(id);
              if (byId != null) return byId;
            }
          }
          if (index < 0 || index >= panels.length) return null;
          return panels[index];
        }

        final count = tabs.length > panels.length ? tabs.length : panels.length;
        final groups = <String>[];
        for (var i = 0; i < count; i++) {
          final tab = i < tabs.length ? tabs[i] : null;
          final ul = panelFor(tab, i);
          if (ul == null) continue;
          final vendor = nameOf(tab, i);
          final items = <String>[];
          for (final link in queryAll(ul, playlist.link)) {
            final full = abs(link.attributes['href']);
            if (full.isEmpty) continue;
            items.add('$vendor#$full');
          }
          if (items.isNotEmpty) groups.add(items.join(r'$$$'));
        }
        return groups.join('|||');
    }
  }

  Future<String> _playByClickingCard(
    InAppWebViewController controller,
    HeadlessPageSession session,
    _ClickToken token,
  ) async {
    if (!await _openClickCard(controller, session, token)) return '';
    return _playOpenedCard(controller, session, token);
  }

  /// 打开首页 → 分类/翻页或站内搜索 → 点卡片，直到详情标题出现。
  Future<String> _playOpenedCard(
    InAppWebViewController controller,
    HeadlessPageSession session,
    _ClickToken token,
  ) async {
    final epNum = token.episode?.replaceAll(RegExp(r'[^0-9]'), '') ?? '';
    if (epNum.isNotEmpty) {
      await _clickSelector(
        controller,
        'button.episode-card[data-episode-number="$epNum"]',
      );
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
    final steps = (config.playButton ?? '')
        .split('>>')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty);
    for (final step in steps) {
      // 集数按钮由下面 _clickPlayerEpisode 精确点，避免多步里误点第 1 集。
      if (epNum.isNotEmpty && step.contains('sg-player-episode')) continue;
      final stepDeadline = DateTime.now().add(const Duration(seconds: 8));
      while (!await _clickSelector(controller, step) &&
          DateTime.now().isBefore(stepDeadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    if (epNum.isNotEmpty) {
      await _clickPlayerEpisode(controller, epNum);
    }
    final pageOrigin = token.base;
    final deadline = DateTime.now().add(const Duration(seconds: 25));
    while (DateTime.now().isBefore(deadline)) {
      final fromScript = jsString(
        await controller.evaluateJavascript(source: _hlsUrlScanJs()),
      );
      final scriptPlayable = await _ensurePlayableMedia(
        controller,
        pageOrigin,
        fromScript,
      );
      if (scriptPlayable.isNotEmpty) return scriptPlayable;

      final fromPerf = jsString(
        await controller.evaluateJavascript(source: _mediaScanJs()),
      );
      final perfPlayable = await _ensurePlayableMedia(
        controller,
        pageOrigin,
        fromPerf,
      );
      if (perfPlayable.isNotEmpty) return perfPlayable;

      final captured = _bestMedia(session);
      if (captured != null && captured.isNotEmpty) {
        final capPlayable = await _ensurePlayableMedia(
          controller,
          pageOrigin,
          captured,
        );
        if (capPlayable.isNotEmpty) return capPlayable;
      }
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
    final last = _bestMedia(session, allowPreview: true) ?? '';
    return _ensurePlayableMedia(controller, pageOrigin, last);
  }

  Future<String> _extractClickCardPlaylist(
    String url, {
    SpiderCancelToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    final token = _clickToken(url);
    if (token == null) return '播放#$url';
    final epSel = config.playlist.link.trim();
    if (epSel.isEmpty || epSel == 'a') return '播放#$url';

    final playlist = Completer<String>();
    unawaited(
      _withPage((controller, session) async {
        cancel?.throwIfCancelled();
        if (!await _openClickCard(controller, session, token)) {
          playlist.complete('播放#$url');
          return;
        }
        final result = await _readClickCardEpisodes(controller, token, url);
        // 已经停在详情页：顺手把第一集地址抓出来，播放时直接命中缓存，
        // 不必再走一遍「首页 → 分类 → 点卡片」。
        final firstUrl = result.first.split('#').skip(1).join('#');
        final firstToken = _clickToken(firstUrl);
        final media = Completer<String>();
        if (firstToken != null) {
          _clickMediaCache[firstUrl] = _CachedClickMedia(media.future);
        }
        playlist.complete(result.join(r'$$$'));
        if (firstToken == null) return;
        try {
          media.complete(
            await _playOpenedCard(controller, session, firstToken),
          );
        } catch (_) {
          media.complete('');
        }
      }, cancel: cancel).catchError((Object e, StackTrace st) {
        if (e is SpiderCancelled) {
          if (!playlist.isCompleted) playlist.completeError(e, st);
          return;
        }
        debugPrint('[css] clickCard playlist failed ${site.key}: $e\n$st');
        if (!playlist.isCompleted) playlist.complete('播放#$url');
      }),
    );
    return playlist.future;
  }

  /// 读详情页分集按钮，返回 `播放#token` 列表（至少一条）。
  Future<List<String>> _readClickCardEpisodes(
    InAppWebViewController controller,
    _ClickToken token,
    String url,
  ) async {
    final epSel = config.playlist.link.trim();
    await pool.waitForSelector(
      controller,
      epSel,
      timeout: const Duration(seconds: 5),
    );
    final raw = jsString(
      await controller.evaluateJavascript(
        source:
            '''
(() => {
  const nodes = ${DomSelector.jsAll(epSel)}
    .filter((n) => n.getClientRects().length > 0);
  const nums = [];
  const seen = new Set();
  for (const el of nodes) {
    let n = (el.getAttribute('data-episode-number') || '').trim();
    if (!n) {
      const t = (el.getAttribute('title') || el.textContent || '').trim();
      const m = t.match(/(\\d+)/);
      if (m) n = m[1];
    }
    if (!n || seen.has(n)) continue;
    seen.add(n);
    nums.push(n);
  }
  return JSON.stringify(nums);
})()
''',
      ),
    );
    List<dynamic> nums = const [];
    try {
      nums = (raw.isEmpty ? const [] : jsonDecode(raw) as List<dynamic>);
    } catch (_) {}

    final parts = <String>[];
    for (final n in nums) {
      final ep = n.toString();
      if (ep.isEmpty) continue;
      final epUrl = clickTokenUrl(
        baseUrl: token.base,
        categoryId: token.categoryId,
        page: token.page,
        key: token.key,
        episode: ep,
        keyword: token.keyword,
      );
      parts.add('播放#$epUrl');
    }
    return parts.isEmpty ? ['播放#$url'] : parts;
  }

  /// [_extractClickCardPlaylist] 预抓的分集媒体地址（token URL → 媒体）。
  static final Map<String, _CachedClickMedia> _clickMediaCache = {};

  Future<String?> _cachedClickMedia(String url) async {
    _clickMediaCache.removeWhere((_, v) => v.expired);
    // 只用一次：播放失败后的重试要重新解析，不能再拿到同一个坏地址
    final hit = _clickMediaCache.remove(url);
    if (hit == null) return null;
    final media = await hit.future;
    return media.isEmpty ? null : media;
  }

  Future<bool> _clickPlayerEpisode(
    InAppWebViewController controller,
    String episodeNum,
  ) async {
    final label = '第$episodeNum集';
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (DateTime.now().isBefore(deadline)) {
      final ok = jsString(
        await controller.evaluateJavascript(
          source:
              '''
(() => {
  const label = '${_escapeJs(label)}';
  const num = '${_escapeJs(episodeNum)}';
  const nodes = Array.from(document.querySelectorAll('button.sg-player-episode'))
    .filter((n) => n.getClientRects().length > 0);
  let el = nodes.find((n) => {
    const t = (n.getAttribute('title') || n.textContent || '').trim();
    return t === label || t === num;
  });
  if (!el) {
    const idx = parseInt(num, 10) - 1;
    if (idx >= 0 && idx < nodes.length) el = nodes[idx];
  }
  if (!el) return '0';
  el.click();
  return '1';
})()
''',
        ),
      );
      if (ok == '1') {
        await Future<void>.delayed(const Duration(milliseconds: 800));
        return true;
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    return false;
  }

  String? _bestMedia(HeadlessPageSession session, {bool allowPreview = false}) {
    final hint = config.mediaHint ?? '';
    String? hintHit;
    String? plain;
    String? preview;
    for (final raw in session.capturedMediaUrls) {
      if (raw.startsWith('blob:') || raw.startsWith('data:')) continue;
      if (hint.isNotEmpty && raw.contains(hint)) {
        hintHit ??= raw;
      }
      final lower = raw.toLowerCase();
      final media =
          lower.contains('.m3u8') ||
          lower.contains('.mp4') ||
          lower.contains('.flv');
      if (!media) continue;
      if (lower.contains('preview')) {
        preview ??= raw;
      } else {
        plain ??= raw;
      }
    }
    if (hintHit != null &&
        (looksLikeDirectMedia(hintHit) || _matchesMediaHint(hintHit))) {
      return hintHit;
    }
    if (plain != null) return plain;
    if (allowPreview) return preview ?? session.preferredMediaUrl;
    return null;
  }

  bool _matchesMediaHint(String url) {
    final hint = config.mediaHint;
    if (url.isEmpty || hint == null || hint.isEmpty) return false;
    if (url.startsWith('blob:') || url.startsWith('data:')) return false;
    return url.contains(hint);
  }

  String _mediaScanJs() {
    final hint = _escapeJs(config.mediaHint ?? '');
    return '''
(() => {
  const names = performance.getEntriesByType('resource').map((e) => e.name || '');
  const media = names.filter((n) => /\\.m3u8|\\.mp4|\\.flv/i.test(n) && !/preview/i.test(n));
  if (media.length) return media[media.length - 1];
  const hint = '$hint';
  if (!hint) return '';
  const extra = names.filter((n) => n.includes(hint) && !/\\.(jpg|jpeg|png|gif|webp|css|js)(\\?|\$)/i.test(n));
  return extra.length ? extra[extra.length - 1] : '';
})()
''';
  }

  /// 从页面脚本 / Hls 实例里抠播放地址（例如 hlsUrl = "\\/media\\/xxx"）。
  String _hlsUrlScanJs() {
    return '''
(() => {
  try {
    if (window.hls && window.hls.levels && window.hls.levels.length) {
      const u = window.hls.levels[0].url || window.hls.url || '';
      if (u) return u;
    }
  } catch (e) {}
  const html = document.documentElement.innerHTML || '';
  const patterns = [
    /hlsUrl\\s*=\\s*["']([^"']+)["']/,
    /loadSource\\(\\s*["']([^"']+)["']\\s*\\)/,
    /["'](\\/media\\/[^"']+)["']/,
  ];
  for (const re of patterns) {
    const m = html.match(re);
    if (m && m[1]) return String(m[1]).replace(/\\\\\\//g, '/');
  }
  return '';
})()
''';
  }

  static final List<RegExp> _staticMediaPatterns = [
    RegExp(r'''hlsUrl\s*=\s*["']([^"']+)["']'''),
    RegExp(r'''loadSource\(\s*["']([^"']+)["']\s*\)'''),
    RegExp(r'''<video[^>]*\ssrc=["']([^"']+)["']'''),
  ];

  /// 详情页源码里直接写着播放地址（`hlsUrl` / dplayer.video.url）时，
  /// 两次 HTTP 就能拿到 m3u8，不必等满是广告的详情页在 WebView 里加载完。
  Future<String> _playableFromStaticHtml(String pageUrl) async {
    try {
      final html = await _fetchDetailHtml(pageUrl);
      if (html == null || html.isEmpty) return '';
      final found = await _playableInHtml(pageUrl, html);
      if (found.isNotEmpty) return found;
      return '';
    } catch (e) {
      debugPrint('[css] static media failed ${site.key}: $e');
    }
    return '';
  }

  /// 追影播放页没有直链。`MAC_PLAY_CONFIG` 里的 nby 地址要再请求 player_api.php。
  Future<String> _playableFromMacConfig(String pageUrl, String html) async {
    if (!html.contains('MAC_PLAY_CONFIG')) return '';
    final config = MacPlayConfig.read(html);
    if (config == null) return '';
    if (config.isDirectM3u8) return config.directUrl;
    if (!config.needsApi) return '';

    final page = Uri.tryParse(pageUrl);
    if (page == null || page.host.isEmpty) return '';
    final api = Uri.parse('${page.origin}/player_api.php');
    final userAgent = _profile.userAgent;
    final timestamp = (DateTime.now().millisecondsSinceEpoch ~/ 1000)
        .toString();
    final cookie = _profile.cookieHeaderFor(api);
    final client = Http().createDio(
      options: dio.BaseOptions(
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 12),
        sendTimeout: const Duration(seconds: 8),
        responseType: dio.ResponseType.json,
        validateStatus: (code) => code != null && code < 500,
      ),
    );
    try {
      final response = await client.post<dynamic>(
        api.toString(),
        data: {
          'url': config.requestUrl,
          'timestamp': timestamp,
          'token': MacPlayConfig.token(
            baseKey: config.baseKey,
            timestamp: timestamp,
            userAgent: userAgent,
          ),
        },
        options: dio.Options(
          contentType: dio.Headers.formUrlEncodedContentType,
          headers: {
            'user-agent': userAgent,
            'referer': pageUrl,
            'origin': page.origin,
            'accept': 'application/json, text/javascript, */*; q=0.01',
            'x-requested-with': 'XMLHttpRequest',
            if (cookie.isNotEmpty) 'cookie': cookie,
          },
        ),
      );
      final body = response.data;
      final raw = body is Map ? body['data'] : null;
      if (raw is! String || raw.isEmpty) return '';
      final url = MacPlayConfig.jmurlFromPayload(raw) ?? '';
      if (url.isNotEmpty) {
        debugPrint('[css] mac play ${site.key} $url');
      }
      return url;
    } catch (e) {
      debugPrint('[css] mac play failed ${site.key}: $e');
      return '';
    } finally {
      client.close(force: true);
    }
  }

  Future<String> _playableInHtml(String pageUrl, String html) async {
    try {
      final mac = await _playableFromMacConfig(pageUrl, html);
      if (mac.isNotEmpty) return mac;

      // 优先只取 .dplayer 的 video.url，绝不能用全文第一个 .m3u8（那是广告）。
      final dplayerUrls = _dplayerEntries(html);
      if (dplayerUrls.isNotEmpty) return dplayerUrls.first.url;

      for (final re in _staticMediaPatterns) {
        final m = re.firstMatch(html);
        if (m == null) continue;
        final abs = unwrapMediaParam(
          absoluteUrl(pageUrl, m.group(1)!.replaceAll(r'\/', '/')),
        );
        if (abs.isEmpty) continue;
        if (looksLikeDirectMedia(abs)) return abs;
        if (!_matchesMediaHint(abs)) continue;
        final resolved = await _resolvePlaylistToM3u8Http(abs, pageUrl);
        if (resolved.isNotEmpty) {
          debugPrint('[css] resolved media(static) $abs -> $resolved');
          return resolved;
        }
      }
    } catch (e) {
      debugPrint('[css] static media failed ${site.key}: $e');
    }
    return '';
  }

  /// HTTP 直取详情页：`series-episode-nav` 合集导航 → 本页 dplayer →
  /// [CssConfig.detailFollowLinks] 指向的各页 dplayer。
  Future<String> _playlistFromSeriesOrDplayerPage(
    String pageUrl, {
    SpiderCancelToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    final html = await _fetchDetailHtml(pageUrl);
    cancel?.throwIfCancelled();
    if (html == null || html.isEmpty) return '';
    final fromSeries = _playlistFromSeriesEpisodeNav(html, pageUrl: pageUrl);
    if (fromSeries.isNotEmpty) return fromSeries;
    final own = _dplayerEntries(html);
    if (own.isNotEmpty) return _playlistFromEntries(own);

    final links = followLinks(html, pageUrl);
    if (links.isEmpty) return '';
    return _playlistFromEntries(
      await _dplayerEntriesOfPages(links, cancel: cancel),
    );
  }

  String _playlistFromDplayerHtml(String html) =>
      _playlistFromEntries(_dplayerEntries(html));

  /// 按线路名分组：`线路#url$$$线路#url|||线路2#url`。
  static String _playlistFromEntries(List<({String line, String url})> list) {
    if (list.isEmpty) return '';
    final byLine = <String, List<String>>{};
    for (final e in list) {
      byLine.putIfAbsent(e.line, () => []).add(e.url);
    }
    return byLine.entries
        .map((e) => e.value.map((u) => '${e.key}#$u').join(r'$$$'))
        .join('|||');
  }

  /// 合集 / 汇总页正文里指向其它详情页的同域链接，按出现顺序去重。
  List<String> followLinks(String html, String pageUrl) {
    final selector = config.detailFollowLinks?.trim() ?? '';
    if (selector.isEmpty) return const [];
    final base = Uri.tryParse(pageUrl);
    if (base == null) return const [];
    List<Element> anchors;
    try {
      anchors = DomSelector.queryAll(html_parser.parse(html), selector);
    } catch (_) {
      throw CssSelectorException(site.key, selector);
    }
    final prefer = config.detailFollowPrefer?.trim() ?? '';
    final skip = config.detailFollowSkip?.trim() ?? '';
    final self = base.removeFragment().toString();
    final preferred = <String>[];
    final others = <String>[];
    final seen = <String>{self};
    for (final a in anchors) {
      final href = (a.attributes['href'] ?? '').trim();
      if (href.isEmpty || href.startsWith('javascript:')) continue;
      final target = base.resolve(href).removeFragment();
      if (target.host != base.host) continue;
      final text = a.text.trim();
      if (skip.isNotEmpty && text.contains(skip)) continue;
      if (!seen.add(target.toString())) continue;
      (prefer.isNotEmpty && text.contains(prefer) ? preferred : others).add(
        target.toString(),
      );
    }
    return preferred.isNotEmpty ? preferred : others;
  }

  /// 并发拉取跟进页，按链接顺序拼回所有播放器条目。
  Future<List<({String line, String url})>> _dplayerEntriesOfPages(
    List<String> urls, {
    SpiderCancelToken? cancel,
  }) async {
    final limiter = Pool(4);
    try {
      final pages = await Future.wait(
        urls.map(
          (u) => limiter.withResource(() async {
            if (cancel?.isCancelled ?? false) {
              return const <({String line, String url})>[];
            }
            final text = await _fetchDetailHtml(u);
            if (text == null || text.isEmpty) {
              return const <({String line, String url})>[];
            }
            return _dplayerEntries(text);
          }),
        ),
      );
      cancel?.throwIfCancelled();
      return [for (final page in pages) ...page];
    } finally {
      await limiter.close();
    }
  }

  /// `.series-episode-nav` 里是各集详情页，不是 m3u8；播时再解析。
  String _playlistFromSeriesEpisodeNav(String html, {required String pageUrl}) {
    if (html.isEmpty || !html.contains('series-episode-nav')) return '';
    final doc = html_parser.parse(html);
    final nav = doc.querySelector('.series-episode-nav');
    if (nav == null) return '';

    final items = <({String name, String url})>[];
    final seen = <String>{};
    for (final a in nav.querySelectorAll('a[href*="/archives/"]')) {
      final href = (a.attributes['href'] ?? '').trim();
      if (href.isEmpty) continue;
      final abs = absoluteUrl(pageUrl, href);
      if (abs.isEmpty || !seen.add(abs)) continue;
      final name = a.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      items.add((name: name.isEmpty ? '播放' : name, url: abs));
    }
    if (items.isEmpty) return '';

    final current = _archivePath(pageUrl);
    if (current.isNotEmpty &&
        !items.any((e) => _archivePath(e.url) == current)) {
      items.add((name: '本集', url: pageUrl));
    }
    return items.map((e) => '${e.name}#${e.url}').join(r'$$$');
  }

  static String _archivePath(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return '';
    final match = RegExp(
      r'/archives/\d+/?',
      caseSensitive: false,
    ).firstMatch(uri.path);
    return match?.group(0)?.replaceAll(RegExp(r'/+$'), '/') ?? '';
  }

  Future<String?> _fetchDetailHtml(String pageUrl) async {
    final fetched = await _fetchText(
      pageUrl,
      referer: pageUrl,
      receiveTimeout: const Duration(seconds: 10),
    );
    if (fetched != null &&
        fetched.statusCode >= 200 &&
        fetched.statusCode < 400 &&
        fetched.body.isNotEmpty) {
      if (fetched.body.contains('dplayer') ||
          fetched.body.contains('hlsUrl') ||
          fetched.body.contains('<video') ||
          _hasFollowLinks(fetched.body)) {
        return fetched.body;
      }
      if (!site.allowProxy || fetched.viaProxy) return fetched.body;
    }
    if (!site.allowProxy) return fetched?.body;
    final forced = await _fetchText(
      pageUrl,
      referer: pageUrl,
      forceProxy: true,
      receiveTimeout: const Duration(seconds: 10),
    );
    if (forced == null ||
        forced.statusCode < 200 ||
        forced.statusCode >= 400 ||
        forced.body.isEmpty) {
      return null;
    }
    return forced.body;
  }

  bool _hasFollowLinks(String html) {
    final selector = config.detailFollowLinks?.trim() ?? '';
    if (selector.isEmpty) return false;
    try {
      return DomSelector.query(html_parser.parse(html), selector) != null;
    } catch (_) {
      return false;
    }
  }

  /// 只读 `.dplayer` 的 `data-config` / `config` 里 `video.url`（及 `video.urls[]`）。
  /// `urls[]` 里的 `name` 作为线路名。忽略 pre_ads / post_ads 里的广告 m3u8。
  List<({String line, String url})> _dplayerEntries(String html) {
    if (html.isEmpty || !html.contains('dplayer')) return const [];
    final doc = html_parser.parse(html);
    final urls = <({String line, String url})>[];
    final seen = <String>{};
    for (final div in doc.querySelectorAll('.dplayer')) {
      final raw =
          div.attributes['data-config'] ?? div.attributes['config'] ?? '';
      if (raw.isEmpty) continue;
      late final Map<String, dynamic> root;
      try {
        root = json.decode(_unescapeHtml(raw)) as Map<String, dynamic>;
      } catch (_) {
        continue;
      }
      final video = root['video'];
      if (video is! Map) continue;

      void add(String? value, [Object? name]) {
        final url = (value ?? '').trim().replaceAll(r'\/', '/');
        if (url.isEmpty) return;
        if (!looksLikeDirectMedia(url) && !_matchesMediaHint(url)) return;
        // video.url 通常就是 urls[] 里第一条的当前地址，只是多了签名参数。
        // 按 host+path 去重，并让带名字的线路先登记，避免再多出一条「播放」。
        final identity = _mediaIdentity(url);
        if (!seen.add(identity)) return;
        final line = name is String && name.trim().isNotEmpty
            ? name.trim()
            : '播放';
        urls.add((line: line, url: url));
      }

      final list = video['urls'];
      if (list is List) {
        for (final item in list) {
          if (item is Map) add(item['url']?.toString(), item['name']);
          if (item is String) add(item);
        }
      }
      add(video['url']?.toString());
    }
    return urls;
  }

  /// 同一资源只保留一条线路。签名参数不同也算同一条。
  static String _mediaIdentity(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.host.isEmpty) return url.trim();
    var path = uri.path;
    if (path.length > 1 && path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    return '${uri.host.toLowerCase()}$path';
  }

  Future<String> _ensurePlayableMedia(
    InAppWebViewController controller,
    String pageUrl,
    String candidate,
  ) async {
    if (candidate.isEmpty) return '';
    if (candidate.startsWith('blob:') || candidate.startsWith('data:')) {
      return '';
    }
    final origin = Uri.parse(pageUrl).origin;
    final abs = unwrapMediaParam(
      absoluteUrl(origin, candidate.replaceAll(r'\/', '/')),
    );
    if (abs.isEmpty) return '';
    if (looksLikeDirectMedia(abs)) return abs;

    if (_matchesMediaHint(abs) || abs.toLowerCase().contains('/media/')) {
      // 优先 Dart HTTP（带 Referer），比页面里 fetch 更稳
      final viaHttp = await _resolvePlaylistToM3u8Http(abs, pageUrl);
      if (viaHttp.isNotEmpty) {
        debugPrint('[css] resolved media(http) $abs -> $viaHttp');
        return viaHttp;
      }
      final viaJs = await _resolvePlaylistToM3u8(controller, abs);
      if (viaJs.isNotEmpty) {
        debugPrint('[css] resolved media(js) $abs -> $viaJs');
        return viaJs;
      }
    }
    return '';
  }

  Future<String> _resolvePlaylistToM3u8Http(
    String playlistUrl,
    String pageUrl,
  ) async {
    try {
      final fetched = await _fetchText(
        playlistUrl,
        referer: pageUrl,
        accept: '*/*',
        receiveTimeout: const Duration(seconds: 8),
      );
      if (fetched == null ||
          fetched.statusCode < 200 ||
          fetched.statusCode >= 400) {
        return '';
      }
      final text = fetched.body;
      if (!text.contains('#EXTM3U')) return '';
      final finalUrl = fetched.finalUri.toString();
      if (text.contains('#EXTINF')) {
        // 短剧的 /media/ 地址没有 .m3u8 后缀，但正文已经是媒体列表。
        final playable = finalUrl.isNotEmpty ? finalUrl : playlistUrl;
        return playable;
      }
      final base = fetched.finalUri;
      for (final raw in text.split(RegExp(r'\r?\n'))) {
        final line = raw.trim();
        if (line.isEmpty || line.startsWith('#')) continue;
        if (!line.toLowerCase().contains('.m3u8')) continue;
        return base.resolve(line).toString();
      }
      for (final raw in text.split(RegExp(r'\r?\n'))) {
        final line = raw.trim();
        if (line.isEmpty || line.startsWith('#')) continue;
        if (line.startsWith('http') || line.startsWith('/')) {
          final resolved = base.resolve(line).toString();
          if (looksLikeDirectMedia(resolved)) return resolved;
        }
      }
    } catch (e) {
      debugPrint('[css] resolvePlaylist http: $e');
    }
    return '';
  }

  Future<String> _resolvePlaylistToM3u8(
    InAppWebViewController controller,
    String playlistUrl,
  ) async {
    final urlLit = jsonEncode(playlistUrl);
    await controller.evaluateJavascript(
      source:
          '''
(() => {
  const target = $urlLit;
  if (window.__nmResolveUrl === target && window.__nmResolveState) return;
  window.__nmResolveUrl = target;
  window.__nmResolveState = 'loading';
  window.__nmResolvedM3u8 = '';
  (async () => {
    try {
      const resp = await fetch(target, { credentials: 'include', cache: 'no-store' });
      const text = await resp.text();
      if (!/#EXTM3U/i.test(text)) {
        window.__nmResolveState = 'done';
        return;
      }
      if (/#EXTINF/i.test(text)) {
        window.__nmResolvedM3u8 = resp.url || '';
        window.__nmResolveState = 'done';
        return;
      }
      const lines = text.split(/\\r?\\n/).map((l) => l.trim()).filter((l) => l && !l.startsWith('#'));
      for (const line of lines) {
        if (/\\.m3u8/i.test(line)) {
          window.__nmResolvedM3u8 = new URL(line, target).href;
          window.__nmResolveState = 'done';
          return;
        }
      }
      for (const line of lines) {
        if (/^https?:/i.test(line) || line.startsWith('/')) {
          window.__nmResolvedM3u8 = new URL(line, target).href;
          window.__nmResolveState = 'done';
          return;
        }
      }
    } catch (e) {}
    window.__nmResolveState = 'done';
  })();
})()
''',
    );

    final deadline = DateTime.now().add(const Duration(seconds: 6));
    while (DateTime.now().isBefore(deadline)) {
      final state = jsString(
        await controller.evaluateJavascript(
          source: "window.__nmResolveState || ''",
        ),
      );
      final resolved = jsString(
        await controller.evaluateJavascript(
          source: "window.__nmResolvedM3u8 || ''",
        ),
      );
      if (resolved.isNotEmpty &&
          (looksLikeDirectMedia(resolved) || resolved.contains('/media/'))) {
        return resolved;
      }
      if (state == 'done') {
        return resolved.isNotEmpty &&
                (looksLikeDirectMedia(resolved) || resolved.contains('/media/'))
            ? resolved
            : '';
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    return '';
  }

  /// 列表 HTML。服务端渲染的站不用等 WebView。允许转发的站源直连失败时由服务器把这一页取回来。
  /// 返回 null 表示这次没解析出来，调用方再走 WebView。空列表表示页面确实没有卡片。

  // --- cover: pic attrs / decrypt / defaults ---
  String _readRating(Element item, Element? link) {
    final sel = config.rating;
    if (sel == null || sel.isEmpty) return '0.0';
    final root = config.ratingFromThumb ? link : item;
    if (root == null) return '0.0';
    final text = _textOf(_query(root, sel));
    return text.isEmpty ? '0.0' : text;
  }

  String _readPic(Element? el) {
    if (el == null) return '';
    final attrPattern = _picAttrPattern;
    if (attrPattern != null) {
      for (final attr in el.attributes.entries) {
        if (!attrPattern.hasMatch(attr.key.toString())) continue;
        final value = _cleanPic(attr.value);
        if (value.isNotEmpty) return value;
      }
    }
    final names = <String>[
      if (attrPattern == null &&
          config.picAttr != null &&
          config.picAttr!.isNotEmpty)
        config.picAttr!,
      'data-original',
      'data-src',
      'z-image-loader-url',
      'x-image-loader-url',
      'src',
    ];
    for (final name in names) {
      final value = _cleanPic(el.attributes[name]);
      if (value.isNotEmpty) return value;
    }
    final style = el.attributes['style'];
    if (style != null) {
      final matched = RegExp(r'url\(([^)]+)\)').firstMatch(style);
      if (matched != null) {
        final fromStyle = _cleanPic(matched.group(1));
        if (fromStyle.isNotEmpty) return fromStyle;
      }
    }
    return '';
  }

  late final RegExp? _picAttrPattern = () {
    final raw = config.picAttr?.trim() ?? '';
    if (raw.length < 3 || !raw.startsWith('/') || !raw.endsWith('/')) {
      return null;
    }
    try {
      return RegExp(raw.substring(1, raw.length - 1), caseSensitive: false);
    } catch (_) {
      return null;
    }
  }();

  /// 部分主题的封面写在 `loadBannerDirect('https://...')` 脚本里。
  String _picFromItemHtml(String html) {
    if (html.isEmpty) return '';
    final banner = RegExp(r"loadBannerDirect\(\s*'([^']+)'").firstMatch(html);
    if (banner != null) {
      final value = _cleanPic(banner.group(1));
      if (value.isNotEmpty) return value;
    }
    return '';
  }

  static String _cleanPic(String? raw) {
    if (raw == null) return '';
    final value = raw.trim().replaceAll(RegExp(r'''^[`'"]+|[`'"]+$'''), '');
    if (value.isEmpty ||
        value.startsWith('blob:') ||
        value.startsWith('data:')) {
      return '';
    }
    return value;
  }

  static String _textOf(Element? el) {
    if (el == null) return '';
    return el.text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// 简云等站 img alt 常写成「片名封面图片」；标题选择器没命中时会误用整段 alt。
  static String _cleanTitle(String raw) {
    var title = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (title.endsWith('封面图片') && title.length > 4) {
      title = title.substring(0, title.length - 4).trim();
    }
    return title;
  }

  /// 配置的 [CssConfig.videoDefaults] 只填补空值与「不详」这类占位。
  Video withVideoDefaults(Video video) {
    final defaults = config.videoDefaults;
    if (defaults == null || defaults.isEmpty) return video;
    String? fill(String key, String? current) {
      final value = defaults[key]?.trim() ?? '';
      if (value.isEmpty) return current;
      final now = current?.trim() ?? '';
      if (now.isEmpty || now == '不详' || now == '0.0') return value;
      return current;
    }

    return video.copyWith(
      typeName: fill('typeName', video.typeName),
      vodArea: fill('vodArea', video.vodArea),
      vodLang: fill('vodLang', video.vodLang),
      vodScore: fill('vodScore', video.vodScore),
      vodVendor: fill('vodVendor', video.vodVendor),
      vodYear: fill('vodYear', video.vodYear),
    );
  }

  /// `picDecrypt` 站源：只给封面 URL 打标记，真正下载/解密在显示时由 [EncryptedCoverCacheManager] 懒加载，
  /// 列表不用等整页封面。[referer] 是这次打开列表的站点源。
  List<Video> attachDecryptedCovers(List<Video> videos, {String? referer}) {
    final key = config.picDecryptKey ?? '';
    final iv = config.picDecryptIv ?? '';
    if (!config.picDecrypt || key.isEmpty || iv.isEmpty) return videos;
    final marked = videos
        .map(
          (v) => v.copyWith(
            vodPic: markEncryptedCover(
              v.vodPic ?? '',
              key: key,
              iv: iv,
              referer: referer,
            ),
          ),
        )
        .toList();
    prefetchEncryptedCovers(marked.map((v) => v.vodPic));
    return marked;
  }

  /// 详情页地址。根路径 `/videos/1` 用站点源拼接，避免 `https://host/` + `/videos/1` 变成 `//videos`。

  Future<T> _withPage<T>(
    Future<T> Function(
      InAppWebViewController controller,
      HeadlessPageSession session,
    )
    action, {
    SpiderCancelToken? cancel,
  }) {
    cancel?.throwIfCancelled();
    return pool.withPage(action, profile: _profile);
  }

  static Object? jsonPath(Object? root, String path) {
    Object? node = root;
    for (final part in path.split('.')) {
      if (part.isEmpty) continue;
      if (node is Map) {
        node = node[part];
      } else if (node is List) {
        final index = int.tryParse(part);
        if (index == null || index < 0 || index >= node.length) return null;
        node = node[index];
      } else {
        return null;
      }
    }
    return node;
  }

  String _originOf(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return Vee.decodeSiteUrl(site.api);
    }
    return uri.origin;
  }

  void _logResolved(String pageUrl, String found, HeadlessPageSession session) {
    if (found.isEmpty) {
      debugPrint(
        '[stream] ${site.key} empty page=$pageUrl captured=${session.capturedMediaUrls}',
      );
      return;
    }
    debugPrint(
      '[stream] ${site.key} playable=$found captured=${session.capturedMediaUrls.length}',
    );
  }

  Future<List<Video>> withBaseUrls(
    Future<List<Video>> Function(String baseUrl) action,
  ) async {
    final hasPortal = SitePortal.of(site) != null;
    if (hasPortal) {
      final live = await SiteDomainResolver.resolve(site);
      if (live.isNotEmpty) {
        try {
          final list = await action(live);
          if (list.isNotEmpty) return list;
        } on CssSelectorException {
          rethrow;
        } on SpiderCancelled {
          rethrow;
        } catch (_) {}
        final refreshed = await SiteDomainResolver.refresh(site);
        if (refreshed != null && refreshed.isNotEmpty && refreshed != live) {
          return action(refreshed);
        }
      }
    }

    final primary = Vee.decodeSiteUrl(site.api);
    try {
      final list = await action(primary);
      if (list.isNotEmpty) return list;
    } on CssSelectorException {
      rethrow;
    } on SpiderCancelled {
      rethrow;
    } catch (_) {}

    final spare = Vee.decodeSiteUrl(site.spare);
    if (spare.isEmpty || spare == primary) return [];
    return action(spare);
  }

  static String _unescapeHtml(String raw) {
    return raw
        .replaceAll('&quot;', '"')
        .replaceAll('&#34;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>');
  }

  /// 把 `/media/xxx` 这类无后缀地址解析成真正带 `.m3u8` 的播放地址。
  Future<({String html, Uri finalUri})?> _loadListPage(
    String url,
    String referer, {
    required bool forSearch,
  }) async {
    ({String html, Uri finalUri}) view(
      ({String html, Uri finalUri, bool viaProxy}) page,
    ) => (html: page.html, finalUri: page.finalUri);

    final first = await _getHtml(url, referer);
    if (first == null) {
      if (!site.allowProxy) return null;
      final forced = await _getHtml(url, referer, forceProxy: true);
      return forced == null ? null : view(forced);
    }
    if (!site.allowProxy || first.viaProxy) return view(first);
    final parsed = parseListHtml(
      first.html,
      baseUrl: referer,
      forSearch: forSearch,
    );
    if (parsed.status == CssListStatus.invalidSelector) {
      throw CssSelectorException(site.key, parsed.selector ?? '');
    }
    if (parsed.status == CssListStatus.ok) return view(first);
    final forced = await _getHtml(url, referer, forceProxy: true);
    return forced == null ? view(first) : view(forced);
  }

  Future<({String html, Uri finalUri, bool viaProxy})?> _getHtml(
    String url,
    String referer, {
    bool forceProxy = false,
  }) async {
    if (url.isEmpty) return null;
    final fetched = await _fetchText(
      url,
      referer: referer,
      forceProxy: forceProxy,
    );
    if (fetched == null) {
      debugPrint('[css] http ${site.key} $url: empty');
      return null;
    }
    final code = fetched.statusCode;
    if (fetched.body.isEmpty || code < 200) return null;
    if (looksLikeBrowserChallenge(code, fetched.body)) {
      debugPrint('[css] challenge ${site.key} $code $url');
      return null;
    }
    if (code >= 500) return null;
    return (
      html: fetched.body,
      finalUri: fetched.finalUri,
      viaProxy: fetched.viaProxy,
    );
  }

  Future<({String body, Uri finalUri, int statusCode, bool viaProxy})?>
  _fetchText(
    String url, {
    required String referer,
    bool forceProxy = false,
    String accept =
        'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
    Duration receiveTimeout = const Duration(seconds: 12),
  }) async {
    final origin = Uri.tryParse(referer)?.origin ?? referer;
    final targetUri = Uri.tryParse(url);
    final cookie = targetUri == null ? '' : _profile.cookieHeaderFor(targetUri);
    final fetched = await UpstreamFetch.get(
      url,
      allowProxy: site.allowProxy,
      forceProxy: forceProxy,
      proxyNoticeKey: site.key,
      headers: {
        'user-agent': _profile.userAgent,
        if (cookie.isNotEmpty) 'cookie': cookie,
        'referer': origin.endsWith('/') ? origin : '$origin/',
        'accept': accept,
      },
      receiveTimeout: receiveTimeout,
    );
    if (fetched == null) return null;
    return (
      body: fetched.text,
      finalUri: fetched.finalUri,
      statusCode: fetched.statusCode,
      viaProxy: fetched.viaProxy,
    );
  }

  /// 403 / 429 / 503 且正文像验证页时，交给 WebView，不要把挑战页当空列表。
  static bool looksLikeBrowserChallenge(int statusCode, String body) {
    if (statusCode != 403 && statusCode != 429 && statusCode != 503) {
      return false;
    }
    final lower = body.toLowerCase();
    return lower.contains('captcha') ||
        lower.contains('cloudflare') ||
        lower.contains('cf-browser') ||
        lower.contains('just a moment') ||
        lower.contains('验证');
  }

  Element? _query(Element root, String selector) {
    if (selector.isEmpty) return null;
    try {
      return DomSelector.query(root, selector);
    } catch (_) {
      return null;
    }
  }

  Element? _pickElement(Element root, String selector) {
    if (selector.isEmpty) return null;
    if (_elementMatches(root, selector)) return root;
    final inner = _query(root, selector);
    if (inner != null) return inner;
    Element? node = root.parent;
    while (node != null) {
      if (_elementMatches(node, selector)) return node;
      node = node.parent;
    }
    return null;
  }

  bool _elementMatches(Element el, String selector) {
    final parent = el.parent;
    if (parent == null) return false;
    try {
      return DomSelector.queryAll(parent, selector).contains(el);
    } catch (_) {
      return false;
    }
  }

  static String pageUrl(String baseUrl, String href) {
    final value = href.trim();
    if (value.isEmpty ||
        value.startsWith('javascript:') ||
        value.startsWith('blob:') ||
        value.startsWith('data:')) {
      return '';
    }
    if (value.startsWith('http://') ||
        value.startsWith('https://') ||
        value.startsWith('/') ||
        value.startsWith('//')) {
      return absoluteUrl(baseUrl, value);
    }
    final prefix = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';
    return '$prefix$value';
  }

  static bool uriMatchesSearch(Uri target, Uri current) {
    String norm(String path) {
      final trimmed = path.replaceAll(RegExp(r'/+$'), '');
      return trimmed.isEmpty ? '/' : trimmed;
    }

    final currentPath = norm(current.path);
    final targetPath = norm(target.path);
    if (currentPath == targetPath || currentPath.startsWith('$targetPath/')) {
      return true;
    }
    if (target.query.isNotEmpty && current.query.contains(target.query)) {
      return true;
    }
    final parts = targetPath.split('/').where((e) => e.isNotEmpty).toList();
    final leaf = parts.isEmpty ? '' : parts.last;
    return leaf.isNotEmpty &&
        leaf != 'search' &&
        current.toString().contains(leaf);
  }

  static String absoluteUrl(String baseUrl, String raw) {
    final value = raw.trim();
    if (value.isEmpty ||
        value.startsWith('blob:') ||
        value.startsWith('data:')) {
      return '';
    }
    if (value.startsWith('//')) return 'https:$value';
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    final origin = Uri.tryParse(baseUrl)?.origin ?? baseUrl;
    if (value.startsWith('/')) return '$origin$value';
    final prefix = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';
    return '$prefix$value';
  }

  static String jsString(dynamic raw) {
    if (raw == null) return '';
    if (raw is String) {
      if (raw.length >= 2 &&
          ((raw.startsWith('"') && raw.endsWith('"')) ||
              (raw.startsWith("'") && raw.endsWith("'")))) {
        try {
          return jsonDecode(raw) as String;
        } catch (_) {
          return raw.substring(1, raw.length - 1);
        }
      }
      return raw;
    }
    return raw.toString();
  }

  static List<String> decodeStringList(String raw) {
    if (raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
    } catch (_) {}
    return [];
  }

  static bool looksLikeDirectMedia(String url) {
    final lower = url.toLowerCase();
    return lower.contains('.m3u8') ||
        lower.contains('.mp4') ||
        lower.contains('.flv') ||
        lower.contains('.mkv');
  }

  /// `https://jx.example/parse?url=https%3A%2F%2F...m3u8` 这类解析页包装：
  /// 路径本身不是媒体、查询参数里带直链时，取出参数里的真实地址。
  static String unwrapMediaParam(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasQuery) return url;
    if (looksLikeDirectMedia(uri.path)) return url;
    for (final value in uri.queryParameters.values) {
      if (value.startsWith('http') && looksLikeDirectMedia(value)) {
        return unwrapMediaParam(value);
      }
    }
    return url;
  }

  static String _escapeJs(String s) =>
      s.replaceAll(r'\', r'\\').replaceAll("'", r"\'");
}
