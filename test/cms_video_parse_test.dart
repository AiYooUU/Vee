import 'package:flutter_test/flutter_test.dart';
import 'package:vee/core/models/category.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/spiders/spiders/cms.dart';

void main() {
  test('CMS search keeps only title matches', () {
    final videos = [
      const Video(vodId: 1, vodName: '流浪地球'),
      const Video(vodId: 2, vodName: '疯狂的石头', vodContent: '提到了流浪地球'),
      const Video(vodId: 3, vodName: '流浪地球2'),
      const Video(vodId: 4, vodName: 'The Wandering Earth'),
    ];
    final filtered = Cms.filterSearchByName(videos, ' 流浪地球 ');
    expect(filtered.map((v) => v.vodId), [1, 3]);
  });

  test('CMS video tolerates string type_id and numeric string fields', () {
    final video = Video.fromJson({
      'vod_id': '128314',
      'type_id': '9',
      'type_name': '电影',
      'vod_name': '热血警探',
      'vod_pic': 'https://cdn.example/a.jpg',
      'vod_actor': 123,
      'vod_remarks': true,
      'vod_year': 2007,
      'vod_score': 8.5,
      'vod_play_from': 'youzhi',
      'vod_play_url': '正片\$https://cdn.example/a.m3u8',
    });

    expect(video.vodId, 128314);
    expect(video.typeId, 9);
    expect(video.typeName, '电影');
    expect(video.vodName, '热血警探');
    expect(video.vodActor, '123');
    expect(video.vodRemarks, 'true');
    expect(video.vodYear, '2007');
    expect(video.vodScore, '8.5');
    expect(video.vodVendor, 'youzhi');
    expect(video.vodPlayUrl, '正片\$https://cdn.example/a.m3u8');
  });

  test('category id accepts numbers from line JSON', () {
    final category = Category.fromJson({'id': 9, 'name': '电影'});
    expect(category.id, '9');
    expect(category.name, '电影');
  });

  test('Videos.fromJsonWithKey keeps going when one item is odd', () {
    final videos = Videos.fromJsonWithKey({
      'code': '1',
      'pagecount': '3',
      'list': [
        {
          'vod_id': 1,
          'type_id': '1',
          'vod_name': 'A',
          'vod_play_url': '1\$https://a.m3u8',
        },
        'broken',
        {
          'vod_id': '2',
          'type_id': 2,
          'vod_name': 'B',
          'vod_play_url': '1\$https://b.m3u8',
        },
      ],
    }, 'list');

    expect(videos.code, 1);
    expect(videos.pagecount, 3);
    expect(videos.list.map((v) => v.vodName), ['A', 'B']);
  });
}
