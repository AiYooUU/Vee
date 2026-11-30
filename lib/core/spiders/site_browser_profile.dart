import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:vee/core/constants/const.dart';
import 'package:vee/core/utils/catalog_paths.dart';

/// 一个站源固定的 User-Agent，以及这个 UA 拿到的 Cookie。
///
/// 验证页下发的 Cookie 和签发时的 UA 绑在一起。HTTP 列表和 WebView 必须用同一套。
class SiteCookie {
  const SiteCookie({
    required this.name,
    required this.value,
    this.domain = '',
    this.path = '/',
    this.host = '',
    this.isSecure = false,
    this.isHttpOnly = false,
  });

  final String name;
  final String value;
  final String domain;
  final String path;
  final String host;
  final bool isSecure;
  final bool isHttpOnly;

  bool matches(Uri uri) {
    final domainText = domain.trim();
    if (domainText.isEmpty) {
      return host.isEmpty || host == uri.host;
    }
    final bare = domainText.startsWith('.')
        ? domainText.substring(1)
        : domainText;
    return uri.host == bare || uri.host.endsWith('.$bare');
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'value': value,
    'domain': domain,
    'path': path,
    'host': host,
    'isSecure': isSecure,
    'isHttpOnly': isHttpOnly,
  };

  factory SiteCookie.fromJson(Map<String, dynamic> json) {
    return SiteCookie(
      name: json['name']?.toString() ?? '',
      value: json['value']?.toString() ?? '',
      domain: json['domain']?.toString() ?? '',
      path: json['path']?.toString() ?? '/',
      host: json['host']?.toString() ?? '',
      isSecure: json['isSecure'] == true,
      isHttpOnly: json['isHttpOnly'] == true,
    );
  }
}

class SiteBrowserProfile {
  SiteBrowserProfile({required this.siteKey, required this.userAgent});

  final String siteKey;
  String userAgent;
  List<SiteCookie> cookies = const [];

  String cookieHeaderFor(Uri uri) {
    return cookies
        .where((cookie) => cookie.name.isNotEmpty && cookie.matches(uri))
        .map((cookie) => '${cookie.name}=${cookie.value}')
        .join('; ');
  }

  Future<void> restoreCookies() async {
    final manager = CookieManager.instance();
    for (final cookie in cookies) {
      if (cookie.name.isEmpty) continue;
      final host = cookie.host.isNotEmpty
          ? cookie.host
          : cookie.domain.replaceFirst(RegExp(r'^\.'), '');
      if (host.isEmpty) continue;
      final scheme = cookie.isSecure ? 'https' : 'http';
      try {
        await manager.setCookie(
          url: WebUri('$scheme://$host${cookie.path}'),
          name: cookie.name,
          value: cookie.value,
          domain: cookie.domain.isEmpty ? null : cookie.domain,
          path: cookie.path.isEmpty ? '/' : cookie.path,
          isSecure: cookie.isSecure,
          isHttpOnly: cookie.isHttpOnly,
        );
      } catch (error) {
        debugPrint('[session] restore cookie ${cookie.name} failed: $error');
      }
    }
  }

  Future<void> capture(InAppWebViewController controller) async {
    final url = await controller.getUrl();
    if (url == null || url.host.isEmpty) return;
    final found = await CookieManager.instance().getCookies(url: url);
    cookies = [
      for (final cookie in found)
        if (cookie.name.isNotEmpty)
          SiteCookie(
            name: cookie.name,
            value: cookie.value,
            domain: cookie.domain ?? '',
            path: cookie.path ?? '/',
            host: url.host,
            isSecure: cookie.isSecure ?? false,
            isHttpOnly: cookie.isHttpOnly ?? false,
          ),
    ];
  }

  Map<String, dynamic> toJson() => {
    'userAgent': userAgent,
    'cookies': cookies.map((cookie) => cookie.toJson()).toList(),
  };

  factory SiteBrowserProfile.fromJson(
    String siteKey,
    Map<String, dynamic> json,
  ) {
    final profile = SiteBrowserProfile(
      siteKey: siteKey,
      userAgent: json['userAgent']?.toString() ?? '',
    );
    final raw = json['cookies'];
    if (raw is List) {
      profile.cookies = [
        for (final item in raw)
          if (item is Map) SiteCookie.fromJson(Map<String, dynamic>.from(item)),
      ];
    }
    return profile;
  }
}

class SiteBrowserProfiles {
  SiteBrowserProfiles._();

  static final SiteBrowserProfiles instance = SiteBrowserProfiles._();

  static const fileName = 'browser_profiles.json';

  final Map<String, SiteBrowserProfile> _profiles = {};
  JsonDocumentStore? _store;
  Future<void> _tail = Future<void>.value();
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    final file = await CatalogPaths.file(fileName);
    _store = JsonDocumentStore(file);
    if (await file.exists()) {
      try {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            final value = entry.value;
            if (value is! Map) continue;
            final profile = SiteBrowserProfile.fromJson(
              entry.key.toString(),
              Map<String, dynamic>.from(value),
            );
            if (profile.userAgent.isEmpty) continue;
            _profiles[entry.key.toString()] = profile;
          }
        }
      } catch (error) {
        debugPrint('[session] ignore broken profiles: $error');
      }
    }
    _ready = true;
  }

  SiteBrowserProfile profileFor(String siteKey) {
    final existing = _profiles[siteKey];
    if (existing != null && existing.userAgent.isNotEmpty) return existing;
    final created = SiteBrowserProfile(
      siteKey: siteKey,
      userAgent:
          Const.userAgentsList[Random().nextInt(Const.userAgentsList.length)],
    );
    _profiles[siteKey] = created;
    return created;
  }

  Future<void> persist(SiteBrowserProfile profile) {
    _profiles[profile.siteKey] = profile;
    final encoded = jsonEncode({
      for (final entry in _profiles.entries) entry.key: entry.value.toJson(),
    });
    final store = _store;
    if (store == null) return Future<void>.value();
    final result = _tail.then((_) => store.write(encoded));
    _tail = result.then(
      (_) {},
      onError: (error, _) {
        debugPrint('[session] save failed: $error');
      },
    );
    return result;
  }
}
