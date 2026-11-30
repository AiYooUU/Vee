import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:vee/core/constants/const.dart';
import 'package:vee/core/utils/upstream_fetch.dart';

/// 加密封面（`picDecrypt` 站源）：URL 末尾带标记，显示时懒下载 + AES-CBC 解密 + 磁盘缓存。
///
/// 标记放在 fragment 里，HTTP 请求不会发送它，但能作为独立缓存 key，与普通封面互不干扰。
/// 标记格式 `#nm-enc:<origin>|<key>|<iv>`，各段 URL 编码。origin 下载时当作 Referer，
/// 这类图床不带 Referer 时经常一直不回包；key / iv 来自站源配置，App 不内置任何密钥。
const String _encryptedMarker = '#nm-enc';
const String _refererMarker = '#nm-ref:';

/// 普通封面把站点源记在 fragment 里，图床校验来源时带上 Referer。
String coverReferer(String url) {
  final index = url.indexOf(_refererMarker);
  if (index < 0) return encryptedCoverReferer(url) ?? '';
  final raw = url.substring(index + _refererMarker.length).trim();
  if (raw.isEmpty) return '';
  return Uri.decodeComponent(raw);
}

String plainCoverRequestUrl(String url) {
  final refererAt = url.indexOf(_refererMarker);
  final encryptedAt = url.indexOf(_encryptedMarker);
  var end = url.length;
  if (refererAt >= 0 && refererAt < end) end = refererAt;
  if (encryptedAt >= 0 && encryptedAt < end) end = encryptedAt;
  return url.substring(0, end);
}

String markEncryptedCover(
  String url, {
  required String key,
  required String iv,
  String? referer,
}) {
  if (url.isEmpty || isEncryptedCover(url)) return url;
  final origin = _originOf(referer);
  final parts = [origin, key, iv].map(Uri.encodeComponent).join('|');
  return '$url$_encryptedMarker:$parts';
}

List<String> _markerParts(String url) {
  final index = url.indexOf(_encryptedMarker);
  if (index < 0) return const [];
  final rest = url.substring(index + _encryptedMarker.length);
  if (!rest.startsWith(':') || rest.length < 2) return const [];
  return rest.substring(1).split('|').map(Uri.decodeComponent).toList();
}

/// 标记里携带的 AES key / iv；旧标记没有时返回 null。
({Uint8List key, Uint8List iv})? encryptedCoverCipher(String url) {
  final parts = _markerParts(url);
  if (parts.length < 3) return null;
  final key = Uint8List.fromList(utf8.encode(parts[1]));
  final iv = Uint8List.fromList(utf8.encode(parts[2]));
  if (!const {16, 24, 32}.contains(key.length) || iv.length != 16) return null;
  return (key: key, iv: iv);
}

bool isEncryptedCover(String? url) {
  if (url == null || url.isEmpty) return false;
  return url.endsWith(_encryptedMarker) || url.contains('$_encryptedMarker:');
}

String plainCoverUrl(String url) {
  final index = url.indexOf(_encryptedMarker);
  if (index < 0) return url;
  return url.substring(0, index);
}

/// 打标记时记下的站点源，供封面请求带 Referer。
String? encryptedCoverReferer(String url) {
  final parts = _markerParts(url);
  if (parts.isEmpty) return null;
  final origin = parts.first.trim();
  if (origin.isEmpty) return null;
  return origin.endsWith('/') ? origin : '$origin/';
}

String _originOf(String? raw) {
  final value = (raw ?? '').trim();
  if (value.isEmpty) return '';
  final uri = Uri.tryParse(value);
  if (uri == null || !uri.hasScheme || uri.host.isEmpty) return '';
  return uri.origin;
}

/// 加密封面用解密 CacheManager；其它封面用带浏览器 UA 的 CacheManager。
/// 网易云等图床会对 `Dart/x.y` 默认 UA 直接 403。
BaseCacheManager coverCacheManager(String? url) => isEncryptedCover(url)
    ? EncryptedCoverCacheManager()
    : BrowserCoverCacheManager();

class BrowserCoverCacheManager extends CacheManager with ImageCacheManager {
  static const key = 'nmCover';

  static final BrowserCoverCacheManager _instance =
      BrowserCoverCacheManager._();

  factory BrowserCoverCacheManager() => _instance;

  BrowserCoverCacheManager._()
    : super(
        Config(
          key,
          stalePeriod: const Duration(days: 30),
          maxNrOfCacheObjects: 3000,
          fileService: _BrowserUaFileService(),
        ),
      );
}

class _BrowserUaFileService extends FileService {
  _BrowserUaFileService() {
    // 一页封面同时失败时别把转发接口打满。
    concurrentFetches = 4;
  }

