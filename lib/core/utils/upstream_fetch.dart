import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:vee/core/config/vee_backend.dart';
import 'package:vee/core/utils/http.dart';

/// 一次上游 GET 的结果。正文是原始字节，文本用 [text] 解码。
class UpstreamResponse {
  const UpstreamResponse({
    required this.statusCode,
    required this.finalUri,
    required this.bytes,
    required this.viaProxy,
  });

  final int statusCode;
  final Uri finalUri;
  final List<int> bytes;
  final bool viaProxy;

  String get text => utf8.decode(bytes, allowMalformed: true);
}

/// 先直连。允许转发的站源（`allowProxy`）在移动数据下经常连不上，
/// 配置了自建服务端时改由服务器转发这一次 GET。
/// 服务器只回正文，解析仍在手机上。视频切片不走这里。
class UpstreamFetch {
  static final Dio _direct = Http().createDio(
    options: BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 8),
      responseType: ResponseType.bytes,
      followRedirects: true,
      maxRedirects: 5,
      validateStatus: (code) => code != null && code < 500,
    ),
  );

  static final Map<String, DateTime> _proxyUntil = {};

  /// 直连失败后首次改走服务器转发时 +1，供 UI 弹出自动消失的提示。
  static final ValueNotifier<int> proxyFallbackTick = ValueNotifier(0);
  static String lastProxyNotice = '当前网络受限，已切换服务器转发';

  /// 一次启动只提示一次。搜索会同时打多个站源，不能按主机各弹一条。
  static bool _proxyNoticeShown = false;

  static bool isReachabilityFailure(DioException error) {
    return error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.badCertificate ||
        error.type == DioExceptionType.unknown;
  }

  /// 直连没有拿到 2xx 正文时，允许转发的站源再走一次服务器转发。
  static bool needsProxyRetry({
    required bool allowProxy,
    required bool viaProxy,
    int? statusCode,
    required bool hasBody,
  }) {
    if (!allowProxy || viaProxy) return false;
    if (statusCode == null || !hasBody) return true;
    return statusCode < 200 || statusCode >= 400;
  }

  /// 转发只在配置了自建服务端时可用。
  static bool get proxyAvailable => VeeBackend.isConfigured;

  static Future<UpstreamResponse?> get(
    String url, {
    required bool allowProxy,
    bool forceProxy = false,
    /// false：探测/发布页等后台请求不弹提示
    bool notifyProxy = true,
    /// 去重键；同一站源只提示一次。默认用主机名。
    String? proxyNoticeKey,
    Map<String, String>? headers,
    Duration connectTimeout = const Duration(seconds: 8),
    Duration receiveTimeout = const Duration(seconds: 12),
  }) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return null;
    }
    allowProxy = allowProxy && proxyAvailable;

    final requestHeaders = <String, String>{...?headers};
    if (allowProxy && (forceProxy || _preferProxy(uri.host))) {
      return _proxy(
        uri,
        requestHeaders,
        receiveTimeout,
        notifyProxy: notifyProxy,
        noticeKey: proxyNoticeKey ?? uri.host,
      );
    }

    // 流量网络经常把连不上的站拖到超时。能转发时直连只等几秒。
    final directConnect = allowProxy && connectTimeout.inSeconds > 4
        ? const Duration(seconds: 4)
        : connectTimeout;
    UpstreamResponse? direct;
    try {
      final response = await _direct.getUri<List<int>>(
        uri,
        options: Options(
          responseType: ResponseType.bytes,
          headers: requestHeaders,
          connectTimeout: directConnect,
          sendTimeout: directConnect,
          receiveTimeout: receiveTimeout,
          validateStatus: (code) => code != null && code < 500,
        ),
      );
      final bytes = response.data;
      direct = UpstreamResponse(
        statusCode: response.statusCode ?? 0,
        finalUri: response.realUri,
        bytes: bytes ?? const [],
        viaProxy: false,
      );
    } on DioException catch (error) {
      if (!allowProxy || !isReachabilityFailure(error)) return null;
      direct = null;
    }

    if (!needsProxyRetry(
      allowProxy: allowProxy,
      viaProxy: false,
      statusCode: direct?.statusCode,
      hasBody: direct != null && direct.bytes.isNotEmpty,
    )) {
      return direct;
    }
    _stick(uri.host);
    return _proxy(
      uri,
      requestHeaders,
      receiveTimeout,
      notifyProxy: notifyProxy,
      noticeKey: proxyNoticeKey ?? uri.host,
    );
  }

  static void _emitProxyFallbackNotice(String noticeKey) {
    if (_proxyNoticeShown || noticeKey.trim().isEmpty) return;
    _proxyNoticeShown = true;
    lastProxyNotice = '当前网络受限，已切换服务器转发';
    proxyFallbackTick.value++;
  }

  static bool _preferProxy(String host) {
    final until = _proxyUntil[host];
    if (until == null) return false;
    if (DateTime.now().isAfter(until)) {
      _proxyUntil.remove(host);
      return false;
    }
    return true;
  }

  static void _stick(String host) {
    _proxyUntil[host] = DateTime.now().add(const Duration(minutes: 10));
  }

  /// 封面等场景：直连拿到的是拦截页、只能走转发时，把主机记下来。
  /// 否则同一图床每张图都先白等几秒直连，流量下会非常慢。
  static void preferProxyFor(String url) {
    final host = Uri.tryParse(url)?.host;
    if (host == null || host.isEmpty) return;
    _stick(host);
  }

  static Future<UpstreamResponse?> _proxy(
    Uri uri,
    Map<String, String> headers,
    Duration receiveTimeout, {
    required bool notifyProxy,
    required String noticeKey,
  }) async {
    if (!proxyAvailable || VeeBackend.isBackendHost(uri)) return null;
    try {
      final response = await Http().post(
        path: VeeBackend.endpoint('/api/proxy'),
        queryParameters: VeeBackend.auth,
        data: {
          'url': uri.toString(),
          'referer': headers['referer'] ?? headers['Referer'],
          'userAgent': headers['user-agent'] ?? headers['User-Agent'],
          'accept': headers['accept'] ?? headers['Accept'],
        },
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: receiveTimeout + const Duration(seconds: 8),
          sendTimeout: const Duration(seconds: 10),
          validateStatus: (code) => code != null && code < 500,
        ),
      );
      final code = response.statusCode ?? 0;
      if (code < 200 || code >= 300) return null;
      final bytes = _asBytes(response.data);
      if (bytes == null || bytes.isEmpty) return null;
      if (notifyProxy) _emitProxyFallbackNotice(noticeKey);
      final upstream =
          int.tryParse(response.headers.value('x-upstream-status') ?? '') ??
          200;
      final finalUrl = response.headers.value('x-final-url');
      return UpstreamResponse(
        statusCode: upstream,
        finalUri: Uri.tryParse(finalUrl ?? '') ?? uri,
        bytes: bytes,
        viaProxy: true,
      );
    } catch (_) {
      return null;
    }
  }

  static Uint8List? _asBytes(Object? raw) {
    if (raw is Uint8List) return raw;
    if (raw is List<int>) return Uint8List.fromList(raw);
    if (raw is String) return Uint8List.fromList(utf8.encode(raw));
    return null;
  }
}
