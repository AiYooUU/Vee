import 'package:vee/core/models/site.dart';
import 'package:vee/core/utils/vee.dart';

/// 站源发布页（回家路）。sites.json 里的 `portal` 与 api/url/spare 一样用 base64，
/// 也兼容明文 `http(s)://`；`portalProbe` 是判断镜像域名可用的首页特征。
class SitePortal {
  SitePortal._();

  /// 解码后的发布页地址；未配置时返回 null。
  static String? of(Site site) {
    final decoded = decodePortal(site.portal);
    return decoded.isEmpty ? null : decoded;
  }

  static List<String> probeOf(Site site) => site.portalProbe;

  /// 优先按 base64 解；已是明文 URL 则原样用。
  static String decodePortal(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) return '';
    final lower = value.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return value;
    }
    try {
      final decoded = Vee.decodeSiteUrl(value).trim();
      if (decoded.toLowerCase().startsWith('http://') ||
          decoded.toLowerCase().startsWith('https://')) {
        return decoded;
      }
    } catch (_) {}
    return '';
  }
}
