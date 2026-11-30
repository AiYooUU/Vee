import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vee/core/spiders/mac_play_config.dart';

void main() {
  const html = '''
<script>
window.MAC_PLAY_CONFIG = {
  vod_id: "1",
  baseKey: "abc",
  requestUrl: "rj8k\\/9Kss",
  directUrl: "",
  sourceType: "nby"
};
</script>
''';

  test('reads nby request fields and unescapes slashes', () {
    final config = MacPlayConfig.read(html);
    expect(config, isNotNull);
    expect(config!.sourceType, 'nby');
    expect(config.baseKey, 'abc');
    expect(config.requestUrl, 'rj8k/9Kss');
    expect(config.needsApi, isTrue);
    expect(config.isDirectM3u8, isFalse);
  });

  test('direct m3u8 skips the api', () {
    final config = MacPlayConfig.read(
      html.replaceFirst(
        'directUrl: ""',
        'directUrl: "https://cdn.example/a.m3u8"',
      ),
    );
    expect(config!.isDirectM3u8, isTrue);
  });

  test('reverses and decodes the api payload', () {
    const raw = '{"jmurl":"https://cdn.example/a.m3u8","urltype":"hls"}';
    final payload = String.fromCharCodes(
      base64.encode(utf8.encode(raw)).codeUnits.reversed,
    );
    expect(
      MacPlayConfig.jmurlFromPayload(payload),
      'https://cdn.example/a.m3u8',
    );
    expect(MacPlayConfig.jmurlFromPayload(''), isNull);
  });
}
