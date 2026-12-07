/// m3u8 切片去广告（与 C# API `M3u8Analyzer` 规则对齐）。
///
/// 仅做内容变换；拉取 playlist / 写缓存由 [VideoAdManager] 负责。
class M3u8Analyzer {
  M3u8Analyzer({
    required this.content,
    required this.host,
    required this.path,
    this.finalUrl = '',
  });

  /// 媒体 playlist 原文
  final String content;

  /// 如 `https://cdn.example.com`（无尾斜杠）
  final String host;

  /// 如 `/20231218/abc`（目录，无尾斜杠）
  final String path;

  final String finalUrl;

  static final RegExp _keyUriRe = RegExp(r'URI="([^"]+)"');

  static const _discontinuity = '#EXT-X-DISCONTINUITY';
  static const _endList = '#EXT-X-ENDLIST';
  static const _extinf = '#EXTINF';

  /// 按站源 `skipAd` 规则去广告；失败回退原文。
  String removeAds(String rule) {
    try {
      final lines = _splitLines(content);
      if (lines.isEmpty) return content;

      final body = switch (rule) {
        'rule0' || 'rule1' => _rule0(lines),
        'rule2' => _rule2(lines),
        'rule3' => _rule3(lines),
        'rule4' => _rule4(lines),
        'rule5' => _absolutizeOnly(lines),
        'rule6' => _rule6(lines),
        'rule7' => _rule7(lines),
        _ => _absolutizeOnly(lines),
      };
      // 本地 m3u8 的相对 KEY 会被播放器当成缓存目录里的文件。
      return _absolutizeKeyLines(body);
    } catch (_) {
      return _absolutizeKeyLines(content);
    }
  }

  /// DIS 后第 2 行长度 > 20 → 广告段，跳到 ENDLIST。
  String _rule0(List<String> lines) {
    final out = <String>[];
    var skip = false;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();

      if (_isDiscontinuity(line)) {
        skip = false;
        if (i + 2 < lines.length && lines[i + 2].trim().length > 20) {
          skip = true;
          continue;
        }
      }

      if (_isEndList(line)) skip = false;
      if (skip) continue;

      out.add(_isMediaLine(line) ? _absolutizeMedia(line) : line);
    }

