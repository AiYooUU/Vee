import 'package:vee/core/models/site.dart';

/// 线路站源 JSON 解析结果：站源列表 + 可选全局背景图。
class SiteCatalog {
  const SiteCatalog({
    required this.sites,
    this.wallpaperUrl = '',
  });

  final List<Site> sites;

  /// 线路默认背景图；用户自定义壁纸优先于它。
  final String wallpaperUrl;

  static const empty = SiteCatalog(sites: []);
}
