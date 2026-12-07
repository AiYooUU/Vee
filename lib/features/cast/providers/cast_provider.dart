import 'dart:async';
import 'package:better_native_video_player/cast.dart' as nvp_cast;
import 'package:dlna_dart/dlna.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/utils/db.dart';
import 'package:vee/core/utils/intro_skip_store.dart';
import 'package:vee/core/utils/spider_manager.dart';
import 'package:vee/core/utils/video_ad_manager.dart';
import 'package:vee/core/utils/video_url_resolver.dart';
import 'package:vee/core/utils/watch_history_store.dart';
import 'package:vee/features/cast/models/cast_state.dart';
import 'package:vee/features/cast/utils/dlna_set_url.dart';

/// 全局：是否正在投屏（播放页退后台时勿 pause）
class CastingActiveNotifier extends Notifier<bool> {
  @override
  bool build() => false;
}

final castingActiveProvider = NotifierProvider<CastingActiveNotifier, bool>(
  CastingActiveNotifier.new,
);

/// 投屏会话需跨页面保活（退出投屏页 / 退后台后仍可自动切集）
final castProvider = NotifierProvider<CastNotifier, CastState>(
  CastNotifier.new,
);

class CastNotifier extends Notifier<CastState> {
  final Map<String, nvp_cast.CastDevice> _chromecastMap = {};
  final Map<String, DLNADevice> _dlnaMap = {};

  nvp_cast.CastSession? _ccSession;
  StreamSubscription<nvp_cast.CastSessionStatus>? _ccStatusSub;
  DLNADevice? _dlnaDevice;
  DLNAManager? _dlnaSearcher;
  StreamSubscription? _dlnaDevicesSub;
  Timer? _dlnaProgressTimer;
  Timer? _searchTimeout;
  Timer? _seekSettleTimer;

  List<PlayUrl> _playUrls = [];
  Map<String, List<PlayUrl>> _playUrlsMap = {};
  Video? _video;
  Site? _site;
  bool _advancing = false;

  /// 从播放页带入的续播位置（首次投屏用完即清）
  Duration? _pendingStartAt;

  /// 用户拖动/seek 后短暂忽略远端进度回写，避免进度条闪回
  bool _ignoreRemotePosition = false;

  DateTime? _lastHistorySave;
  int _lastHistoryIndex = -1;

  @override
  CastState build() {
    // 不在 dispose 时 stop 投屏，会话由 [stopRemoteCast] 显式结束
    ref.onDispose(_cleanupSearchOnly);
    return const CastState();
  }

  Future<void> onInitialize(
    Site site,
    Video video,
    List<PlayUrl> playUrlList,
    int index, {
    Duration? initialPosition,
    Map<String, List<PlayUrl>>? playUrlMap,
  }) async {
    final sameSession =
        _site?.key == site.key &&
        _video?.vodId == video.vodId &&
        state.connectedDevice != null;

    _site = site;
    _video = video;
    _playUrls = playUrlList;
    if (playUrlMap != null && playUrlMap.isNotEmpty) {
      _playUrlsMap = Map<String, List<PlayUrl>>.from(playUrlMap);
    } else if (!sameSession || _playUrlsMap.isEmpty) {
      _playUrlsMap = {'投屏': List<PlayUrl>.from(playUrlList)};
    }
    final safeIndex = index.clamp(
      0,
      playUrlList.isEmpty ? 0 : playUrlList.length - 1,
    );
    if (!sameSession) {
      _pendingStartAt =
          (initialPosition != null && initialPosition > Duration.zero)
          ? initialPosition
          : null;
    }
    state = state.copyWith(
      currentIndex: sameSession ? state.currentIndex : safeIndex,
      videoTitle: playUrlList.isEmpty
          ? (video.vodName ?? '')
          : '${video.vodName ?? ''} - ${playUrlList[sameSession ? state.currentIndex : safeIndex].name}',
    );

    if (!sameSession) {
      await searchDevices();
    }
  }

