import 'package:flutter_test/flutter_test.dart';
import 'package:vee/core/models/favorite.dart';
import 'package:vee/core/models/history.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/utils/site_domain_resolver.dart';
import 'package:vee/core/utils/vee.dart';

void main() {
  test('replaceHost keeps CDN urls and rewrites the old site host', () {
    expect(
      SiteDomainResolver.replaceHost(
        'https://old.example/videos/9?nmkey=a',
        fromHost: 'old.example',
        toBase: 'https://new.example/',
      ),
      'https://new.example/videos/9?nmkey=a',
    );
    expect(
      SiteDomainResolver.replaceHost(
        'https://cdn.example/a.jpg',
        fromHost: 'old.example',
        toBase: 'https://new.example/',
      ),
      'https://cdn.example/a.jpg',
    );
  });

  test('rewriteHistory updates the saved site and play urls together', () {
    final oldApi = Vee.encodeSiteUrl('https://old.example/');
    final history = History(
      site: Site(
        key: 'demo',
        name: 'demo',
        api: oldApi,
        url: oldApi,
        spare: oldApi,
        isUsing: 1,
        catnml: const [],
        skipAd: '',
        playUrl: 'rule4',
        spider: 'Css',
        portal: 'https://portal.example/',
      ),
      video: const Video(
        vodId: 9,
        vodName: 'Sample',
        vodPic: 'https://cdn.example/a.jpg',
        vodPlayUrl: 'https://old.example/videos/9',
      ),
      playUrls: {
        '播放': [
          PlayUrl(name: '第1集', url: 'https://old.example/play/1'),
          PlayUrl(name: '第2集', url: 'https://cdn.example/1.m3u8'),
        ],
      },
    );

    final next = SiteDomainResolver.rewriteHistory(
      history,
      fromHost: 'old.example',
      toBase: 'https://new.example/',
      encodedApi: Vee.encodeSiteUrl('https://new.example/'),
      encodedSpare: oldApi,
    );

    expect(next, isNotNull);
    expect(Vee.decodeSiteUrl(next!.site.api), 'https://new.example/');
    expect(next.video.vodPlayUrl, 'https://new.example/videos/9');
    expect(next.video.vodPic, 'https://cdn.example/a.jpg');
    expect(next.playUrls['播放']!.first.url, 'https://new.example/play/1');
    expect(next.playUrls['播放']!.last.url, 'https://cdn.example/1.m3u8');
  });

  test('rewriteFavorite updates the saved detail url', () {
    final oldApi = Vee.encodeSiteUrl('https://old.example/');
    final favorite = Favorite(
      site: Site(
        key: 'demo',
        name: 'demo',
        api: oldApi,
        url: oldApi,
        spare: oldApi,
        isUsing: 1,
        catnml: const [],
        skipAd: '',
        playUrl: 'rule4',
        spider: 'Css',
        portal: 'https://portal.example/',
      ),
      video: const Video(
        vodId: 9,
        vodName: 'Sample',
        vodPic: 'https://cdn.example/a.jpg',
        vodPlayUrl: 'https://old.example/videos/9',
      ),
    );

    final next = SiteDomainResolver.rewriteFavorite(
      favorite,
      fromHost: 'old.example',
      toBase: 'https://new.example/',
      encodedApi: Vee.encodeSiteUrl('https://new.example/'),
      encodedSpare: oldApi,
    );

    expect(next, isNotNull);
    expect(Vee.decodeSiteUrl(next!.site.api), 'https://new.example/');
    expect(next.video.vodPlayUrl, 'https://new.example/videos/9');
    expect(next.video.vodPic, 'https://cdn.example/a.jpg');
  });
}
