import 'package:test/test.dart';
import 'package:vee_core/vee_core.dart';

void main() {
  group('pickTmdbResult', () {
    final search = {
      'results': [
        {'media_type': 'person', 'id': 1, 'name': '泥面人'},
        {
          'media_type': 'movie',
          'id': 10,
          'title': '泥面人',
          'release_date': '1990-01-01',
          'backdrop_path': '/old.jpg',
        },
        {
          'media_type': 'tv',
          'id': 20,
          'name': '泥面人',
          'first_air_date': '2026-03-01',
          'backdrop_path': '/new.jpg',
          'genre_ids': [18, 9648, 10765, 99999],
          'overview': ' 简介 ',
        },
      ],
    };

    test('prefers the row from the requested year', () {
      final hit = pickTmdbResult(search, title: '泥面人', year: '2026')!;
      expect(hit.type, 'tv');
      expect(hit.id, 20);
      expect(hit.backdropPath, '/new.jpg');
      expect(hit.genres, ['剧情', '悬疑', '科幻奇幻']);
      expect(hit.overview, '简介');
    });

    test('falls back to the first movie or tv row', () {
      final hit = pickTmdbResult(search, title: '别的', year: '')!;
      expect(hit.id, 10);
    });

    test('ignores people and malformed payloads', () {
      expect(
        pickTmdbResult({
          'results': [
            {'media_type': 'person', 'id': 1},
          ],
        }, title: 'x'),
        isNull,
      );
      expect(pickTmdbResult('nope', title: 'x'), isNull);
    });
  });

  test('logo language order is zh, en, then textless', () {
    final images = {
      'logos': [
        {'iso_639_1': null, 'file_path': '/none.png', 'vote_average': 9},
        {'iso_639_1': 'en', 'file_path': '/en.png', 'vote_average': 5},
        {'iso_639_1': 'zh', 'file_path': '/zh-low.png', 'vote_average': 1},
        {'iso_639_1': 'zh', 'file_path': '/zh-high.png', 'vote_average': 4},
        {'iso_639_1': 'zh', 'file_path': '/vector.svg', 'vote_average': 10},
      ],
    };
    expect(pickTmdbLogo(images), '/zh-high.png');
    expect(
      pickTmdbLogo({
        'logos': [
          {'iso_639_1': null, 'file_path': '/none.png'},
          {'iso_639_1': 'en', 'file_path': '/en.png'},
        ],
      }),
      '/en.png',
    );
    expect(pickTmdbLogo({'logos': []}), isNull);
  });

  test('backdrops without text win', () {
    expect(
      pickTmdbBackdrop({
        'backdrops': [
          {'iso_639_1': 'en', 'file_path': '/text.jpg', 'vote_average': 9},
          {'iso_639_1': null, 'file_path': '/clean.jpg', 'vote_average': 2},
        ],
      }),
      '/clean.jpg',
    );
  });

  test('artwork json round trip', () {
    const art = MediaArtwork(
      backdrop: 'b',
      logo: 'l',
      genres: ['剧情'],
      overview: 'o',
    );
    final back = MediaArtwork.fromJson(art.toJson());
    expect(back.backdrop, 'b');
    expect(back.logo, 'l');
    expect(back.genres, ['剧情']);
    expect(back.overview, 'o');
    expect(MediaArtwork.empty.isEmpty, isTrue);
  });

  test('lookup without a key is empty and makes no request', () async {
    MediaScorebook.tmdbApiKey = '';
    TmdbArtwork.resetForTest();
    final art = await TmdbArtwork.lookup(title: '泥面人', year: '2026');
    expect(art.isEmpty, isTrue);
  });
}