  Future<void> searchDevices() async {
    state = state.copyWith(isSearching: true, devices: [], exception: '');
    _chromecastMap.clear();
    _dlnaMap.clear();
    _searchTimeout?.cancel();
    await _stopDlnaSearch();

    final found = <CastDeviceItem>[];

    // Chromecast（播放器自带 CASTV2）
    try {
      final devices = await nvp_cast.CastDeviceDiscovery.discover(
        timeout: const Duration(seconds: 8),
      );
      for (final d in devices) {
        _chromecastMap[d.id] = d;
        found.add(
          CastDeviceItem(
            id: 'cc:${d.id}',
            displayName: d.displayName,
            host: d.host,
            port: d.port,
            protocol: CastProtocol.chromecast,
          ),
        );
      }
    } on nvp_cast.CastDiscoveryException catch (e) {
      if (found.isEmpty) {
        state = state.copyWith(exception: 'Chromecast: ${e.message}');
      }
    } catch (e) {
      if (found.isEmpty) {
        state = state.copyWith(exception: 'Chromecast: $e');
      }
    }

    // DLNA 备选
    try {
      _dlnaSearcher = DLNAManager();
      final m = await _dlnaSearcher!.start();
      _dlnaDevicesSub = m.devices.stream.listen((deviceMap) {
        for (final entry in deviceMap.entries) {
          final device = entry.value;
          final name = device.info.friendlyName;
          if (name.contains('Wireless')) continue;
          final id = 'dlna:${entry.key}';
          _dlnaMap[id] = device;
          if (found.any((e) => e.id == id)) continue;
          found.add(
            CastDeviceItem(
              id: id,
              displayName: name,
              host: device.info.URLBase,
              port: 0,
              protocol: CastProtocol.dlna,
            ),
          );
        }
        state = state.copyWith(
          devices: List<CastDeviceItem>.from(found),
          isSearching: true,
          exception: '',
        );
      });
    } catch (e) {
      if (found.isEmpty) {
        state = state.copyWith(exception: 'DLNA: $e');
      }
    }

    state = state.copyWith(
      devices: List<CastDeviceItem>.from(found),
      isSearching: found.isEmpty,
    );

    _searchTimeout = Timer(const Duration(seconds: 20), () async {
      await _stopDlnaSearch();
      state = state.copyWith(
        isSearching: false,
        devices: List<CastDeviceItem>.from(found),
        exception: found.isEmpty && state.exception.isEmpty
            ? '未找到投屏设备，请确认手机与电视在同一 Wi‑Fi'
            : state.exception,
      );
    });
  }

  Future<void> startRemoteCast(CastDeviceItem item) async {
    final intro = (_site != null && _video != null)
        ? IntroSkipStore.get(_site!.key, '${_video!.vodId}')
        : null;
    final startAt = IntroSkipStore.resolveStart(
      pending: _pendingStartAt,
      intro: intro,
    );
    // 时长未知前不展示进度（避免出现 02:00/00:00）
    state = state.copyWith(
      connectedDevice: item,
      exception: '',
      position: Duration.zero,
      duration: Duration.zero,
    );
    _setCastingActive(true);

    try {
      if (item.protocol == CastProtocol.chromecast) {
        await _connectChromecast(item);
      } else {
        await _connectDlna(item);
      }
      await _playCurrent(startAt: startAt);
    } catch (e) {
      _setCastingActive(false);
      state = state.copyWith(clearConnected: true, exception: '$e');
    }
  }

  Future<void> _connectChromecast(CastDeviceItem item) async {
    final rawId = item.id.replaceFirst('cc:', '');
    final device = _chromecastMap[rawId];
    if (device == null) throw StateError('设备已失效，请重新搜索');

    await _ccStatusSub?.cancel();
    await _ccSession?.close();
    _stopDlnaProgress();
    try {
      await _dlnaDevice?.stop();
    } catch (_) {}
    _dlnaDevice = null;

    _ccSession = await nvp_cast.CastSession.connect(device);
    _ccStatusSub = _ccSession!.statusStream.listen(_onChromecastStatus);
  }

  Future<void> _connectDlna(CastDeviceItem item) async {
    final device = _dlnaMap[item.id];
    if (device == null) throw StateError('设备已失效，请重新搜索');

    await _ccStatusSub?.cancel();
    _ccStatusSub = null;
    await _ccSession?.close();
    _ccSession = null;

    _dlnaDevice = device;
  }

