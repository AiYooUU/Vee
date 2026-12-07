import 'package:test/test.dart';
import 'package:vee_core/vee_core.dart';

void main() {
  test('grouped css flattens onto the existing keys and keeps meta', () {
    final flat = flattenCssConfig({
      'list': {
        'categoryUrl': '{base}/show/{id}/{page}',
        'item': '.card',
        'score': '.badge',
      },
      'search': {'url': '{base}/q/{wd}'},
      'detail': {
        'ready': '.play',
        'content': '.intro',
        'actor': '.cast',
        'playlist': {'mode': 'detailSelf', 'panel': '.play', 'link': 'a'},
      },
      'play': {'mediaHint': '/media/'},
      'rating': '.old',
    });

    expect(flat['categoryUrl'], '{base}/show/{id}/{page}');
    expect(flat['listItem'], '.card');
    expect(flat['rating'], '.badge');
    expect(flat['searchUrl'], '{base}/q/{wd}');
    expect(flat['detailReady'], '.play');
    expect(flat['mediaHint'], '/media/');
    expect(flat['meta'], {'content': '.intro', 'actor': '.cast'});
    expect(flat.containsKey('list'), isFalse);
  });

  test('wmdb row yields douban, imdb, tomato and the chinese synopsis', () {
    final profile = profileFromWmdb({
      'data': [
        {
          'doubanRating': '9.7',
          'imdbRating': '9.3',
          'rottenRating': '89',
          'year': '1994',
          'data': [
            {'name': '肖申克的救赎', 'description': '银行家蒙冤入狱', 'lang': 'Cn'},
          ],
          'actor': [
            {
              'data': [
                {'name': '蒂姆·罗宾斯', 'lang': 'Cn'},
              ],
            },
          ],
          'director': [
            {
              'data': [
                {'name': '弗兰克·德拉邦特', 'lang': 'Cn'},
              ],
            },
          ],
        },
      ],
    }, ScoreKind.values.toSet());

    expect(profile.scoreOf(ScoreKind.douban)?.value, '9.7');
    expect(profile.scoreOf(ScoreKind.imdb)?.value, '9.3');
    expect(profile.scoreOf(ScoreKind.rotten)?.compact, '89%');
    expect(profile.scoreOf(ScoreKind.metacritic), isNull);
    expect(profile.primary?.kind, ScoreKind.douban);
    expect(profile.synopsis, '银行家蒙冤入狱');
    expect(profile.actors, '蒂姆·罗宾斯');
  });

  test('a single requested kind drops the others', () {
    final profile = profileFromWmdb({
      'data': [
        {'doubanRating': '8.1', 'imdbRating': '7.4', 'year': '2020'},
      ],
    }, {ScoreKind.imdb});

    expect(profile.scores.map((s) => s.kind), [ScoreKind.imdb]);
    expect(profile.primary?.value, '7.4');
  });
}