  @override
  Future<FileServiceResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    var requestUrl = url.trim();
    if (requestUrl.startsWith('//')) requestUrl = 'https:$requestUrl';
    final referer = coverReferer(requestUrl);
    requestUrl = plainCoverRequestUrl(requestUrl);
    final merged = <String, String>{...?headers};
    final hasUa = merged.keys.any((k) => k.toLowerCase() == 'user-agent');
    if (!hasUa) merged['user-agent'] = Const.userAgentsList.first;
    final hasAccept = merged.keys.any((k) => k.toLowerCase() == 'accept');
    if (!hasAccept) {
      merged['accept'] = 'image/avif,image/webp,image/apng,image/*,*/*;q=0.8';
    }
    final hasReferer = merged.keys.any((k) => k.toLowerCase() == 'referer');
    if (referer.isNotEmpty && !hasReferer) merged['referer'] = referer;

    var fetched = await UpstreamFetch.get(
      requestUrl,
      allowProxy: true,
      headers: merged,
      receiveTimeout: const Duration(seconds: 15),
    );
    // 流量下图床经常被换成拦截页，直连的正文不是图片时再强制转发一次。
    if (!_usableImage(fetched) && (fetched == null || !fetched.viaProxy)) {
      UpstreamFetch.preferProxyFor(requestUrl);
      fetched = await UpstreamFetch.get(
        requestUrl,
        allowProxy: true,
        forceProxy: true,
        headers: merged,
        receiveTimeout: const Duration(seconds: 15),
      );
    }
    final bytes = fetched?.bytes;
    if (!_usableImage(fetched) || bytes == null) {
      return _BytesResponse.failed();
    }
    // 成功走转发时也记下主机，同图床后续封面直接代理，避免每张图再白等直连。
    if (fetched!.viaProxy) UpstreamFetch.preferProxyFor(requestUrl);
    final data = Uint8List.fromList(bytes);
    return _BytesResponse(data, _DecryptingFileService.extensionOf(data));
  }

  bool _usableImage(UpstreamResponse? fetched) {
    if (fetched == null) return false;
    if (fetched.statusCode < 200 || fetched.statusCode >= 400) return false;
    final bytes = fetched.bytes;
    if (bytes.length < 12) return false;
    if (looksLikeImageBytes(Uint8List.fromList(bytes))) return true;
    // 拦截页是 HTML 或 JSON，真正的图片是二进制。
    return bytes[0] != 0x3c && bytes[0] != 0x7b;
  }
}

class EncryptedCoverCacheManager extends CacheManager with ImageCacheManager {
  static const key = 'nmEncryptedCover';

  static final EncryptedCoverCacheManager _instance =
      EncryptedCoverCacheManager._();

  factory EncryptedCoverCacheManager() => _instance;

  EncryptedCoverCacheManager._()
    : super(
        Config(
          key,
          stalePeriod: const Duration(days: 30),
          maxNrOfCacheObjects: 3000,
          fileService: _DecryptingFileService(),
        ),
      );
}

/// 列表一出来就开始拉加密封面，图片组件随后请求同一 key 时会复用进行中的下载。
void prefetchEncryptedCovers(Iterable<String?> urls) {
  final manager = EncryptedCoverCacheManager();
  for (final url in urls) {
    if (!isEncryptedCover(url)) continue;
    unawaited(manager.getSingleFile(url!).then((_) {}, onError: (_) {}));
  }
}

class _DecryptingFileService extends FileService {
  _DecryptingFileService() {
    // 开太高时小图床会把连接挂住，后面的图一直排不上。
    concurrentFetches = 4;
  }

