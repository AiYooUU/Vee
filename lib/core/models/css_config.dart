import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:vee/core/models/category.dart';
import 'package:vee_core/vee_core.dart';

part 'css_config.freezed.dart';
part 'css_config.g.dart';

/// 搜索翻页方式
enum SearchPaginationMode {
  /// 从分页链接 href 列表翻页
  linkHrefs,

  /// 解析最大页码后按模板拼 URL
  numberedPages,
}

/// 详情页线路抽取模式
enum PlaylistMode {
  /// 每个 panel 内含标题 + 列表
  panelsWithHeading,

  /// tabs 提供线路名，panels 平行对应
  tabsWithPanels,

  /// 详情页本身就是播放页，只有一条
  detailSelf,
}

@freezed
abstract class PlaylistConfig with _$PlaylistConfig {
  const factory PlaylistConfig({
    required PlaylistMode mode,

    /// panel / ul 选择器
    required String panel,

    /// 集数链接（相对 panel）
    required String link,

    /// panelsWithHeading：标题节点
    String? heading,

    /// tabsWithPanels：tab 选择器
    String? tab,

    /// tab 上取线路名的属性。`text` 表示用文本。默认 alt
    @Default('alt') String? tabNameAttr,

    /// 相对 tab 的线路名节点，优先于 [tabNameAttr]
    String? tabNameSelector,

    /// tab 上指向 panel id 的属性，例如 data-target
    String? tabTargetAttr,
  }) = _PlaylistConfig;

  factory PlaylistConfig.fromJson(Map<String, dynamic> json) =>
      _$PlaylistConfigFromJson(json);
}

/// 详情页上的简介、演职员、年份、站点自带评分。选择器相对整页。
class PageMetaConfig {
  const PageMetaConfig({
    this.content,
    this.actor,
    this.director,
    this.year,
    this.area,
    this.score,
  });

  final String? content;
  final String? actor;
  final String? director;
  final String? year;
  final String? area;
  final String? score;

  bool get isEmpty =>
      _empty(content) &&
      _empty(actor) &&
      _empty(director) &&
      _empty(year) &&
      _empty(area) &&
      _empty(score);

  static bool _empty(String? value) => value == null || value.trim().isEmpty;

  factory PageMetaConfig.fromJson(Map<String, dynamic> json) {
    String? read(String key) {
      final value = json[key]?.toString().trim() ?? '';
      return value.isEmpty ? null : value;
    }

    return PageMetaConfig(
      content: read('content'),
      actor: read('actor'),
      director: read('director'),
      year: read('year'),
      area: read('area'),
      score: read('score'),
    );
  }

  Map<String, dynamic> toJson() => {
    if (content != null) 'content': content,
    if (actor != null) 'actor': actor,
    if (director != null) 'director': director,
    if (year != null) 'year': year,
    if (area != null) 'area': area,
    if (score != null) 'score': score,
  };
}

/// 搜索走站点的 JSON 接口，而不是解析搜索结果页。
///
/// 字段路径用点号分隔，例如 `data.list`。模板占位符：`{base}` `{wd}` `{page}` `{id}`。
@freezed
abstract class SearchApiConfig with _$SearchApiConfig {
  const factory SearchApiConfig({
    /// 接口地址：`{base}` `{wd}` `{page}`
    required String url,

    /// `GET` 或 `POST`
    @Default('POST') String method,

    /// 请求体编码：`multipart`、`form`（x-www-form-urlencoded）或 `json`
    @Default('form') String bodyType,

    /// 请求体字段，值里可用 `{wd}` `{page}`
    Map<String, String>? body,

    /// 额外请求头，值里可用 `{base}`
    Map<String, String>? headers,

    /// 结果数组路径
    required String list,

    @Default('id') String id,
    @Default('title') String title,
    String? pic,
    String? year,
    String? content,

    /// 总页数路径；没有时只取第一页
    String? totalPages,

    /// 详情页地址：`{base}` `{id}`
    required String detailUrl,
  }) = _SearchApiConfig;

  factory SearchApiConfig.fromJson(Map<String, dynamic> json) =>
      _$SearchApiConfigFromJson(json);
}

/// 嵌入 sites.json 的抓取配置。选择器默认是 CSS，以 `/`、`./` 或 `xpath:` 开头时按 XPath 解析。
@freezed
abstract class CssConfig with _$CssConfig {
  const CssConfig._();

