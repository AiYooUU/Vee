import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/css_config.dart';
import 'package:vee/core/spiders/spiders/css_base.dart';

/// 统一的 Headless Web Spider。
///
/// 差异化配置写在 sites.json 的 `css` 字段，新增同类站源无需改代码。
class Css extends CssBase {
  Css(Site site) : super(site, resolveConfig(site));

  static CssConfig resolveConfig(Site site) {
    final config = site.css;
    if (config != null) return config;
    throw StateError(
      'Site "${site.key}" spider=Css 但缺少 css 配置，请在 sites.json 中补充',
    );
  }
}