  void _onChromecastStatus(nvp_cast.CastSessionStatus status) {
    if (_ignoreRemotePosition) {
      state = state.copyWith(
        duration: status.duration ?? Duration.zero,
        isPlaying: status.isPlaying,
      );
    } else {
      state = state.copyWith(
        position: status.position,
        duration: status.duration ?? Duration.zero,
        isPlaying: status.isPlaying,
      );
      _maybeSaveHistory();
    }

    // Chromecast 播完常报 IDLE(FINISHED)，不一定把 position 推到片尾
    final finished =
        status.playerState == 'IDLE' && status.idleReason == 'FINISHED';
    final duration = status.duration ?? Duration.zero;
    final position = _ignoreRemotePosition ? state.position : status.position;
    final nearEnd =
        position > Duration.zero &&
        duration > Duration.zero &&
        position >= duration - const Duration(seconds: 1);
    if (!_advancing && (finished || nearEnd)) {
      unawaited(nextVideo());
    }
  }

  Future<void> pauseRemoteCast() async {
    try {
      if (_ccSession != null) {
        await _ccSession!.pause();
      } else {
        await _dlnaDevice?.pause();
      }
      state = state.copyWith(isPlaying: false);
    } catch (e) {
      state = state.copyWith(exception: '$e');
    }
  }

  Future<void> resumeRemoteCast() async {
    try {
      if (_ccSession != null) {
        await _ccSession!.play();
      } else {
        await _dlnaDevice?.play();
      }
      state = state.copyWith(isPlaying: true);
    } catch (e) {
      state = state.copyWith(exception: '$e');
    }
  }

  Future<void> stopRemoteCast() async {
    _maybeSaveHistory(force: true);
    _stopDlnaProgress();
    await _ccStatusSub?.cancel();
    _ccStatusSub = null;
    try {
      await _ccSession?.close();
    } catch (_) {}
    _ccSession = null;
    try {
      await _dlnaDevice?.stop();
    } catch (_) {}
    _dlnaDevice = null;
    _setCastingActive(false);
    state = state.copyWith(clearConnected: true, isPlaying: false);
  }

  Future<void> prevVideo() async {
    if (state.currentIndex <= 0 || _playUrls.length <= 1) return;
    _maybeSaveHistory(force: true);
    state = state.copyWith(currentIndex: state.currentIndex - 1);
    await _playCurrent();
    _maybeSaveHistory(force: true);
  }

  Future<void> nextVideo() async {
    if (_advancing) return;
    if (state.currentIndex + 1 >= _playUrls.length) return;
    _advancing = true;
    try {
      _maybeSaveHistory(force: true);
      state = state.copyWith(currentIndex: state.currentIndex + 1);
      await _playCurrent();
      _maybeSaveHistory(force: true);
    } finally {
      _advancing = false;
    }
  }

  Future<void> seekTo(Duration position) async {
    _beginIgnoreRemotePosition();
    state = state.copyWith(position: position);
    try {
      if (_ccSession != null) {
        await _ccSession!.seek(position);
      } else if (_dlnaDevice != null) {
        await _dlnaDevice!.seek(_formatDlnaSeek(position));
      }
      _maybeSaveHistory(force: true);
    } catch (e) {
      state = state.copyWith(exception: '$e');
    }
  }