  const factory CssConfig({
    /// 分类页 URL：`{base}` `{id}` `{page}` `{-page}` `{/page}`
    required String categoryUrl,

    /// 第 1 页。空则用 [categoryUrl]。`{-page}`、`{/page}` 在第 1 页为空。
    String? categoryFirstUrl,

    /// 分类 id 为 `/` 时的首页：`{base}`
    String? homeUrl,

    /// 搜索首页：`{base}` `{wd}`
    required String searchUrl,

    /// 搜索分页（numberedPages）：`{base}` `{wd}` `{page}`
    String? searchPageUrl,

    /// 分类列表项
    required String listItem,

    /// 搜索列表项；空则用 listItem
    String? searchListItem,

    /// 相对列表项的封面节点。可以是 `a`，也可以和列表项是同一个节点。
    required String thumb,

    /// 链接节点。空则用 [thumb]。支持列表项自身、子孙或最近的祖先。
    String? link,

    /// 标题节点（相对列表项），取文本。空则用链接的 title，再退到 img alt。
    String? titleSelector,

    /// 封面节点（相对列表项）。空则从链接上读。
    String? picSelector,

    /// 封面属性。空则依次尝试 data-original、data-src、z-image-loader-url、x-image-loader-url、src。
    /// 写成 `/正则/` 时按属性名匹配，例如 `/^\w+-image-loader-url$/`。
    String? picAttr,

    /// 封面是 AES-CBC（无填充）加密的图片，需配合 [picDecryptKey] / [picDecryptIv]。
    @Default(false) bool picDecrypt,

    /// AES key（16/24/32 字节 UTF-8 文本）
    String? picDecryptKey,

    /// AES iv（16 字节 UTF-8 文本）
    String? picDecryptIv,

    /// 相对列表项的日期 / 年份节点，取文本写入 vodYear。
    String? yearSelector,

    /// 列表与搜索结果缺省的展示字段：typeName、vodArea、vodLang、vodScore、vodVendor、vodYear。
    Map<String, String>? videoDefaults,

    /// 卡片上的稳定键。没有 href 时写成点击播放地址。
    String? keyAttr,
    String? rating,
    @Default(false) bool ratingFromThumb,
    String? status,

    /// 详情页就绪
    required String detailReady,
    required PlaylistConfig playlist,
    @Default('#playleft iframe') String playIframe,

    /// 播放地址里要额外认的片段，例如 `/media/`。`.m3u8` 始终会认。
    String? mediaHint,

    /// 详情页没有播放器时（合集 / 汇总页），跟进这些链接，把各页的播放器合并成一个播放列表。
    /// 只跟同域链接。
    String? detailFollowLinks,

    /// 链接文本包含该词的优先跟进；有命中时忽略其它链接。
    String? detailFollowPrefer,

    /// 链接文本包含该词的跳过。
    String? detailFollowSkip,

    /// 直链 Referer，按 CDN 主机名匹配。键是主机片段，`*` 表示其余地址。
    /// 值可以是完整 URL，或 `{origin}` / `{page}` / `{base}`。`-` 表示不发送。
    /// 未命中时用播放页域名。
    Map<String, String>? playReferer,

    /// `clickCard`：列表没有详情链接，打开首页后按分类按钮和卡片播放。
    @Default('') String playAction,

    /// 分类按钮。`{id}` 会换成分类 id。id 为 `/` 或 `all` 时不点。
    String? categoryButton,

    /// 翻页按钮，文本等于页码。
    String? pageButton,

    /// 相对卡片，要点击才会打开详情的节点。
    String? openTarget,

    /// 详情里的播放按钮。
    String? playButton,

    /// clickCard 站内搜索：输入框选择器，例如 `#searchInput`。
    String? searchInput,

    /// clickCard 站内搜索：提交按钮，例如 `#searchSubmitBtn`。
    String? searchSubmit,

    @Default(SearchPaginationMode.linkHrefs)
    SearchPaginationMode searchPagination,
    String? searchPageLinks,

    /// 末页节点。有 href 时从地址里取页码；文本是 `1/9` 时取斜杠后面的总页数。
    String? searchLastPageLink,
    @Default(5) int searchMaxPages,

    /// 设置后搜索走 JSON 接口，忽略 searchUrl 等页面搜索配置。
    SearchApiConfig? searchApi,

    /// 详情页简介 / 演职员 / 年份 / 站点评分。分组 JSON 的 `detail` 会填到这里。
    PageMetaConfig? meta,
  }) = _CssConfig;

