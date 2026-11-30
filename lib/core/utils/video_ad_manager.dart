import 'package:vee/core/config/vee_backend.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/utils/http.dart';
import 'package:vee/core/utils/m3u8_analyzer.dart';
import 'package:vee/core/utils/m3u8_cache_manager.dart';

/// 视频去广告：拉 m3u8 后在本机用 [M3u8Analyzer] 剪掉广告切片。
/// 投屏需要 http(s) 地址时，可走自建服务端的 [removeVideoAdsRemote]。
class VideoAdManager {
  static final VideoAdManager _instance = VideoAdManager._internal();
  factory VideoAdManager() => _instance;
  VideoAdManager._internal();

  Future<String> removeVideoAds(
    Site site,
    Video video,
    PlayUrl videoUrl,
  ) async {
    var resultUrl = videoUrl.url;
    try {
      final local = await _removeAdsLocal(site, video, videoUrl);
      if (local != null) resultUrl = local;
      return resultUrl;
    } catch (_) {
      return resultUrl;
    }
  }

  /// 走自建服务端去广告，成功返回可投屏的 http(s) 地址；
  /// 未配置服务端或失败返回 null。
  Future<String?> removeVideoAdsRemote(Site site, PlayUrl videoUrl) async {
    if (!VeeBackend.isConfigured) return null;
    try {
      final response = await Http().post(
        path: VeeBackend.endpoint('/api/RemoveAd'),
        queryParameters: VeeBackend.auth,
        data: {'originUrl': videoUrl.url, 'rule': site.skipAd},
      );
      final result = response.data;
      if (result is String &&
          result.isNotEmpty &&
          (result.startsWith('http://') || result.startsWith('https://'))) {
        return result;
      }
    } catch (_) {}
    return null;
  }

  Future<String?> _removeAdsLocal(
    Site site,
    Video video,
    PlayUrl videoUrl,
  ) async {
    final playlist = await _loadMediaPlaylist(videoUrl);
    if (playlist == null) return null;

    final cleaned = M3u8Analyzer(
      content: playlist.content,
      host: playlist.host,
      path: playlist.path,
      finalUrl: playlist.finalUrl,
    ).removeAds(site.skipAd);

    if (cleaned.isEmpty) return null;

    return M3u8CacheManager().saveM3u8File(video, videoUrl, cleaned);
  }

  /// 拉取媒体 playlist（若入口是 master，跟进第一条 .m3u8）。
  Future<({String content, String host, String path, String finalUrl})?>
  _loadMediaPlaylist(PlayUrl videoUrl) async {
    try {
      final indexUrl = Uri.parse(videoUrl.url);
      // 剧踪等站：真实地址常是 `.../?name=juzong.mp4`，.mp4 在 query 里不在 path。
      // 这类直链若当 playlist 整文件下载会超时，或把二进制误当成 m3u8 写坏缓存。
      if (_isDirectMediaUrl(videoUrl.url)) {
        return null;
      }
      var response = await Http().getUri(uri: indexUrl);
      var data = response.data?.toString() ?? '';
      if (data.isEmpty) return null;

      // 必须是 HLS 文本；二进制里偶然出现 `.ts` 字节不能当 playlist
      final isHls =
          data.contains('#EXTM3U') || data.trimLeft().startsWith('#EXT');
      if (!isHls) return null;

      if (data.contains('#EXTINF') ||
          data.contains('.ts') ||
          data.contains('.jpg')) {
        final base = M3u8Analyzer.baseFromPlaylistUrl(indexUrl);
        return (
          content: data,
          host: base.host,
          path: base.path,
          finalUrl: indexUrl.toString(),
        );
      }

      final match = RegExp(r'.*\.m3u8\s*$', multiLine: true).firstMatch(data);
      if (match == null) return null;

      var m3u8Line = match.group(0)!.trim();
      final mediaUri = _resolvePlaylistUri(indexUrl, m3u8Line);
      response = await Http().getUri(uri: mediaUri);
      data = response.data?.toString() ?? '';
      if (data.isEmpty) return null;

      final base = M3u8Analyzer.baseFromPlaylistUrl(mediaUri);
      return (
        content: data,
        host: base.host,
        path: base.path,
        finalUrl: mediaUri.toString(),
      );
    } catch (_) {
      return null;
    }
  }

  Uri _resolvePlaylistUri(Uri indexUrl, String line) {
    if (line.startsWith('http://') || line.startsWith('https://')) {
      return Uri.parse(line);
    }
    return indexUrl.resolve(line);
  }

  /// path 或 query 里带媒体后缀都算直链（含 `?name=juzong.mp4`）。
  static bool _isDirectMediaUrl(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('.m3u8')) return false;
    return lower.contains('.mp4') ||
        lower.contains('.flv') ||
        lower.contains('.mkv') ||
        lower.contains('.m4a') ||
        lower.contains('mime_type=video');
  }
}
