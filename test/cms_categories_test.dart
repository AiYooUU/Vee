import 'package:flutter_test/flutter_test.dart';
import 'package:vee/core/spiders/spiders/cms.dart';

void main() {
  test('CMS class builds parent chips with children', () {
    final categories = Cms.buildCategoriesFromClass([
      {'type_id': 1, 'type_pid': 0, 'type_name': '电影片'},
      {'type_id': 2, 'type_pid': 0, 'type_name': '连续剧'},
      {'type_id': 6, 'type_pid': 1, 'type_name': '动作片'},
      {'type_id': 7, 'type_pid': 1, 'type_name': '喜剧片'},
      {'type_id': 13, 'type_pid': 2, 'type_name': '国产剧'},
      {'type_id': 46, 'type_pid': 0, 'type_name': '短剧'},
    ]);

    expect(categories.first.id, '/');
    expect(categories.first.name, '首页');
    expect(categories.first.hasChildren, isFalse);

    final movie = categories.firstWhere((c) => c.id == '1');
    expect(movie.name, '电影片');
    expect(movie.hasChildren, isTrue);
    expect(movie.children.map((c) => c.name), ['动作片', '喜剧片']);

    final drama = categories.firstWhere((c) => c.id == '2');
    expect(drama.children.single.name, '国产剧');

    final short = categories.firstWhere((c) => c.id == '46');
    expect(short.hasChildren, isFalse);
  });

  test('CMS class missing or empty still yields 首页', () {
    expect(Cms.buildCategoriesFromClass(null).single.id, '/');
    expect(Cms.buildCategoriesFromClass(<Object>[]).single.id, '/');
  });
}
