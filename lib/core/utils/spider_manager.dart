import 'package:vee/core/models/site.dart';
import 'package:vee/core/spiders/spider.dart';
import 'package:vee/core/spiders/spiders/cms.dart';
import 'package:vee/core/spiders/spiders/douban.dart';
import 'package:vee/core/spiders/spiders/css.dart';

/// ************************************************/
/// 类名与实例化方法的映射表
/// key: 类名
/// value: 实例化方法
/// ************************************************/
final classRegistry = <String, ISpider Function(Site site)>{
  'douban': (Site site) => Douban(),
  'Cms': (Site site) => Cms(site),
  'cms': (Site site) => Cms(site),
  // Headless Web：配置在 sites.json 的 css 字段
  'Css': (Site site) => Css(site),
  'css': (Site site) => Css(site),
};

/// ************************************************/
/// 根据类名创建爬虫实例
/// ************************************************/
ISpider? instance(String? className, Site site) {
  final factory = classRegistry[className];
  if (factory == null) return null;
  return factory(site);
}