  Future<void> _playCurrent({Duration? startAt}) async {
    if (_playUrls.isEmpty) return;
    final index = state.currentIndex.clamp(0, _playUrls.length - 1);
    final playUrl = _playUrls[index];
    final site = _site;
    final video = _video;
    if (site == null || video == null) return;

    // 切集默认跳过片头；首次投屏可用手机进度（由 startAt 传入）
    final intro = IntroSkipStore.get(site.key, '${video.vodId}');
    final resumeAt =
        startAt ?? IntroSkipStore.resolveStart(pending: null, intro: intro);
    _pendingStartAt = null;

    // 切集时先清空时长，等设备回报真实 duration 再显示
    state = state.copyWith(
      position: Duration.zero,
      duration: Duration.zero,
      exception: '',
    );

    final contentUrl = await _resolveCastContentUrl(site, playUrl);

    if (!VideoUrlResolver.isRemoteUrl(contentUrl)) {
      state = state.copyWith(exception: '投屏需要电视可访问的 HTTP/HTTPS 地址');
      return;
    }

    final title = '${video.vodName ?? ''} - ${playUrl.name}';

    if (_ccSession != null) {
      final lower = contentUrl.toLowerCase();
      final contentType =
          lower.contains('.m3u8') ||
              lower.contains('/m3u8/') ||
              lower.contains('/media/')
          ? 'application/x-mpegURL'
          : 'video/mp4';
      _beginIgnoreRemotePosition();
      await _ccSession!.loadMedia(
        contentUrl: contentUrl,
        contentType: contentType,
        title: title,
        imageUrl: video.vodPic,
        startAt: resumeAt,
      );
      await _ccSession!.play();
      state = state.copyWith(
        videoTitle: title,
        exception: '',
        isPlaying: true,
        // 仍等设备回报 duration 后再展示时间；position 由 status 回填
        position: Duration.zero,
        duration: Duration.zero,
      );
    } else if (_dlnaDevice != null) {
      try {
        await _dlnaDevice!.stop();
      } catch (_) {}
      await dlnaSetUrl(_dlnaDevice!, contentUrl, title: title);
      await _dlnaDevice!.play();
      if (resumeAt > Duration.zero) {
        // 部分盒子需等 URI 就绪后再 Seek
        await Future<void>.delayed(const Duration(milliseconds: 600));
        try {
          await _dlnaDevice!.seek(_formatDlnaSeek(resumeAt));
        } catch (_) {}
      }
      _beginIgnoreRemotePosition();
      state = state.copyWith(
        videoTitle: title,
        exception: '',
        isPlaying: true,
        position: Duration.zero,
        duration: Duration.zero,
      );
      _startDlnaProgress();
    }
  }

  /// 投屏必须是电视能打开的 http(s)。解析规则与本机播放一致；
  /// 切片广告只能交给服务端剪，本机剪出的 file 地址电视打不开。
  /// 没有自建后端时退回原始地址，电视上仍会看到广告。
  Future<String> _resolveCastContentUrl(Site site, PlayUrl playUrl) async {
    var url = playUrl.url;
    if (!VideoUrlResolver.isRemoteUrl(url)) return url;

    if (VideoUrlResolver.needsPageResolve(site, url)) {
      final spider = instance(site.spider, site);
      final real = await spider?.getPlayableUrlFromPage(url) ?? '';
      if (VideoUrlResolver.isRemoteUrl(real)) url = real;
    }

    final skipAd = DB().get<bool>(CacheKeys.skipAd) ?? true;
    if (!skipAd || _isProgressiveMedia(url)) return url;

    final remote = await VideoAdManager().removeVideoAdsRemote(
      site,
      PlayUrl(name: playUrl.name, url: url),
    );
    return remote ?? url;
  }