  factory CssConfig.fromJson(Map<String, dynamic> json) =>
      _$CssConfigFromJson(flattenCssConfig(json));

  String effectiveListSelector({required bool forSearch}) =>
      forSearch ? (searchListItem ?? listItem) : listItem;

  String buildCategoryUrl({
    required String baseUrl,
    required Category category,
    required String page,
  }) {
    return fillTemplate(
      categoryTemplate(category, page),
      baseUrl: baseUrl,
      categoryId: category.id,
      page: page,
    );
  }

  /// 选出这一页实际使用的模板，尚未替换占位符。
  String categoryTemplate(Category category, String page) {
    final pageNum = int.tryParse(page) ?? 1;
    final firstOverride = category.url.trim();
    final pageOverride = category.pageUrl.trim();
    if (pageNum <= 1 && firstOverride.isNotEmpty) return firstOverride;
    if (pageNum > 1 && pageOverride.isNotEmpty) return pageOverride;
    if (pageNum <= 1 &&
        category.id == '/' &&
        homeUrl != null &&
        homeUrl!.isNotEmpty) {
      return homeUrl!;
    }
    if (pageNum <= 1 &&
        categoryFirstUrl != null &&
        categoryFirstUrl!.isNotEmpty) {
      return categoryFirstUrl!;
    }
    return categoryUrl;
  }

  /// 这一页没有独立地址时返回 true，调用方应停止翻页。
  bool categoryPageRepeatsFirst({
    required String baseUrl,
    required Category category,
    required String page,
  }) {
    final pageNum = int.tryParse(page) ?? 1;
    if (pageNum <= 1) return false;
    if (category.id == '/' && category.pageUrl.trim().isEmpty) return true;
    final tpl = categoryTemplate(category, page);
    final hasPageToken =
        tpl.contains('{page}') ||
        tpl.contains('{-page}') ||
        tpl.contains('{/page}');
    if (!hasPageToken) return true;
    final first = buildCategoryUrl(
      baseUrl: baseUrl,
      category: category,
      page: '1',
    );
    final next = buildCategoryUrl(
      baseUrl: baseUrl,
      category: category,
      page: page,
    );
    return first == next;
  }

  static String fillTemplate(
    String tpl, {
    required String baseUrl,
    required String categoryId,
    required String page,
  }) {
    final pageNum = int.tryParse(page) ?? 1;
    final dash = pageNum <= 1 ? '' : '-$pageNum';
    final slash = pageNum <= 1 ? '' : '/$pageNum';
    return tpl
        .replaceAll('{base}', siteBase(baseUrl))
        .replaceAll('{id}', categoryId)
        .replaceAll('{-page}', dash)
        .replaceAll('{/page}', slash)
        .replaceAll('{page}', '$pageNum');
  }

  /// 模板里的 `{base}` 自带斜杠。源地址末尾如果也有 `/`，拼出来会变成 `//new`，站点返回 404。
  static String siteBase(String baseUrl) =>
      baseUrl.replaceFirst(RegExp(r'/+$'), '');

  String buildSearchUrl({required String baseUrl, required String keyword}) {
    return searchUrl
        .replaceAll('{base}', siteBase(baseUrl))
        .replaceAll('{wd}', _encodeSearchKeyword(searchUrl, keyword));
  }

  String buildSearchPageUrl({
    required String baseUrl,
    required String keyword,
    required int page,
  }) {
    final tpl = searchPageUrl;
    if (tpl == null || tpl.isEmpty) {
      throw StateError('searchPageUrl is required for numberedPages');
    }
    return tpl
        .replaceAll('{base}', siteBase(baseUrl))
        .replaceAll('{wd}', _encodeSearchKeyword(tpl, keyword))
        .replaceAll('{page}', '$page');
  }

  /// path 里的 `{wd}` 用 encodeComponent（空格→%20）；query 里用 encodeQueryComponent。
  static String _encodeSearchKeyword(String template, String keyword) {
    final before = template.split('{wd}').first;
    final inQuery = before.contains('?');
    return inQuery
        ? Uri.encodeQueryComponent(keyword)
        : Uri.encodeComponent(keyword);
  }
}