    return out.join('\n');
  }

  /// 从第 2 个 DIS 起成对包裹为广告。
  String _rule2(List<String> lines) {
    final out = <String>[];
    var skip = false;
    var discontinuityCount = 0;

    for (final raw in lines) {
      final line = raw.trim();

      if (_isDiscontinuity(line)) {
        discontinuityCount++;
        skip = discontinuityCount % 2 == 0;
      }

      if (_isEndList(line)) skip = false;
      if (skip) continue;

      out.add(_absolutizeIfRelativeMedia(line));
    }

    return out.join('\n');
  }

  /// 成对 DIS 广告 + 最后一个 DIS 到 ENDLIST 为广告。
  String _rule3(List<String> lines) {
    final disIndices = <int>[];
    var endListIndex = lines.length;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (_isDiscontinuity(line)) disIndices.add(i);
      if (_isEndList(line)) {
        endListIndex = i;
        break;
      }
    }

    if (disIndices.isEmpty) return _absolutizeOnly(lines);

    final keep = List<bool>.filled(lines.length, true);

    final pairCount = (disIndices.length - 2) ~/ 2;
    for (var p = 0; p < pairCount; p++) {
      final start = disIndices[p * 2 + 1];
      final end = disIndices[p * 2 + 2];
      for (var k = start; k <= end; k++) {
        keep[k] = false;
      }
    }

    final lastDis = disIndices.last;
    for (var k = lastDis; k < endListIndex; k++) {
      keep[k] = false;
    }

    final out = <String>[];
    for (var i = 0; i < lines.length; i++) {
      if (!keep[i]) continue;
      out.add(_absolutizeIfRelativeMedia(lines[i].trim()));
    }
    return out.join('\n');
  }

  /// DIS 后媒体行前缀与首个媒体行不一致 → 广告。
  String _rule4(List<String> lines) {
    final out = <String>[];
    var skip = false;
    var firstTsIsHttp = true;
    var firstPrefix = '';
    var sawFirstTs = false;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();

      if (!sawFirstTs && _isMediaLine(line)) {
        sawFirstTs = true;
        firstTsIsHttp = _isHttpUrl(line);
        final slash = line.lastIndexOf('/');
        firstPrefix = slash >= 0 ? line.substring(0, slash + 1) : path;
      }

      if (_isDiscontinuity(line)) {
        skip = false;
        var next = i + 1;
        while (next < lines.length && !_isMediaLine(lines[next].trim())) {
          next++;
        }
        if (next < lines.length &&
            !_mediaStartsWithPrefix(lines[next].trim(), firstPrefix)) {
          skip = true;
          continue;
        }
      }

      if (_isEndList(line)) skip = false;
      if (skip) continue;

      if (!firstTsIsHttp && _isMediaLine(line)) {
        out.add(_absolutizeMedia(line));
      } else {
        out.add(line);
      }
    }

    return out.join('\n');
  }

  /// 片头前缀不符为广告；AES-128 KEY 相对 URI 绝对化。
  String _rule6(List<String> lines) {
    final out = <String>[];
    var skip = false;
    var relativeMedia = false;
    final prefix = path.replaceAll('/', '');
    var sawFirstExtinf = false;

    for (var i = 0; i < lines.length; i++) {
      var line = lines[i].trim();

      if (!sawFirstExtinf && line.startsWith(_extinf)) {
        sawFirstExtinf = true;
        if (i + 1 < lines.length &&
            !_mediaStartsWithPrefix(lines[i + 1].trim(), prefix)) {
          skip = true;
        }
      }

      if (_isMediaLine(line)) {
        if (!_isHttpUrl(line)) relativeMedia = true;
        if (!_mediaStartsWithPrefix(line, prefix)) skip = true;
      }

      if (_isDiscontinuity(line) || _isEndList(line)) skip = false;

      if (_isAes128Key(line)) {
        line = _rewriteKeyUri(line);
      }

      if (skip) continue;

      if (relativeMedia && _isMediaLine(line)) {
        out.add(_absolutizeMedia(line));
      } else {
        out.add(line);
      }
    }

    return out.join('\n');
  }

  /// 第一个 DIS 前为广告；之后成对 DIS 包裹为广告。
  String _rule7(List<String> lines) {
    final out = <String>[];
    var discontinuityCount = 0;
    var keyUri = 'key.key';
    var keyCaptured = false;

    for (final raw in lines) {
      var line = raw.trim();

      if (_isPlaylistHeaderOrEnd(line)) {
        out.add(line);
        continue;
      }

      if (_isDiscontinuity(line)) {
        discontinuityCount++;
      }

      if (discontinuityCount % 2 == 0) continue;

      if (_isAes128Key(line)) {
        if (!keyCaptured) {
          keyUri = _extractKeyUri(line) ?? keyUri;
          keyCaptured = true;
        }
        if (!_isHttpUrl(keyUri)) {
          final absolute = '$host$path/$keyUri';
          line = line.replaceAllMapped(_keyUriRe, (_) => 'URI="$absolute"');
        }
      }

      out.add(line);
    }

    return out.join('\n');
  }

  String _absolutizeOnly(List<String> lines) {
    return lines.map((l) => _absolutizeIfRelativeMedia(l.trim())).join('\n');
  }

  // —— helpers ——

  static List<String> _splitLines(String content) => content
      .split(RegExp(r'\r?\n'))
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  String _absolutizeIfRelativeMedia(String line) =>
      _isMediaLine(line) && !_isHttpUrl(line) ? _absolutizeMedia(line) : line;

  String _absolutizeMedia(String mediaLine) {
    // 相对路径常带鉴权查询：`seg.ts?token=...`；绝对化时必须保留 query。
    final pathPart = mediaLine.split('#').first;
    final q = pathPart.indexOf('?');
    final pathOnly = q >= 0 ? pathPart.substring(0, q) : pathPart;
    final query = q >= 0 ? pathPart.substring(q) : '';
    var fileName = pathOnly;
    final slash = pathOnly.lastIndexOf('/');
    if (slash >= 0) {
      fileName = pathOnly.substring(slash + 1);
    }
    return '$host$path/$fileName$query';
  }

  /// 相对 KEY 按 playlist 所在目录解析。`/enc.key` 挂在站点根上。
  String _rewriteKeyUri(String keyLine) {
    if (host.isEmpty) return keyLine;
    return keyLine.replaceAllMapped(_keyUriRe, (m) {
      final uri = m.group(1)!;
      if (_isHttpUrl(uri)) return 'URI="$uri"';
      final dir = path.endsWith('/')
          ? path.substring(0, path.length - 1)
          : path;
      final base = dir.isEmpty ? '$host/' : '$host$dir/';
      return 'URI="${Uri.parse(base).resolve(uri)}"';
    });
  }

  String _absolutizeKeyLines(String playlist) {
    if (!playlist.contains('#EXT-X-KEY') || host.isEmpty) return playlist;
    return playlist
        .split('\n')
        .map((line) => _isAes128Key(line) ? _rewriteKeyUri(line) : line)
        .join('\n');
  }

  static String? _extractKeyUri(String keyLine) {
    final m = _keyUriRe.firstMatch(keyLine);
    return m?.group(1);
  }

  /// 腾讯云等 CDN 切片常为 `xxx.ts?token=...`，不能只用 endsWith('.ts')。
  static bool _isMediaLine(String line) {
    if (line.isEmpty || line.startsWith('#')) return false;
    final path = line.split('#').first.split('?').first.toLowerCase();
    return path.endsWith('.ts') ||
        path.endsWith('.jpg') ||
        path.endsWith('.png') ||
        path.endsWith('.jpeg') ||
        path.endsWith('.webp');
  }

  static bool _isHttpUrl(String value) =>
      value.startsWith('http://') || value.startsWith('https://');

  static bool _isDiscontinuity(String line) => line == _discontinuity;

  static bool _isEndList(String line) => line == _endList;

  static bool _isAes128Key(String line) =>
      line.contains('#EXT-X-KEY') && line.contains('METHOD=AES-128');

  static bool _isPlaylistHeaderOrEnd(String line) =>
      line.startsWith('#EXTM3U') ||
      line.startsWith('#EXT-X-VERSION') ||
      line.startsWith('#EXT-X-TARGETDURATION') ||
      line.startsWith('#EXT-X-PLAYLIST-TYPE') ||
      line.startsWith('#EXT-X-MEDIA-SEQUENCE') ||
      _isEndList(line);

  static bool _mediaStartsWithPrefix(String line, String prefix) {
    final a = line.replaceAll('/', '');
    final b = prefix.replaceAll('/', '');
    return a.startsWith(b);
  }

  /// 从 playlist URL 推导 host + 目录 path（供拉取后构造 analyzer）。
  static ({String host, String path}) baseFromPlaylistUrl(Uri playlist) {
    final host = playlist.origin;
    final dir = playlist.path.substring(0, playlist.path.lastIndexOf('/'));
    return (host: host, path: dir);
  }
}
