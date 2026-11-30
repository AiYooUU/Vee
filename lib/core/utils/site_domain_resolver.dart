import 'dart:convert';

import 'package:flutter/foundation.dart' show ValueNotifier, debugPrint;
import 'package:html/parser.dart' as html_parser;
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/models/favorite.dart';
import 'package:vee/core/models/history.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/utils/db.dart';
import 'package:vee/core/utils/site_catalog_store.dart';
import 'package:vee/core/utils/site_portal.dart';
import 'package:vee/core/utils/upstream_fetch.dart';
import 'package:vee/core/utils/vee.dart';

/// 从发布页捞出镜像域名，探测可用后写回站源 api/url/spare。
class SiteDomainResolver {
  SiteDomainResolver._();

  static const lookupNotice = '当前地址不可用，正在查找可用线路';

  /// 开始访问发布页时 +1，供界面提示 [lookupNotice]。
  static final ValueNotifier<int> lookupTick = ValueNotifier(0);

  static final Map<String, _CachedBase> _cache = {};
  static final Map<String, Future<String?>> _inflight = {};

  /// 返回当前缓存的站点根地址。
  ///
  /// 信任本地已写入的 api（发布页成功后会 persist），不在这里探测、也不打发布页，
  /// 避免每次列表/搜索都先等发布页。失效时由调用方 [refresh] 再扫发布页。
  static Future<String> resolve(Site site) async {
    final primary = _norm(Vee.decodeSiteUrl(site.api));
    final spare = _norm(Vee.decodeSiteUrl(site.spare));

    final cached = _cache[site.key];
    if (cached != null &&
        DateTime.now().isBefore(cached.until) &&
        cached.base.isNotEmpty) {
      return cached.base;
    }

    if (primary.isNotEmpty) {
      _remember(site.key, primary);
      return primary;
    }
    if (spare.isNotEmpty) {
      _remember(site.key, spare);
      return spare;
    }
    return '';
  }

  /// 列表、搜索、历史或收藏播放失败时再从发布页扫一遍。
  /// 成功则写回本地 api，并改写该站历史和收藏里的旧域名。
  static Future<String?> refresh(Site site) {
    final pending = _inflight[site.key];
    if (pending != null) return pending;
    final future = _refresh(site);
    _inflight[site.key] = future;
    future.whenComplete(() => _inflight.remove(site.key));
    return future;
  }

  static Future<String?> _refresh(Site site) async {
    _cache.remove(site.key);
    final portal = SitePortal.of(site);
    if (portal == null || portal.isEmpty) return null;
    lookupTick.value++;
    final primary = _norm(Vee.decodeSiteUrl(site.api));
    final spare = _norm(Vee.decodeSiteUrl(site.spare));
    final discovered = await _discoverFromPortal(portal);
    for (final base in discovered) {
      if (base == primary || base == spare) {
        // 发布页仍指向旧域名时，先探针确认是否又活了
        if (!await _probe(site, base)) continue;
        _remember(site.key, base);
        return base;
      }
      if (await _probe(site, base)) {
        await _persist(site, base, previous: primary);
        await _rewriteHistories(site, base, previous: primary);
        await _rewriteFavorites(site, base, previous: primary);
        _remember(site.key, base);
        debugPrint('[portal] refresh ${site.key} -> $base');
        return base;
      }
    }
    return null;
  }

  static void _remember(String key, String base) {
    _cache[key] = _CachedBase(
      base: base,
      // 信任本地写入的域名，直到业务失败触发 refresh
      until: DateTime.now().add(const Duration(days: 7)),
    );
  }

  static Future<void> _persist(
    Site site,
    String working, {
    required String previous,
  }) async {
    final encoded = Vee.encodeSiteUrl(working);
    final spareEncoded = previous.isNotEmpty && previous != working
        ? Vee.encodeSiteUrl(previous)
        : encoded;
    final sites = SiteCatalogStore.instance.read();
    final index = sites.indexWhere((s) => s.key == site.key);
    if (index < 0) return;
    final next = sites[index].copyWith(
      api: encoded,
      url: encoded,
      spare: spareEncoded,
    );
    final updated = [...sites]..[index] = next;
    await SiteCatalogStore.instance.save(updated);
  }