  @override
  Future<FileServiceResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    final requestUrl = plainCoverUrl(url);
    final requestHeaders = <String, String>{...?headers};
    final referer = encryptedCoverReferer(url);
    final hasReferer = requestHeaders.keys.any(
      (key) => key.toLowerCase() == 'referer',
    );
    if (referer != null && !hasReferer) {
      requestHeaders['referer'] = referer;
    }
    final hasUa = requestHeaders.keys.any(
      (key) => key.toLowerCase() == 'user-agent',
    );
    if (!hasUa) requestHeaders['user-agent'] = Const.userAgentsList.first;
    final hasAccept = requestHeaders.keys.any(
      (key) => key.toLowerCase() == 'accept',
    );
    if (!hasAccept) {
      requestHeaders['accept'] =
          'image/avif,image/webp,image/apng,image/*,*/*;q=0.8';
    }
    Future<UpstreamResponse?> load({bool forceProxy = false}) {
      return UpstreamFetch.get(
        requestUrl,
        allowProxy: true,
        forceProxy: forceProxy,
        headers: requestHeaders,
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 15),
      );
    }

    final cipher = encryptedCoverCipher(url);
    var fetched = await load();
    var bytes = await _decrypt(fetched, cipher);
    // 流量下图床常被换成拦截页：直连拿到的正文解不出图片时，再强制转发一次。
    if (bytes == null && (fetched == null || !fetched.viaProxy)) {
      UpstreamFetch.preferProxyFor(requestUrl);
      fetched = await load(forceProxy: true);
      bytes = await _decrypt(fetched, cipher);
    }
    if (bytes == null) return _BytesResponse.failed();
    if (fetched!.viaProxy) UpstreamFetch.preferProxyFor(requestUrl);
    return _BytesResponse(bytes, extensionOf(bytes));
  }

  static Future<Uint8List?> _decrypt(
    UpstreamResponse? fetched,
    ({Uint8List key, Uint8List iv})? cipher,
  ) async {
    final data = fetched?.bytes;
    if (fetched == null ||
        fetched.statusCode < 200 ||
        fetched.statusCode >= 400 ||
        data == null ||
        data.isEmpty) {
      return null;
    }
    final bytes = Uint8List.fromList(data);
    if (cipher == null) return looksLikeImageBytes(bytes) ? bytes : null;
    return compute(
      decryptCoverJob,
      CoverDecryptJob(bytes, key: cipher.key, iv: cipher.iv),
    );
  }

  static String extensionOf(Uint8List b) {
    if (b[0] == 0x89 && b[1] == 0x50) return '.png';
    if (b[0] == 0x47 && b[1] == 0x49) return '.gif';
    if (b[0] == 0x52 && b[1] == 0x49) return '.webp';
    return '.jpg';
  }
}

class _BytesResponse implements FileServiceResponse {
  _BytesResponse(this._bytes, this.fileExtension) : statusCode = 200;

  _BytesResponse.failed()
    : _bytes = Uint8List(0),
      fileExtension = '',
      statusCode = 404;

  final Uint8List _bytes;
  final DateTime _receivedTime = DateTime.now();

  @override
  final int statusCode;

  @override
  final String fileExtension;

  @override
  Stream<List<int>> get content => Stream.value(_bytes);

  @override
  int? get contentLength => _bytes.length;

  @override
  DateTime get validTill => _receivedTime.add(const Duration(days: 30));

  @override
  String? get eTag => null;
}

class CoverDecryptJob {
  const CoverDecryptJob(this.data, {required this.key, required this.iv});

  final Uint8List data;
  final Uint8List key;
  final Uint8List iv;
}

Uint8List? decryptCoverJob(CoverDecryptJob job) =>
    decryptCoverBytes(job.data, key: job.key, iv: job.iv);

/// 已是图片直接返回；否则 AES-CBC 解密。
/// 站点前端用 NoPadding，部分文件末块不是合法 PKCS7：统一无填充解密一次，
/// 末尾是合法 PKCS7 再去掉，避免 PKCS7 失败后整张图再解一遍。
Uint8List? decryptCoverBytes(
  Uint8List data, {
  required Uint8List key,
  required Uint8List iv,
}) {
  if (looksLikeImageBytes(data)) return data;
  if (data.isEmpty || data.length % 16 != 0) return null;
  try {
    final encrypter = enc.Encrypter(
      enc.AES(enc.Key(key), mode: enc.AESMode.cbc, padding: null),
    );
    final out = Uint8List.fromList(
      encrypter.decryptBytes(enc.Encrypted(data), iv: enc.IV(iv)),
    );
    if (!looksLikeImageBytes(out)) return null;
    final pad = out.last;
    if (pad >= 1 && pad <= 16 && out.length > pad) {
      var valid = true;
      for (var i = out.length - pad; i < out.length; i++) {
        if (out[i] != pad) {
          valid = false;
          break;
        }
      }
      if (valid) return Uint8List.sublistView(out, 0, out.length - pad);
    }
    return out;
  } catch (_) {
    return null;
  }
}

bool looksLikeImageBytes(Uint8List bytes) {
  if (bytes.length < 12) return false;
  if (bytes[0] == 0xff && bytes[1] == 0xd8) return true;
  if (bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4e &&
      bytes[3] == 0x47) {
    return true;
  }
  if (bytes[0] == 0x47 && bytes[1] == 0x49 && bytes[2] == 0x46) return true;
  return bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50;
}

/// 历史/收藏落盘用：拿到解密后的本地文件字节。
Future<Uint8List?> loadEncryptedCoverBytes(String url) async {
  try {
    final file = await EncryptedCoverCacheManager().getSingleFile(url);
    return await File(file.path).readAsBytes();
  } catch (_) {
    return null;
  }
}