  /// 与本机 [VideoAdManager] 一致：mp4 / flv / mkv（含 `?name=x.mp4`）没有切片广告。
  bool _isProgressiveMedia(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('.m3u8')) return false;
    return lower.contains('.mp4') ||
        lower.contains('.flv') ||
        lower.contains('.mkv') ||
        lower.contains('.m4a') ||
        lower.contains('mime_type=video');
  }

  void _beginIgnoreRemotePosition([
    Duration settle = const Duration(milliseconds: 1500),
  ]) {
    _ignoreRemotePosition = true;
    _seekSettleTimer?.cancel();
    _seekSettleTimer = Timer(settle, () {
      _ignoreRemotePosition = false;
    });
  }

  void _startDlnaProgress() {
    _stopDlnaProgress();
    _dlnaProgressTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      final device = _dlnaDevice;
      if (device == null) return;
      try {
        final xml = await device.position();
        final duration = _parseDlnaClock(
          RegExp(
            r'<TrackDuration>([^<]+)</TrackDuration>',
          ).firstMatch(xml)?.group(1),
        );
        final position = _parseDlnaClock(
          RegExp(r'<RelTime>([^<]+)</RelTime>').firstMatch(xml)?.group(1),
        );
        if (duration != null || position != null) {
          if (_ignoreRemotePosition) {
            state = state.copyWith(duration: duration ?? state.duration);
          } else {
            state = state.copyWith(
              duration: duration ?? state.duration,
              position: position ?? state.position,
            );
            _maybeSaveHistory();
          }
        }
        final d = duration ?? state.duration;
        final p = _ignoreRemotePosition
            ? state.position
            : (position ?? state.position);
        if (!_advancing &&
            p > Duration.zero &&
            d > Duration.zero &&
            p >= d - const Duration(seconds: 2)) {
          unawaited(nextVideo());
        }
      } catch (_) {}
    });
  }

  void _stopDlnaProgress() {
    _dlnaProgressTimer?.cancel();
    _dlnaProgressTimer = null;
  }

  Future<void> _stopDlnaSearch() async {
    await _dlnaDevicesSub?.cancel();
    _dlnaDevicesSub = null;
    try {
      _dlnaSearcher?.stop();
    } catch (_) {}
    _dlnaSearcher = null;
  }

  void _setCastingActive(bool active) {
    try {
      ref.read(castingActiveProvider.notifier).state = active;
    } catch (_) {}
  }

  /// 把投屏集数/进度写入观看历史（节流，切集/停止时 force）
  void _maybeSaveHistory({bool force = false}) {
    final site = _site;
    final video = _video;
    if (site == null || video == null) return;
    if (_playUrls.isEmpty) return;

    final index = state.currentIndex.clamp(0, _playUrls.length - 1);
    final position = state.position;
    final vendorKeys = _playUrlsMap.keys.toList();
    var vendorIndex = 0;
    for (var i = 0; i < vendorKeys.length; i++) {
      final line = _playUrlsMap[vendorKeys[i]];
      if (line != null &&
          line.isNotEmpty &&
          _playUrls.isNotEmpty &&
          line.first.url == _playUrls.first.url) {
        vendorIndex = i;
        break;
      }
    }
    final vendorName = vendorKeys.isEmpty ? null : vendorKeys[vendorIndex];
    final now = DateTime.now();
    if (!force) {
      final sameEpisode = index == _lastHistoryIndex;
      final recent =
          _lastHistorySave != null &&
          now.difference(_lastHistorySave!) < const Duration(seconds: 5);
      if (sameEpisode && recent) return;
      if (position <= Duration.zero) return;
    }

    _lastHistorySave = now;
    _lastHistoryIndex = index;

    unawaited(
      WatchHistoryStore.save(
        site: site,
        video: video,
        playUrls: _playUrlsMap.isNotEmpty
            ? Map<String, List<PlayUrl>>.from(_playUrlsMap)
            : {'投屏': List<PlayUrl>.from(_playUrls)},
        videoIndex: index,
        vendorName: vendorName,
        vendorIndex: vendorIndex,
        position: position,
        allowZeroPosition: force,
        cacheCover: false,
      ),
    );
  }

  /// 返回播放页前强制落盘
  void persistHistory() => _maybeSaveHistory(force: true);

  /// 供返回播放页时同步 UI 状态
  Map<String, dynamic> currentBookmark() => {
    'videoIndex': state.currentIndex,
    'positionMs': state.position.inMilliseconds,
  };

  String _formatDlnaSeek(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  Duration? _parseDlnaClock(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final parts = raw.split(':');
    if (parts.length < 3) return null;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    final secPart = parts[2].split('.');
    final s = int.tryParse(secPart[0]) ?? 0;
    final ms = secPart.length > 1
        ? int.tryParse(secPart[1].padRight(3, '0').substring(0, 3)) ?? 0
        : 0;
    return Duration(hours: h, minutes: m, seconds: s, milliseconds: ms);
  }

  void _cleanupSearchOnly() {
    _searchTimeout?.cancel();
    _seekSettleTimer?.cancel();
    unawaited(_stopDlnaSearch());
  }
}
