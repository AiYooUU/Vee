import 'package:flutter/material.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/utils/play_url_format_cache.dart';
import 'package:vee/features/tv/push/tv_push_server.dart';
import 'package:vee/features/tv/screens/tv_detail_page.dart';
import 'package:vee/features/tv/screens/tv_player_page.dart';

/// 电视端页面切换：淡入，不用手机上的侧滑。
Route<T> tvRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 220),
    reverseTransitionDuration: const Duration(milliseconds: 160),
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

Future<void> openTvDetail(BuildContext context, Site site, Video video) {
  PlayUrlFormatCache.instance.prefetch(site, video);
  return Navigator.of(
    context,
  ).push(tvRoute<void>(TvDetailPage(site: site, video: video)));
}

/// 回到外壳。播放器开着时等它释放，避免新旧播放页同时持有一个播放器。
Future<void> popToTvShell(BuildContext context) async {
  final navigator = Navigator.of(context);
  navigator.popUntil((route) => route.isFirst);
  for (var i = 0; i < 40 && TvPlayerPage.open.value; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  // playProvider 是 autoDispose，在下一帧末尾才真正释放
  await WidgetsBinding.instance.endOfFrame;
  await WidgetsBinding.instance.endOfFrame;
}

/// 手机推来的播放链接：没有站源，做一个只有这条地址的伪站源走正常播放流程，
/// 历史记录里也能再点开。多集用「名称$地址#名称$地址」。
const tvPushSiteKey = 'tv_push';

({Site site, Video video}) tvPushedMedia(TvPushEvent event) {
  final raw = event.text.trim();
  final uri = Uri.tryParse(raw.split('#').first.split(r'$').last.trim());
  final host = uri?.host ?? '';
  final name = event.name.isNotEmpty
      ? event.name
      : (host.isEmpty ? '手机推送' : host);
  final playUrl = raw.contains(r'$') ? raw : '播放\$$raw';
  final site = Site(
    key: tvPushSiteKey,
    name: '手机推送',
    api: '',
    url: uri == null || host.isEmpty ? '' : '${uri.scheme}://$host',
    spare: '',
    isUsing: 1,
    skipAd: '',
    playUrl: '',
    spider: 'push',
  );
  final video = Video(
    vodId: raw.hashCode & 0x7fffffff,
    vodName: name,
    vodPlayUrl: playUrl,
    vodRemarks: '手机推送',
  );
  return (site: site, video: video);
}

Future<void> openTvPushedPlay(BuildContext context, TvPushEvent event) async {
  final media = tvPushedMedia(event);
  await popToTvShell(context);
  if (!context.mounted) return;
  await openTvPlayer(context, site: media.site, video: media.video);
}

Future<void> openTvPlayer(
  BuildContext context, {
  required Site site,
  required Video video,
  int? videoIndex,
  String? vendorName,
  int? vendorIndex,
  Duration? position,
  bool fromHistory = false,
  Map<String, List<PlayUrl>>? playUrlMap,
}) {
  return Navigator.of(context).push(
    tvRoute<void>(
      TvPlayerPage(
        site: site,
        video: video,
        videoIndex: videoIndex,
        vendorName: vendorName,
        vendorIndex: vendorIndex,
        position: position,
        fromHistory: fromHistory,
        playUrlMap: playUrlMap,
      ),
    ),
  );
}