  static Future<List<String>> _discoverFromPortal(String portalUrl) async {
    final html = await _fetchHtml(portalUrl, allowProxy: true);
    if (html == null || html.isEmpty) return const [];
    return _candidatesFromHtml(html, portalUrl: portalUrl);
  }

  static Future<String?> _fetchHtml(
    String url, {
    required bool allowProxy,
  }) async {
    final fetched = await UpstreamFetch.get(
      url,
      allowProxy: allowProxy,
      forceProxy: false,
      notifyProxy: false,
      headers: {
        'user-agent': Vee.getRandomUA(),
        'accept': 'text/html,application/xhtml+xml;q=0.9,*/*;q=0.8',
      },
      receiveTimeout: const Duration(seconds: 12),
    );
    if (fetched == null ||
        fetched.statusCode < 200 ||
        fetched.statusCode >= 400 ||
        fetched.bytes.isEmpty) {
      return null;
    }
    return fetched.text;
  }

  static Future<bool> _probe(Site site, String base) async {
    final url = base.endsWith('/') ? base : '$base/';
    try {
      final html = await _fetchHtml(url, allowProxy: true);
      if (html == null || html.isEmpty) return false;
      if (_looksLikeChallenge(html)) return false;
      return _looksAlive(site, html);
    } catch (_) {
      return false;
    }
  }

  static bool _looksLikeChallenge(String html) {
    final lower = html.toLowerCase();
    return lower.contains('just a moment') ||
        lower.contains('cf-browser-verification') ||
        lower.contains('attention required');
  }

  static bool _looksAlive(Site site, String html) {
    final markers = SitePortal.probeOf(site);
    if (markers.isEmpty) return html.length > 800;
    return markers.any(html.contains);
  }

  static List<String> _candidatesFromHtml(
    String html, {
    required String portalUrl,
  }) {
    final doc = html_parser.parse(html);
    final out = <String>[];
    final seen = <String>{};
    for (final a in doc.querySelectorAll('a[href]')) {
      final href = (a.attributes['href'] ?? '').trim();
      if (href.isEmpty) continue;
      final lower = href.toLowerCase();
      if (lower.startsWith('mailto:') ||
          lower.startsWith('javascript:') ||
          lower.startsWith('#')) {
        continue;
      }
      final abs = _absolute(portalUrl, href);
      final uri = Uri.tryParse(abs);
      if (uri == null ||
          (uri.scheme != 'http' && uri.scheme != 'https') ||
          uri.host.isEmpty) {
        continue;
      }
      if (_isNoiseHost(uri.host)) continue;
      final host = uri.host.toLowerCase();
      if (!seen.add(host)) continue;
      out.add('${uri.scheme}://$host/');
    }

    // 正文里裸写的 https://xxx.com 也收（不少发布页不写成链接）
    final bare = RegExp(
      r'https?://[a-zA-Z0-9][a-zA-Z0-9.-]+\.[a-zA-Z]{2,}(?:/[^\s<"\x27]*)?',
      caseSensitive: false,
    );
    for (final m in bare.allMatches(html)) {
      final uri = Uri.tryParse(m.group(0)!);
      if (uri == null || uri.host.isEmpty) continue;
      if (_isNoiseHost(uri.host)) continue;
      final host = uri.host.toLowerCase();
      if (!seen.add(host)) continue;
      out.add('${uri.scheme}://$host/');
    }

    // 线路文案优先：把带「线路/入口/路线」的排前面
    out.sort((a, b) {
      final aScore = _hintScore(html, a);
      final bScore = _hintScore(html, b);
      return bScore.compareTo(aScore);
    });
    return out;
  }

  static int _hintScore(String html, String base) {
    final host = Uri.tryParse(base)?.host ?? '';
    if (host.isEmpty) return 0;
    var score = 0;
    final idx = html.indexOf(host);
    if (idx >= 0) {
      final window = html
          .substring(
            (idx - 40).clamp(0, html.length),
            (idx + host.length + 40).clamp(0, html.length),
          )
          .toLowerCase();
      if (window.contains('线路') ||
          window.contains('入口') ||
          window.contains('路线') ||
          window.contains('直连')) {
        score += 5;
      }
    }
    return score;
  }

