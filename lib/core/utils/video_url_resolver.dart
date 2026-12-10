import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/css_config.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/spiders/spider.dart';
import 'package:vee/core/utils/http.dart';
import 'package:vee/core/utils/m3u8_cache_manager.dart';
import 'package:vee/core/utils/site_domain_resolver.dart';
import 'package:vee/core/utils/site_portal.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/core/utils/spider_manager.dart';
import 'package:vee/core/utils/video_ad_manager.dart';

/// 解析可播放地址
///
/// 优先本地去广告缓存，否则走去广告逻辑。
class VideoUrlResolver {
  VideoUrlResolver._();

  /// 播放请求头。
  ///
  /// 多数直链 CDN（尤其 .mp4）会校验 Referer/Origin，缺了会直接 403。
  /// [mediaUrl] 播放页地址；[resolvedMediaUrl] 解析后的 CDN 直链（可选）。
  /// 这些 CDN 用随机 Chrome UA 容易 403。Referer 不写死，看站源的 playReferer。
  static const _playerFirefoxUa =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:125.0) '
      'Gecko/20100101 Firefox/125.0';

  static Map<String, String> httpHeaders({
    Site? site,
    String? mediaUrl,
    String? resolvedMediaUrl,
  }) {
    final resolved = resolvedMediaUrl ?? '';
    final needsPlayer = resolved.isNotEmpty && _needsPlayerReferer(resolved);

    // <video> 拉直链不会带 Origin；带了反而被抖音 CDN 拒。
    final headers = <String, String>{
      'User-Agent': needsPlayer ? _playerFirefoxUa : Vee.getRandomUA(),
      'Accept': '*/*',
    };

    final referer = _resolveReferer(
      site: site,
      mediaUrl: mediaUrl,
      resolvedMediaUrl: resolvedMediaUrl,
    );
    if (referer != null) {
      headers['Referer'] = referer;
    }

    return headers;
  }

  /// 站源 [CssConfig.playReferer] 命中时用配置。
  /// 否则用播放页域名，再回退站源 url/api。绝不把 CDN 直链域名当成 Referer。
  static String? _resolveReferer({
    Site? site,
    String? mediaUrl,
    String? resolvedMediaUrl,
  }) {
    final ruled = _refererFromSite(
      site,
      mediaUrl: mediaUrl,
      resolvedMediaUrl: resolvedMediaUrl,
    );
    if (ruled != null) return ruled.isEmpty ? null : ruled;

    if (mediaUrl != null &&
        mediaUrl.isNotEmpty &&
        !_looksLikeDirectMedia(mediaUrl)) {
      final origin = _originOf(mediaUrl);
      if (origin != null) return '$origin/';
    }

    if (site != null) {
      for (final raw in [site.url, site.api, site.spare]) {
        final decoded = Vee.decodeSiteUrl(raw);
        if (decoded.isEmpty) continue;
        final origin = _originOf(decoded);
        if (origin != null) {
          return '$origin/';
        }
      }
    }

    return null;
  }

  /// 命中站源规则时返回 Referer；`''` 表示明确不发送。未命中返回 null，走默认。
  static String? _refererFromSite(
    Site? site, {
    String? mediaUrl,
    String? resolvedMediaUrl,
  }) {
    final rules = site?.css?.playReferer;
    if (rules == null || rules.isEmpty) return null;

    final host = Uri.tryParse(resolvedMediaUrl ?? '')?.host.toLowerCase() ?? '';
    String? wildcard;
    String? bestKey;
    String? bestValue;
    for (final entry in rules.entries) {
      final key = entry.key.trim().toLowerCase();
      if (key.isEmpty || key == '*') {
        wildcard ??= entry.value;
        continue;
      }
      if (host.isNotEmpty &&
          host.contains(key) &&
          (bestKey == null || key.length > bestKey.length)) {
        bestKey = key;
        bestValue = entry.value;
      }
    }
    final raw = (bestValue ?? wildcard)?.trim();
    if (raw == null) return null;
    if (raw == '-' || raw.isEmpty) return '';
    return _expandReferer(raw, site: site, mediaUrl: mediaUrl);
  }

  static String _expandReferer(String raw, {Site? site, String? mediaUrl}) {
    final page =
        (mediaUrl != null &&
            mediaUrl.isNotEmpty &&
            !_looksLikeDirectMedia(mediaUrl))
        ? mediaUrl
        : '';
    final origin = page.isNotEmpty ? _originOf(page) : _siteOrigin(site);
    final base = _siteOrigin(site) ?? origin ?? '';
    return raw
        .replaceAll(
          '{page}',
          page.isNotEmpty ? page : (origin == null ? '' : '$origin/'),
        )
        .replaceAll('{origin}', origin == null ? '' : '$origin/')
        .replaceAll(
          '{base}',
          base.isEmpty ? '' : (base.endsWith('/') ? base : '$base/'),
        );
  }

  static String? _siteOrigin(Site? site) {
    if (site == null) return null;
    for (final raw in [site.url, site.api, site.spare]) {
      final decoded = Vee.decodeSiteUrl(raw);
      if (decoded.isEmpty) continue;
      final origin = _originOf(decoded);
      if (origin != null) return origin;
    }
    return null;
  }

  static bool _needsPlayerReferer(String mediaUrl) {
    final host = Uri.tryParse(mediaUrl)?.host.toLowerCase() ?? '';
    return host.contains('douyinvod.com') ||
        host.contains('byteimg.com') ||
        host.contains('bytevcloud.com') ||
        host.contains('douyin.com');
  }

  static String? _originOf(String url) {
    try {
      final uri = Uri.parse(url);
      if (uri.scheme.isEmpty || uri.host.isEmpty) return null;
      return '${uri.scheme}://${uri.host}';
    } catch (_) {
      return null;
    }
  }

  static Future<String> resolve({
    required Site site,
    required Video video,
    required PlayUrl playUrl,
    required bool skipAd,
    SpiderCancelToken? cancel,
  }) async {
    var videoPlayUrl = playUrl.url;
    var effectivePlayUrl = playUrl;

    // 下载管理传入的本地文件不能再走网页解析或去广告缓存，
    // 否则会按集名命中旧的在线 playlist，看起来仍在线播放。
    if (isLocalPlayback(videoPlayUrl)) {
      return _toPlayableUri(videoPlayUrl);
    }

    // 目录里已经换过域名时，先把旧地址指过去，避免历史里的域名再失败一次。
    videoPlayUrl = SiteDomainResolver.alignToCatalog(site, videoPlayUrl);
    effectivePlayUrl = PlayUrl(name: playUrl.name, url: videoPlayUrl);

    // 非直链时交给 Spider 解析真实播放地址；
    // 不需要的站源实现返回空字符串即可（无硬编码 rule）。
    if (!_looksLikeDirectMedia(videoPlayUrl)) {
      final spider = instance(site.spider, site);
      var real =
          await spider?.getPlayableUrlFromPage(videoPlayUrl, cancel: cancel) ??
          '';
      if (real.isEmpty && SitePortal.of(site) != null) {
        cancel?.throwIfCancelled();
        final refreshed = await SiteDomainResolver.refresh(site);
        if (refreshed != null && refreshed.isNotEmpty) {
          final next = SiteDomainResolver.alignToCatalog(site, playUrl.url);
          if (next.isNotEmpty && next != videoPlayUrl) {
            videoPlayUrl = next;
            real =
                await spider?.getPlayableUrlFromPage(next, cancel: cancel) ??
                '';
          }
        }
      }
      if (real.isNotEmpty) {
        videoPlayUrl = real;
        effectivePlayUrl = PlayUrl(name: playUrl.name, url: real);
      }
    }

    // 未开启去广告，直接返回原始播放地址
    if (!skipAd) return videoPlayUrl;

    // 获取本地缓存地址
    final path = await M3u8CacheManager().getM3u8CachePath(
      video,
      effectivePlayUrl,
    );
    if (path.isNotEmpty) {
      return _toPlayableUri(path);
    }

    // 调用去广告逻辑
    final processed = await VideoAdManager().removeVideoAds(
      site,
      video,
      effectivePlayUrl,
    );
    return _toPlayableUri(processed);
  }

  /// 该地址是否要先交给 Spider 打开网页解析出真实媒体地址。
  static bool needsPageResolve(Site site, String url) =>
      !_looksLikeDirectMedia(url);

  static bool _looksLikeDirectMedia(String url) {
    final lower = url.toLowerCase();
    return lower.contains('.m3u8') ||
        lower.contains('.mp4') ||
        lower.contains('.flv') ||
        lower.contains('.mkv');
  }

  static bool _looksLikeHttpPage(String url) {
    final value = url.trim().toLowerCase();
    return value.startsWith('http://') || value.startsWith('https://');
  }

  /// 返回可播放地址
  static String _toPlayableUri(String path) {
    if (path.startsWith('file://') || path.startsWith('http')) {
      return path;
    }
    return 'file://$path';
  }

  /// 是否是网络地址
  static bool isRemoteUrl(String url) =>
      url.startsWith('http://') || url.startsWith('https://');

  /// 已经落在本机的播放列表或视频。`/storage/...` 与 `file://` 都算。
  static bool isLocalPlayback(String url) {
    final value = url.trim();
    if (value.startsWith('file://')) return true;
    return value.startsWith('/') && !value.startsWith('//');
  }

  /// 格式化输出播放列表
  /// [site] 站源
  /// [video] 视频
  /// [updatePlayUrl] 是否需要更新播放列表
  static Future<Map<String, List<PlayUrl>>> formatPlayUrlList(
    Site site,
    Video video, {
    bool updatePlayUrl = false,
    SpiderCancelToken? cancel,
  }) async {
    Map<String, List<PlayUrl>> result = {};
    dynamic finalResult;
    late Response<dynamic> response;
    try {
      String? vodPlayUrl = video.vodPlayUrl;

      // 列表接口（ac=detail 不带 ids）经常没有 vod_play_url。
      // 创享这类站要点进 `ac=detail&ids=` 才有播放地址。
      final needDetail =
          site.isCms &&
          (updatePlayUrl || vodPlayUrl == null || vodPlayUrl.isEmpty);
      if (needDetail) {
        Http().changeBaseUrl(Vee.decodeSiteUrl(site.api));
        try {
          response = await Http().get(path: '?ac=detail&ids=${video.vodId}');
        } on DioException {
          if (site.spare.isNotEmpty) {
            Http().changeBaseUrl(Vee.decodeSiteUrl(site.spare));
            response = await Http().get(path: '?ac=detail&ids=${video.vodId}');
          }
        }

        if (response.data is String) {
          finalResult = jsonDecode(response.data);
        } else {
          finalResult = response.data;
        }
        final detail = Videos.fromJsonWithKey(finalResult, "list").list;
        if (detail.isEmpty) return {};
        vodPlayUrl = detail.first.vodPlayUrl;
      }

      // 播放列表为空直接返回空的格式化列表
      if (vodPlayUrl == null || vodPlayUrl.isEmpty) return {};
      vodPlayUrl = SiteDomainResolver.alignToCatalog(site, vodPlayUrl);

      // 根据站源规则格式化播放列表
      switch (site.playUrl) {
        case 'rule0':
          result = _formatRule0(site, vodPlayUrl);
          break;
        case 'rule1':
          result = _formatRule1(site, vodPlayUrl);
          break;
        case 'rule2':
          result = _formatRule2(site, vodPlayUrl);
          break;
        case 'rule3':
        case 'rule4':
          // 本地走 Spider.extractPlayUrlFromDetailPage；网络走服务端 extract
          result = await _formatViaExtract(site, vodPlayUrl, cancel: cancel);
          // 自定义 token（如 lxyy://）不是站点域名，失败时扫发布页也换不出新地址，
          // 还会误弹「当前地址不可用」。只对 http(s) 详情页做门户刷新。
          if (result.isEmpty &&
              SitePortal.of(site) != null &&
              _looksLikeHttpPage(vodPlayUrl)) {
            cancel?.throwIfCancelled();
            final refreshed = await SiteDomainResolver.refresh(site);
            if (refreshed != null && refreshed.isNotEmpty) {
              final next = SiteDomainResolver.alignToCatalog(site, vodPlayUrl);
              if (next.isNotEmpty && next != vodPlayUrl) {
                vodPlayUrl = next;
                result = await _formatViaExtract(
                  site,
                  vodPlayUrl,
                  cancel: cancel,
                );
              }
            }
          }
          break;
        default:
          result = _formatRuleDefault(site, vodPlayUrl);
      }
    } catch (e) {
      return {};
    }
    return result;
  }

  /// 默认规则
  /// `线路$$$线路` + `名称$地址#名称$地址` 的常见 CMS 格式
  static Map<String, List<PlayUrl>> _formatRuleDefault(
    Site site,
    String unformattedPlayUrl,
  ) {
    final result = <String, List<PlayUrl>>{};
    final groups = unformattedPlayUrl
        .split("\$\$\$")
        .where((item) => item.trim().isNotEmpty)
        .toList();
    if (groups.length <= 1) {
      result[site.name] = _cmsEpisodes(groups.isEmpty ? '' : groups.first);
      return result;
    }

    for (var i = 0; i < groups.length; i++) {
      final episodes = _cmsEpisodes(groups[i]);
      if (episodes.isEmpty) continue;
      result['线路${i + 1}'] = episodes;
    }
    return result;
  }

  static List<PlayUrl> _cmsEpisodes(String group) {
    return group
        .split("#")
        .where((item) => item.trim().isNotEmpty)
        .map(
          (item) => PlayUrl(
            name: item.split("\$").first.trim(),
            url: item.split("\$").last.trim(),
          ),
        )
        .where((item) => item.url.isNotEmpty)
        .toList();
  }

  /// 规则0
  /// 量子、非凡
  static Map<String, List<PlayUrl>> _formatRule0(
    Site site,
    String unformattedPlayUrl,
  ) {
    Map<String, List<PlayUrl>> result = {};

    String m3u8String = unformattedPlayUrl.split("\$\$\$").last;
    List<String> m3u8s = m3u8String.split("#");

    result[site.name] = m3u8s
        .map(
          (item) => PlayUrl(
            name: item.split("\$").first.trim(),
            url: item.split("\$").last.trim(),
          ),
        )
        .toList();

    return result;
  }

  /// 规则1
  /// 魔都
  static Map<String, List<PlayUrl>> _formatRule1(
    Site site,
    String unformattedPlayUrl,
  ) {
    Map<String, List<PlayUrl>> result = {};

    List<String> m3u8s = unformattedPlayUrl
        .split("#")
        .where((item) => item.isNotEmpty)
        .toList();

    result[site.name] = m3u8s
        .map(
          (item) => PlayUrl(
            name: item.split("\$").first.trim(),
            url: item.split("\$").last.trim(),
          ),
        )
        .toList();

    return result;
  }

  /// 规则2
  /// 茅台
  static Map<String, List<PlayUrl>> _formatRule2(
    Site site,
    String unformattedPlayUrl,
  ) {
    Map<String, List<PlayUrl>> result = {};

    String m3u8String = unformattedPlayUrl.split("\$\$\$").first;
    List<String> m3u8s = m3u8String
        .split("#")
        .where((item) => item.isNotEmpty)
        .toList();

    result[site.name] = m3u8s
        .map(
          (item) => PlayUrl(
            name: item.split("\$").first.trim(),
            url: item.split("\$").last.trim(),
          ),
        )
        .toList();

    return result;
  }

  /// 规则3/4：Spider 解析详情页线路
  static Future<Map<String, List<PlayUrl>>> _formatViaExtract(
    Site site,
    String unformattedPlayUrl, {
    SpiderCancelToken? cancel,
  }) async {
    final spider = instance(site.spider, site);
    final extracted =
        await spider?.extractPlayUrlFromDetailPage(
          unformattedPlayUrl,
          cancel: cancel,
        ) ??
        '';
    if (extracted.isEmpty) return {};
    return _parseExtractedLineGroups(extracted);
  }

  /// 解析 extract 返回的 `线路#url$$$...|||...` 字符串
  static Map<String, List<PlayUrl>> _parseExtractedLineGroups(String raw) {
    final Map<String, List<PlayUrl>> result = {};
    final List<String> lineGroups = raw.split('|||');

    for (final group in lineGroups) {
      final String groupTrim = group.trim();
      if (groupTrim.isEmpty) continue;

      final List<String> itemParts = groupTrim.split('\$\$\$');
      final List<String> urlList = [];
      String? lineName;

      for (final part in itemParts) {
        final String partTrim = part.trim();
        if (partTrim.isEmpty) continue;

        final int hashIndex = partTrim.indexOf('#');
        if (hashIndex <= 0 || hashIndex >= partTrim.length - 1) continue;

        final String name = partTrim.substring(0, hashIndex);
        final String url = partTrim.substring(hashIndex + 1);
        lineName ??= name;
        urlList.add(url);
      }

      if (lineName == null || urlList.isEmpty) continue;

      result[lineName] = urlList
          .asMap()
          .entries
          .map((entry) => PlayUrl(name: '第${entry.key + 1}集', url: entry.value))
          .toList();
    }

    _dropCoveredGenericLines(result);
    return result;
  }

  static const _genericLineNames = {
    '播放',
    'play',
    'default',
    '默认',
    '默认线路',
    '播放线路',
  };

  /// 「播放」这类没名字的默认线路，如果每一集都能在另一条具名线路里找到，就去掉。
  static void _dropCoveredGenericLines(Map<String, List<PlayUrl>> lines) {
    final names = lines.keys.toList();
    for (final name in names) {
      if (!_genericLineNames.contains(name.trim().toLowerCase())) continue;
      final mine = lines[name]!.map((e) => _lineIdentity(e.url)).toSet();
      if (mine.isEmpty) continue;
      final covered = names.any((other) {
        if (other == name) return false;
        if (_genericLineNames.contains(other.trim().toLowerCase())) {
          return false;
        }
        final theirs = lines[other]!.map((e) => _lineIdentity(e.url)).toSet();
        return mine.every(theirs.contains);
      });
      if (covered) lines.remove(name);
    }
  }

  static String _lineIdentity(String url) {
    final trimmed = url.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.host.isEmpty) return trimmed;
    var path = uri.path;
    if (path.length > 1 && path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    return '${uri.host.toLowerCase()}$path';
  }
}
