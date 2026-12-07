import 'dart:convert';

import 'package:crypto/crypto.dart';

/// 追影播放页写在 `window.MAC_PLAY_CONFIG` 里的参数。
///
/// 直链在 `directUrl`。`sourceType` 为 `nby` 时，`requestUrl` 要交给
/// `/player_api.php`，并用 `md5(baseKey + 时间戳 + User-Agent)` 签名。
class MacPlayRequest {
  const MacPlayRequest({
    required this.sourceType,
    required this.requestUrl,
    required this.baseKey,
    required this.directUrl,
  });

  final String sourceType;
  final String requestUrl;
  final String baseKey;
  final String directUrl;

  bool get isDirectM3u8 {
    final value = directUrl.toLowerCase();
    return (value.startsWith('http://') || value.startsWith('https://')) &&
        value.contains('m3u8');
  }

  bool get needsApi =>
      sourceType == 'nby' && requestUrl.isNotEmpty && baseKey.isNotEmpty;
}

class MacPlayConfig {
  static final RegExp _block = RegExp(
    r'MAC_PLAY_CONFIG\s*=\s*\{([\s\S]*?)\}\s*;',
  );

  static MacPlayRequest? read(String html) {
    final block = _block.firstMatch(html);
    if (block == null) return null;
    final body = block.group(1)!;
    return MacPlayRequest(
      sourceType: _field(body, 'sourceType'),
      requestUrl: _field(body, 'requestUrl'),
      baseKey: _field(body, 'baseKey'),
      directUrl: _field(body, 'directUrl'),
    );
  }

  static String token({
    required String baseKey,
    required String timestamp,
    required String userAgent,
  }) {
    return md5.convert(utf8.encode('$baseKey$timestamp$userAgent')).toString();
  }

  /// `player_api.php` 的 `data`：先整段反转，再 base64，里面是 `{jmurl, urltype}`。
  static String? jmurlFromPayload(String data) {
    if (data.isEmpty) return null;
    try {
      final reversed = String.fromCharCodes(data.codeUnits.reversed);
      final decoded = utf8.decode(base64.decode(reversed));
      final parsed = json.decode(decoded);
      if (parsed is! Map) return null;
      final url = parsed['jmurl'];
      if (url is! String) return null;
      final value = url.trim();
      if (!value.startsWith('http://') && !value.startsWith('https://')) {
        return null;
      }
      return value;
    } catch (_) {
      return null;
    }
  }

  static String _field(String body, String name) {
    final match = RegExp('$name\\s*:\\s*"([^"]*)"').firstMatch(body);
    if (match == null) return '';
    return match.group(1)!.replaceAll(r'\/', '/');
  }
}