  static bool _isNoiseHost(String host) {
    final h = host.toLowerCase();
    const blocked = [
      'twitter.com',
      'x.com',
      't.me',
      'telegram.me',
      'telegram.org',
      'qq.com',
      'google.com',
      'youtube.com',
      'facebook.com',
      'instagram.com',
      'github.com',
      'microsoft.com',
      'apple.com',
      'proton.me',
      'gmail.com',
    ];
    for (final b in blocked) {
      if (h == b || h.endsWith('.$b')) return true;
    }
    return false;
  }

  static String _absolute(String pageUrl, String href) {
    final page = Uri.tryParse(pageUrl);
    final link = Uri.tryParse(href);
    if (link == null) return '';
    if (link.hasScheme) return link.toString();
    if (page == null) return href;
    return page.resolveUri(link).toString();
  }

  /// 播放地址若还指着旧域名，换成目录里已经写回的可用地址。域名不是这个站的（CDN）不动。
  static String alignToCatalog(Site site, String url) {
    if (SitePortal.of(site) == null) return url;
    final live = _catalogBase(site);
    if (live.isEmpty) return url;
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.host.isEmpty) return url;
    if (uri.host.toLowerCase() == _hostOf(live)) return url;
    final hosts = <String>{
      _hostOf(Vee.decodeSiteUrl(site.api)),
      _hostOf(Vee.decodeSiteUrl(site.url)),
      _hostOf(Vee.decodeSiteUrl(site.spare)),
      _hostOf(live),
    }..removeWhere((host) => host.isEmpty);
    if (!hosts.contains(uri.host.toLowerCase())) return url;
    return replaceHost(url, fromHost: uri.host, toBase: live);
  }

  /// 只替换 [fromHost]。其它主机（图床、CDN）保持原样。
  static String replaceHost(
    String raw, {
    required String fromHost,
    required String toBase,
  }) {
    final uri = Uri.tryParse(raw.trim());
    final to = Uri.tryParse(toBase.trim());
    if (uri == null ||
        to == null ||
        uri.host.isEmpty ||
        to.host.isEmpty ||
        fromHost.isEmpty) {
      return raw;
    }
    if (uri.host.toLowerCase() != fromHost.toLowerCase()) return raw;
    if (uri.host.toLowerCase() == to.host.toLowerCase() &&
        uri.scheme == to.scheme) {
      return raw;
    }
    return Uri(
      scheme: to.scheme.isEmpty ? uri.scheme : to.scheme,
      host: to.host,
      port: to.hasPort ? to.port : null,
      path: uri.path,
      query: uri.hasQuery ? uri.query : null,
      fragment: uri.hasFragment ? uri.fragment : null,
    ).toString();
  }

  /// 把一条历史里属于 [fromHost] 的地址改到 [toBase]。没有变化时返回 null。
  static History? rewriteHistory(
    History history, {
    required String fromHost,
    required String toBase,
    required String encodedApi,
    required String encodedSpare,
  }) {
    var changed = false;
    String mapUrl(String url) {
      final next = replaceHost(url, fromHost: fromHost, toBase: toBase);
      if (next != url) changed = true;
      return next;
    }

    final playUrls = <String, List<PlayUrl>>{};
    history.playUrls.forEach((name, list) {
      playUrls[name] = [
        for (final item in list)
          PlayUrl(name: item.name, url: mapUrl(item.url)),
      ];
    });
    final video = history.video;
    final nextVideo = video.copyWith(
      vodPlayUrl: video.vodPlayUrl == null ? null : mapUrl(video.vodPlayUrl!),
      vodPic: video.vodPic == null || video.vodPic!.isEmpty
          ? video.vodPic
          : mapUrl(video.vodPic!),
    );
    final site = history.site;
    if (site.api != encodedApi ||
        site.url != encodedApi ||
        site.spare != encodedSpare) {
      changed = true;
    }
    if (!changed) return null;
    return History(
      site: site.copyWith(
        api: encodedApi,
        url: encodedApi,
        spare: encodedSpare,
      ),
      video: nextVideo,
      playUrls: playUrls,
      videoIndex: history.videoIndex,
      vendorName: history.vendorName,
      vendorIndex: history.vendorIndex,
      position: history.position,
      updateTime: history.updateTime,
    );
  }

  /// 收藏只存站源和详情地址，规则与历史相同。
  static Favorite? rewriteFavorite(
    Favorite favorite, {
    required String fromHost,
    required String toBase,
    required String encodedApi,
    required String encodedSpare,
  }) {
    var changed = false;
    String mapUrl(String url) {
      final next = replaceHost(url, fromHost: fromHost, toBase: toBase);
      if (next != url) changed = true;
      return next;
    }

    final video = favorite.video;
    final nextVideo = video.copyWith(
      vodPlayUrl: video.vodPlayUrl == null ? null : mapUrl(video.vodPlayUrl!),
      vodPic: video.vodPic == null || video.vodPic!.isEmpty
          ? video.vodPic
          : mapUrl(video.vodPic!),
    );
    final site = favorite.site;
    if (site.api != encodedApi ||
        site.url != encodedApi ||
        site.spare != encodedSpare) {
      changed = true;
    }
    if (!changed) return null;
    return Favorite(
      site: site.copyWith(
        api: encodedApi,
        url: encodedApi,
        spare: encodedSpare,
      ),
      video: nextVideo,
      updateTime: favorite.updateTime,
    );
  }

  static String _catalogBase(Site site) {
    Site? stored;
    for (final item in SiteCatalogStore.instance.read()) {
      if (item.key == site.key) {
        stored = item;
        break;
      }
    }
    return _norm(Vee.decodeSiteUrl(stored?.api ?? site.api));
  }

  static Future<void> _rewriteHistories(
    Site site,
    String working, {
    required String previous,
  }) async {
    final fromHost = _hostOf(previous);
    if (fromHost.isEmpty || _hostOf(working).isEmpty) return;
    if (fromHost == _hostOf(working)) return;
    final encoded = Vee.encodeSiteUrl(working);
    final spareEncoded = Vee.encodeSiteUrl(previous);
    final keys = DB().get<List<String>>(CacheKeys.watchHistory) ?? const [];
    for (final key in keys) {
      final raw = DB().get<String>(key);
      if (raw == null || raw.isEmpty) continue;
      try {
        final history = History.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
        if (history.site.key != site.key) continue;
        final next = rewriteHistory(
          history,
          fromHost: fromHost,
          toBase: working,
          encodedApi: encoded,
          encodedSpare: spareEncoded,
        );
        if (next == null) continue;
        await DB().save(key, jsonEncode(next.toJson()));
      } catch (error) {
        debugPrint('[portal] history ${site.key} $key: $error');
      }
    }
  }

  static Future<void> _rewriteFavorites(
    Site site,
    String working, {
    required String previous,
  }) async {
    final fromHost = _hostOf(previous);
    if (fromHost.isEmpty || _hostOf(working).isEmpty) return;
    if (fromHost == _hostOf(working)) return;
    final encoded = Vee.encodeSiteUrl(working);
    final spareEncoded = Vee.encodeSiteUrl(previous);
    final keys = DB().get<List<String>>(CacheKeys.favorites) ?? const [];
    for (final key in keys) {
      final raw = DB().get<String>(key);
      if (raw == null || raw.isEmpty) continue;
      try {
        final favorite = Favorite.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
        if (favorite.site.key != site.key) continue;
        final next = rewriteFavorite(
          favorite,
          fromHost: fromHost,
          toBase: working,
          encodedApi: encoded,
          encodedSpare: spareEncoded,
        );
        if (next == null) continue;
        await DB().save(key, jsonEncode(next.toJson()));
      } catch (error) {
        debugPrint('[portal] favorite ${site.key} $key: $error');
      }
    }
  }

  static String _hostOf(String raw) =>
      Uri.tryParse(raw.trim())?.host.toLowerCase() ?? '';

  static String _norm(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return '';
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty) {
      return value.endsWith('/') ? value : '$value/';
    }
    return '${uri.scheme}://${uri.host}/';
  }
}

class _CachedBase {
  const _CachedBase({required this.base, required this.until});
  final String base;
  final DateTime until;
}
