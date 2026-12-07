import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:vee/core/models/category.dart';
import 'package:vee/core/models/css_config.dart';

part 'site.freezed.dart';
part 'site.g.dart';

@freezed
abstract class Site with _$Site {
  const Site._();

  const factory Site({
    required String key,
    required String name,
    required String api,
    required String url,
    required String spare,
    required int isUsing,

    /// 普通分类。与 [catPrivate] 一并作为配置分类；CMS 两者都空时从 `?ac=list` 拉。
    @Default(<Category>[]) List<Category> catnml,

    /// 私密分类（常与 [isPrivate] 站源一起用）。旧线路写在 `cato18`。
    /// 与 [catnml] 同等对待：可单独配置，也可在 CMS 上省略改由接口拉取。
    @JsonKey(readValue: _readCatPrivate)
    @Default(<Category>[])
    List<Category> catPrivate,
    required String skipAd,
    required String playUrl,
    @JsonKey(readValue: _readSpider) required String spider,

    /// 线路声明的私密站源：历史/收藏自动进入私密页，不影响站源可见性。
    /// 旧线路用 `minion` 表示同一件事。
    @JsonKey(name: 'private', readValue: _readPrivate)
    @Default(false)
    bool isPrivate,

    /// 发布页地址（base64 或明文），域名失效时从这里找新域名。
    @Default('') String portal,

    /// 判断新域名可用的首页特征，字符串（逗号分隔）或数组。
    @JsonKey(readValue: _readProbe) @Default(<String>[]) List<String> portalProbe,

    /// 直连失败时允许经自建服务端转发；未声明时跟随 [isPrivate]。
    @JsonKey(readValue: _readAllowProxy) @Default(false) bool allowProxy,

    /// 封面按原始宽高比一行一张展示；未声明时跟随 [isPrivate]。
    @JsonKey(readValue: _readWideCover) @Default(false) bool wideCover,

    /// CMS 封面请求带上接口源站的 Referer（防盗链图床）；未声明时跟随 [isPrivate]。
    @JsonKey(readValue: _readCoverReferer) @Default(false) bool coverReferer,
    @Default(false) bool isHomeSite,
    @Default(false) bool searchable,

    /// 用户是否启用该站源（本地偏好，默认全部使用）
    @Default(true) bool enabled,

    /// Css（Headless Web）抓取配置；spider=Css 时必填。旧线路写在 `xpath`。
    @JsonKey(readValue: _readCss) CssConfig? css,
  }) = _Site;

  factory Site.fromJson(Map<String, dynamic> json) => _$SiteFromJson(json);

  /// 苹果 CMS 接口站源，支持 `?ac=detail` 拉取最新选集。
  bool get isCms => spider.toLowerCase() == 'cms';

  /// 站源名里 `|` 后面是备注，界面只显示前半段。
  String get displayName {
    final head = name.split('|').first.trim();
    return head.isEmpty ? name : head;
  }
}

Object? _readAllowProxy(Map<dynamic, dynamic> json, String key) =>
    _readPrivateFlag(json, key);

Object? _readWideCover(Map<dynamic, dynamic> json, String key) =>
    _readPrivateFlag(json, key);

Object? _readCoverReferer(Map<dynamic, dynamic> json, String key) =>
    _readPrivateFlag(json, key);

/// `private` 未写时，旧线路的 `minion` 同样表示私密站源。
Object? _readPrivateFlag(Map<dynamic, dynamic> json, String key) =>
    json[key] ?? json['private'] ?? json['minion'];

Object? _readPrivate(Map<dynamic, dynamic> json, String key) =>
    json[key] ?? json['minion'];

Object? _readCatPrivate(Map<dynamic, dynamic> json, String key) =>
    json[key] ?? json['cato18'];

Object? _readCss(Map<dynamic, dynamic> json, String key) =>
    json[key] ?? json['xpath'];

/// 旧线路的 spider 名是 `Xpath`，选择器已经并进 Css。
Object? _readSpider(Map<dynamic, dynamic> json, String key) {
  final raw = json[key]?.toString() ?? '';
  if (raw.toLowerCase() == 'xpath') return 'Css';
  return json[key];
}

// ignore: unused_element
CssConfig? _cssFromJson(Map<String, dynamic> json) {
  final raw = _readCss(json, 'css');
  if (raw is! Map) return null;
  return CssConfig.fromJson(Map<String, dynamic>.from(raw));
}

Object? _readProbe(Map<dynamic, dynamic> json, String key) {
  final raw = json[key];
  if (raw is String) {
    return raw
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
  return raw;
}

@freezed
abstract class Sites with _$Sites {
  const factory Sites({@Default([]) List<Site> sites}) = _Sites;

  factory Sites.fromJson(Map<String, dynamic> json) => _$SitesFromJson(json);
}
