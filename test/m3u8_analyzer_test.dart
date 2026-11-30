import 'package:flutter_test/flutter_test.dart';
import 'package:vee/core/utils/m3u8_analyzer.dart';

void main() {
  const playlist = '''
#EXTM3U
#EXT-X-KEY:METHOD=AES-128,URI="enc.key"
#EXTINF:4.0,
https://cdn.example/a.ts
#EXT-X-ENDLIST
''';

  M3u8Analyzer analyzer() => M3u8Analyzer(
    content: playlist,
    host: 'https://play.hhuus.com',
    path: '/play/e31jz84b',
  );

  test('relative AES key is resolved beside the playlist', () {
    final out = analyzer().removeAds('rule5');
    expect(out, contains('URI="https://play.hhuus.com/play/e31jz84b/enc.key"'));
    expect(out, isNot(contains('URI="enc.key"')));
  });

  test('root-absolute key stays on the site origin', () {
    final out = M3u8Analyzer(
      content: playlist.replaceFirst('enc.key', '/keys/enc.key'),
      host: 'https://play.hhuus.com',
      path: '/play/e31jz84b',
    ).removeAds('');
    expect(out, contains('URI="https://play.hhuus.com/keys/enc.key"'));
  });

  test('absolute key is left unchanged', () {
    const absolute = 'https://cdn.example/hls/enc.key?auth_key=1';
    final out = M3u8Analyzer(
      content: playlist.replaceFirst('enc.key', absolute),
      host: 'https://play.hhuus.com',
      path: '/play/e31jz84b',
    ).removeAds('rule6');
    expect(out, contains('URI="$absolute"'));
  });
}
