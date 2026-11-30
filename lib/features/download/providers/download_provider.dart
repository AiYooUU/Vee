import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:ffmpeg_kit_flutter_new_min/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min/return_code.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/utils/app_storage.dart';
import 'package:vee/core/utils/gallery_export.dart';
import 'package:vee/core/utils/db.dart';
import 'package:vee/core/utils/http.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/core/utils/video_url_resolver.dart';
import 'package:vee/features/download/models/download_task.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

final downloadProvider = NotifierProvider<DownloadNotifier, DownloadUiState>(
  DownloadNotifier.new,
);

class DownloadUiState {
  const DownloadUiState({
    this.tasks = const [],
    this.ready = false,
    this.isConversionRunning = false,
    this.conversionProgress,
    this.conversionLabel,
    this.conversionCompleted = 0,
    this.conversionTotal = 0,
  });

  final List<DownloadTask> tasks;
  final bool ready;
  final bool isConversionRunning;
  final double? conversionProgress;
  final String? conversionLabel;
  final int conversionCompleted;
  final int conversionTotal;

  List<DownloadTask> get activeTasks => tasks
      .where(
        (t) =>
            t.status == DownloadStatus.downloading ||
            t.status == DownloadStatus.waiting ||
            t.status == DownloadStatus.paused ||
            t.status == DownloadStatus.failed,
      )
      .toList();

  List<DownloadTask> get completedTasks =>
      tasks.where((t) => t.status == DownloadStatus.completed).toList();

  DownloadUiState copyWith({
    List<DownloadTask>? tasks,
    bool? ready,
    bool? isConversionRunning,
    double? conversionProgress,
    String? conversionLabel,
    int? conversionCompleted,
    int? conversionTotal,
    bool clearConversion = false,
    bool clearConversionProgress = false,
  }) {
    return DownloadUiState(
      tasks: tasks ?? this.tasks,
      ready: ready ?? this.ready,
      isConversionRunning: isConversionRunning ?? this.isConversionRunning,
      conversionProgress: clearConversion || clearConversionProgress
          ? null
          : conversionProgress ?? this.conversionProgress,
      conversionLabel: clearConversion
          ? null
          : conversionLabel ?? this.conversionLabel,
      conversionCompleted: conversionCompleted ?? this.conversionCompleted,
      conversionTotal: conversionTotal ?? this.conversionTotal,
    );
  }
}

class Mp4Pick {
  const Mp4Pick({required this.taskId, required this.episodeIndex});

  final String taskId;
  final int episodeIndex;
}

class Mp4BatchResult {
  const Mp4BatchResult({
    required this.errors,
    required this.converted,
    required this.savedToGallery,
    required this.readyToTrim,
    this.galleryError,
  });

  final List<String> errors;
  final int converted;
  final int savedToGallery;
  final String? galleryError;
  final List<Mp4Pick> readyToTrim;
}

class _ConversionTarget {
  const _ConversionTarget({required this.task, required this.episode});

  final DownloadTask task;
  final DownloadEpisode episode;
}

class _SegmentEntry {
  _SegmentEntry({
    required this.lineIndex,
    required this.url,
    required this.localPath,
    required this.replacementLine,
  });

  final int lineIndex;
  final String url;
  final String localPath;
  final String replacementLine;
}

class DownloadNotifier extends Notifier<DownloadUiState> {
  final Map<String, CancelToken> _cancelTokens = {};
  final Map<String, DateTime> _progressStartedAt = {};
  final Map<String, double> _progressStartValues = {};
  final Set<String> _activeIds = {};
  final Set<String> _convertingIds = {};
  bool _conversionRunning = false;

  @override
  DownloadUiState build() {
    ref.onDispose(() {
      for (final t in _cancelTokens.values) {
        if (!t.isCancelled) t.cancel();
      }
    });
    Future.microtask(_init);
    return const DownloadUiState();
  }

  Future<void> _init() async {
    final saved = DB().get<List<String>>(CacheKeys.downloadTasks) ?? [];
    final tasks = <DownloadTask>[];
    for (final raw in saved) {
      try {
        final task = DownloadTask.deserialize(raw);
        if (task.status == DownloadStatus.downloading) {
          task.status = DownloadStatus.paused;
          task.speed = 0;
        }
        tasks.add(task);
      } catch (_) {}
    }
    state = DownloadUiState(tasks: tasks, ready: true);
  }

  Future<void> _startNextEpisode(DownloadTask task) async {
    DownloadEpisode? next;
    for (final e in task.episodes) {
      if (!e.completed) {
        next = e;
        break;
      }
    }
    if (next == null) {
      task.status = DownloadStatus.completed;
      task.progress = 1;
      task.estimatedRemainingSeconds = null;
      _progressStartedAt.remove(task.id);
      _progressStartValues.remove(task.id);
      task.completeTime = DateTime.now();
      await _persist();
      _emit();
      await _maybeDisableWakelock();
      return;
    }

    task.progress = task.totalEpisodes == 0
        ? 0
        : task.finishedEpisodes / task.totalEpisodes;
    task.status = DownloadStatus.downloading;
    task.errorMessage = null;
    task.estimatedRemainingSeconds = null;
    _progressStartedAt[task.id] = DateTime.now();
    _progressStartValues[task.id] = task.progress;
    _emit();

    final cancel = CancelToken();
    _cancelTokens[task.id] = cancel;
    _activeIds.add(task.id);
    await WakelockPlus.enable();

    try {
      // 先解析播放页 → 直链，再去广告；失败回退原始地址
      final prepared = await _preparePlaylist(
        task: task,
        episode: next,
        cancel: cancel,
      );
      final headers = _downloadHeaders(task, next);

      if (prepared.isProgressive) {
        await _downloadProgressive(
          task,
          next,
          prepared.mediaUrl,
          cancel,
          headers: headers,
        );
      } else {
        await _downloadHlsEpisode(
          task,
          next,
          localM3u8Path: prepared.localM3u8Path!,
          resolveBaseUrl: prepared.mediaUrl,
          cancel: cancel,
          headers: headers,
        );
      }
    } catch (e) {
      if (e is DioException && CancelToken.isCancel(e)) {
        if (task.status != DownloadStatus.paused) {
          task.status = DownloadStatus.paused;
        }
        task.errorMessage = null;
      } else {
        task.status = DownloadStatus.failed;
        task.errorMessage = '$e';
      }
      task.speed = 0;
      task.estimatedRemainingSeconds = null;
      _progressStartedAt.remove(task.id);
      _progressStartValues.remove(task.id);
      await _persist();
      _emit();
    } finally {
      _cancelTokens.remove(task.id);
      _activeIds.remove(task.id);
      await _maybeDisableWakelock();
    }
  }

  /// 播放页 → 直链（含本地 Headless）+ 去广告；失败走原 URL
  Future<({bool isProgressive, String mediaUrl, String? localM3u8Path})>
  _preparePlaylist({
    required DownloadTask task,
    required DownloadEpisode episode,
    required CancelToken cancel,
  }) async {
    final skipAd = DB().get<bool>(CacheKeys.skipAd) ?? true;
    final headers = _downloadHeaders(task, episode);
    var sourceUrl = episode.playUrl.url;
    try {
      final resolved = await VideoUrlResolver.resolve(
        site: task.site,
        video: task.video,
        playUrl: episode.playUrl,
        skipAd: skipAd,
      );
      if (resolved.isNotEmpty) {
        sourceUrl = resolved.startsWith('file://')
            ? resolved.replaceFirst('file://', '')
            : resolved;
      }
    } catch (_) {
      sourceUrl = episode.playUrl.url;
    }

    // 本地去广告 m3u8
    if (!sourceUrl.startsWith('http') &&
        (sourceUrl.endsWith('.m3u8') || await File(sourceUrl).exists())) {
      final epDir = await AppStorage.videoDownloadDir(
        siteKey: task.site.key,
        vodId: '${task.video.vodId}',
        episodeName: episode.playUrl.name,
      );
      final target = File('${epDir.path}/index.m3u8');
      final src = File(sourceUrl);
      if (src.absolute.path != target.absolute.path) {
        await src.copy(target.path);
      }
      return (
        isProgressive: false,
        mediaUrl: episode.playUrl.url,
        localM3u8Path: target.path,
      );
    }

    if (sourceUrl.contains('.m3u8') ||
        await _looksLikeHls(sourceUrl, headers: headers)) {
      var content = await _fetchText(sourceUrl, headers: headers);
      var mediaUrl = sourceUrl;
      if (content.contains('#EXT-X-STREAM-INF')) {
        final variant = _pickBestVariant(content, sourceUrl);
        if (variant != null) {
          content = await _fetchText(variant, headers: headers);
          mediaUrl = variant;
        }
      }
      // 若 playlist 里直接是 mp4
      final progressive = _findProgressiveInPlaylist(content, mediaUrl);
      if (progressive != null) {
        return (
          isProgressive: true,
          mediaUrl: progressive,
          localM3u8Path: null,
        );
      }

      final epDir = await AppStorage.videoDownloadDir(
        siteKey: task.site.key,
        vodId: '${task.video.vodId}',
        episodeName: episode.playUrl.name,
      );
      final localPath = '${epDir.path}/index.m3u8';
      await File(localPath).writeAsString(content);
      return (
        isProgressive: false,
        mediaUrl: mediaUrl,
        localM3u8Path: localPath,
      );
    }

    return (isProgressive: true, mediaUrl: sourceUrl, localM3u8Path: null);
  }

  /// 防盗链：Referer 用原始播放页，不用 CDN 直链域名
  Map<String, String> _downloadHeaders(
    DownloadTask task,
    DownloadEpisode episode,
  ) {
    return VideoUrlResolver.httpHeaders(
      site: task.site,
      mediaUrl: episode.playUrl.url,
    );
  }

  Future<void> _downloadProgressive(
    DownloadTask task,
    DownloadEpisode episode,
    String url,
    CancelToken cancel, {
    required Map<String, String> headers,
  }) async {
    final epDir = await AppStorage.videoDownloadDir(
      siteKey: task.site.key,
      vodId: '${task.video.vodId}',
      episodeName: episode.playUrl.name,
    );
    final ext = _guessExt(url);
    final filename = 'video$ext';
    final savePath = '${epDir.path}/$filename';
    episode.localPath = savePath;
    episode.taskId = 'prog_${task.id}_${episode.index}';
    await _persist();

    // 断点：已有完整文件则跳过
    final existing = File(savePath);
    if (await existing.exists() && await existing.length() > 0) {
      episode.completed = true;
      episode.taskId = null;
      _finishEpisode(task);
      return;
    }

    await _dioDownloadWithRetry(
      url,
      savePath,
      cancel: cancel,
      headers: headers,
      onSpeed: (s) {
        task.speed = s;
        _updateRemainingTime(task);
        _emit();
      },
      onProgress: (received, total) {
        if (total > 0) {
          final ep = (received / total).clamp(0.0, 1.0);
          task.progress = task.totalEpisodes == 0
              ? ep
              : (task.finishedEpisodes + ep) / task.totalEpisodes;
          _updateRemainingTime(task);
          _emit();
        }
      },
    );

    if (cancel.isCancelled) {
      task.status = DownloadStatus.paused;
      task.speed = 0;
      task.estimatedRemainingSeconds = null;
      await _persist();
      _emit();
      return;
    }

    episode.completed = true;
    episode.taskId = null;
    task.speed = 0;
    _finishEpisode(task);
  }

  Future<void> _downloadHlsEpisode(
    DownloadTask task,
    DownloadEpisode episode, {
    required String localM3u8Path,
    required String resolveBaseUrl,
    required CancelToken cancel,
    required Map<String, String> headers,
  }) async {
    final epDir = await AppStorage.videoDownloadDir(
      siteKey: task.site.key,
      vodId: '${task.video.vodId}',
      episodeName: episode.playUrl.name,
    );
    final targetM3u8 = File('${epDir.path}/index.m3u8');
    final src = File(localM3u8Path);
    if (src.absolute.path != targetM3u8.absolute.path) {
      await src.copy(targetM3u8.path);
    }

    final lines = (await targetM3u8.readAsString()).split(RegExp(r'\r?\n'));
    final outputLines = List<String>.from(lines);
    final entries = <_SegmentEntry>[];

    for (var i = 0; i < lines.length; i++) {
      final trimmed = lines[i].trim();
      if (trimmed.isEmpty) continue;

      final isKeyOrMap =
          trimmed.startsWith('#EXT-X-KEY') || trimmed.startsWith('#EXT-X-MAP');
      if (isKeyOrMap && trimmed.contains('URI=')) {
        final uriMatch = RegExp(r'URI="([^"]+)"').firstMatch(trimmed);
        if (uriMatch == null) continue;
        final rawUri = uriMatch.group(1)!;
        if (rawUri.startsWith('file:')) continue;
        // 根路径 `/hls/key` 是站点上的地址，不是本机文件。
        if (!rawUri.contains('://') &&
            !rawUri.startsWith('/') &&
            !rawUri.startsWith('//') &&
            File('${epDir.path}/$rawUri').existsSync()) {
          continue;
        }
        final resolved = _resolveUrl(rawUri, resolveBaseUrl);
        final fileName = _safeName(
          Uri.parse(resolved).pathSegments.isEmpty
              ? 'key_$i.key'
              : Uri.parse(resolved).pathSegments.last,
        );
        outputLines[i] = lines[i].replaceFirst(rawUri, fileName);
        entries.add(
          _SegmentEntry(
            lineIndex: i,
            url: resolved,
            localPath: '${epDir.path}/$fileName',
            replacementLine: outputLines[i],
          ),
        );
        continue;
      }

      if (trimmed.startsWith('#')) continue;
      if (!_isMediaSegment(trimmed)) continue;

      final resolved = _resolveUrl(trimmed, resolveBaseUrl);
      final rawName = Uri.parse(resolved).pathSegments.isEmpty
          ? 'seg_$i.ts'
          : Uri.parse(resolved).pathSegments.last;
      final fileName = '${i.toString().padLeft(5, '0')}_${_safeName(rawName)}';
      outputLines[i] = fileName;
      entries.add(
        _SegmentEntry(
          lineIndex: i,
          url: resolved,
          localPath: '${epDir.path}/$fileName',
          replacementLine: fileName,
        ),
      );
    }

    episode.localPath = targetM3u8.path;
    episode.taskId = 'hls_${task.id}_${episode.index}';
    await _persist();

    if (entries.isEmpty) {
      await targetM3u8.writeAsString(outputLines.join('\n'));
      episode.completed = true;
      episode.taskId = null;
      _finishEpisode(task);
      return;
    }

    const concurrency = 3;
    var completed = 0;
    final total = entries.length;
    var cursor = 0;

    Future<void> worker() async {
      while (true) {
        if (cancel.isCancelled) return;
        final index = cursor++;
        if (index >= entries.length) return;
        final entry = entries[index];
        final out = File(entry.localPath);
        // 断点续传：已有分片跳过
        if (!await out.exists() || await out.length() == 0) {
          await _dioDownloadWithRetry(
            entry.url,
            entry.localPath,
            cancel: cancel,
            headers: headers,
            onSpeed: (speed) {
              task.speed = speed;
              _updateRemainingTime(task);
              _emit();
            },
          );
        }
        outputLines[entry.lineIndex] = entry.replacementLine;
        completed++;
        final segProgress = completed / total;
        task.progress = task.totalEpisodes == 0
            ? segProgress
            : (task.finishedEpisodes + segProgress) / task.totalEpisodes;
        task.status = DownloadStatus.downloading;
        _updateRemainingTime(task);
        _emit();
      }
    }

    await Future.wait(List.generate(concurrency, (_) => worker()));

    if (cancel.isCancelled) {
      // 暂停前写下当前相对路径版 m3u8，方便续传后对齐
      await targetM3u8.writeAsString(outputLines.join('\n'));
      task.status = DownloadStatus.paused;
      task.speed = 0;
      task.estimatedRemainingSeconds = null;
      await _persist();
      _emit();
      return;
    }

    await targetM3u8.writeAsString(outputLines.join('\n'));
    episode.completed = true;
    episode.taskId = null;
    task.speed = 0;
    _finishEpisode(task);
  }

  void _finishEpisode(DownloadTask task) {
    task.progress = task.totalEpisodes == 0
        ? 1
        : task.finishedEpisodes / task.totalEpisodes;
    if (task.finishedEpisodes >= task.totalEpisodes) {
      task.status = DownloadStatus.completed;
      task.completeTime = DateTime.now();
      task.progress = 1;
      task.estimatedRemainingSeconds = null;
      _progressStartedAt.remove(task.id);
      _progressStartValues.remove(task.id);
      unawaited(_persist());
      _emit();
      unawaited(_maybeDisableWakelock());
    } else {
      unawaited(_persist());
      _emit();
      unawaited(_startNextEpisode(task));
    }
  }

  void _updateRemainingTime(DownloadTask task) {
    final startedAt = _progressStartedAt[task.id];
    final startProgress = _progressStartValues[task.id];
    if (startedAt == null ||
        startProgress == null ||
        task.speed <= 0 ||
        task.progress <= startProgress ||
        task.progress >= 1) {
      task.estimatedRemainingSeconds = null;
      return;
    }

    final progressDelta = task.progress - startProgress;
    final elapsedSeconds =
        DateTime.now().difference(startedAt).inMilliseconds / 1000;
    if (elapsedSeconds <= 0 || progressDelta <= 0) {
      task.estimatedRemainingSeconds = null;
      return;
    }

    task.estimatedRemainingSeconds =
        (elapsedSeconds * (1 - task.progress) / progressDelta).ceil();
  }

  Future<void> _dioDownloadWithRetry(
    String url,
    String savePath, {
    required CancelToken cancel,
    Map<String, String>? headers,
    void Function(double speed)? onSpeed,
    void Function(int received, int total)? onProgress,
    int maxRetries = 3,
  }) async {
    Object? lastError;
    final reqHeaders =
        headers ?? <String, String>{'user-agent': Vee.getRandomUA()};
    for (var attempt = 0; attempt < maxRetries; attempt++) {
      if (cancel.isCancelled) {
        throw DioException(
          requestOptions: RequestOptions(path: url),
          type: DioExceptionType.cancel,
        );
      }
      try {
        final tmp = '$savePath.part';
        var last = 0;
        final sw = Stopwatch()..start();
        await Http().createDio().download(
          url,
          tmp,
          cancelToken: cancel,
          options: Options(
            responseType: ResponseType.bytes,
            receiveTimeout: const Duration(minutes: 2),
            sendTimeout: const Duration(seconds: 30),
            headers: reqHeaders,
            validateStatus: (s) => s != null && s >= 200 && s < 400,
          ),
          onReceiveProgress: (count, total) {
            onProgress?.call(count, total);
            final elapsed = sw.elapsedMilliseconds;
            if (elapsed >= 300) {
              final delta = count - last;
              if (delta > 0) onSpeed?.call(delta / elapsed * 1000);
              last = count;
              sw
                ..reset()
                ..start();
            }
          },
        );
        final part = File(tmp);
        if (await part.exists()) {
          final dest = File(savePath);
          if (await dest.exists()) await dest.delete();
          await part.rename(savePath);
        }
        return;
      } catch (e) {
        lastError = e;
        if (e is DioException && CancelToken.isCancel(e)) rethrow;
        await Future<void>.delayed(Duration(milliseconds: 400 * (attempt + 1)));
      }
    }
    throw lastError ?? StateError('下载失败: $url');
  }

  String _resolveUrl(String ref, String base) {
    if (ref.startsWith('http://') || ref.startsWith('https://')) return ref;
    try {
      return Uri.parse(base).resolve(ref).toString();
    } catch (_) {
      return ref;
    }
  }

  bool _isMediaSegment(String line) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) return false;
    // 媒体列表里除了嵌套 m3u8，其余 URI 都是分片。没有后缀的地址也要下。
    return !trimmed.toLowerCase().contains('.m3u8');
  }

  String? _pickBestVariant(String master, String masterUrl) {
    final lines = master.split(RegExp(r'\r?\n'));
    var bestBw = -1;
    String? bestUrl;
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (!line.startsWith('#EXT-X-STREAM-INF')) continue;
      final bw =
          int.tryParse(
            RegExp(r'BANDWIDTH=(\d+)').firstMatch(line)?.group(1) ?? '',
          ) ??
          0;
      for (var j = i + 1; j < lines.length; j++) {
        final u = lines[j].trim();
        if (u.isEmpty || u.startsWith('#')) continue;
        if (bw >= bestBw) {
          bestBw = bw;
          bestUrl = Uri.parse(masterUrl).resolve(u).toString();
        }
        break;
      }
    }
    return bestUrl;
  }

  String? _findProgressiveInPlaylist(String body, String base) {
    for (final line in body.split('\n')) {
      final t = line.trim();
      if (t.isEmpty || t.startsWith('#')) continue;
      if (t.contains('.mp4') && !t.contains('.m3u8')) {
        return t.startsWith('http') ? t : Uri.parse(base).resolve(t).toString();
      }
    }
    return null;
  }

  Future<String> _fetchText(String url, {Map<String, String>? headers}) async {
    final resp = await Http().createDio().get<String>(
      url,
      options: Options(
        responseType: ResponseType.plain,
        headers:
            headers ?? <String, String>{'user-agent': Vee.getRandomUA()},
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 15),
      ),
    );
    return resp.data ?? '';
  }

  Future<bool> _looksLikeHls(String url, {Map<String, String>? headers}) async {
    if (!url.startsWith('http')) return false;
    try {
      return (await _fetchText(url, headers: headers)).contains('#EXTM3U');
    } catch (_) {
      return false;
    }
  }

  String _taskKey(Site site, Video video) => '${site.key}-${video.vodId}';

  String _episodeKey(DownloadEpisode e) => '${e.index}::${e.playUrl.url}';

  DownloadTask? findTask(Site site, Video video) {
    final key = _taskKey(site, video);
    for (final t in state.tasks) {
      if (_taskKey(t.site, t.video) == key) return t;
    }
    return null;
  }

  /// 已下载完成的播放地址集合（按 url 匹配，兼容线路 index 差异）
  Set<String> completedUrlsFor(Site site, Video video) {
    final task = findTask(site, video);
    if (task == null) return const {};
    return {
      for (final e in task.episodes)
        if (e.completed && e.playUrl.url.isNotEmpty) e.playUrl.url,
    };
  }

  bool isUrlDownloaded(Site site, Video video, String url) {
    if (url.isEmpty) return false;
    return completedUrlsFor(site, video).contains(url);
  }

  bool canConvertTask(DownloadTask task) =>
      task.episodes.any(_isConvertibleEpisode);

  bool taskHasMp4(DownloadTask task) => task.episodes.any(
    (episode) => episode.localPath?.toLowerCase().endsWith('.mp4') == true,
  );

  bool episodeKeepsOriginal(DownloadEpisode episode) {
    final path = episode.localPath;
    if (path == null || !path.toLowerCase().endsWith('.mp4')) return false;
    return File('${File(path).parent.path}/index.m3u8').existsSync();
  }

  bool taskKeepsOriginal(DownloadTask task) =>
      task.episodes.any(episodeKeepsOriginal);

  bool isConverting(String taskId) => _convertingIds.contains(taskId);

  Future<Mp4BatchResult> convertTaskToMp4(String id) {
    final task = _find(id);
    final picks = <Mp4Pick>[
      if (task != null)
        for (final episode in task.episodes)
          if (_isConvertibleEpisode(episode))
            Mp4Pick(taskId: id, episodeIndex: episode.index),
    ];
    return convertEpisodes(picks);
  }

  Future<Mp4BatchResult> convertEpisodes(List<Mp4Pick> picks) async {
    if (_conversionRunning) throw StateError('已有视频转换任务正在进行');
    _conversionRunning = true;
    final seen = <String>{};
    final targets = <_ConversionTarget>[];
    for (final pick in picks) {
      if (!seen.add('${pick.taskId}:${pick.episodeIndex}')) continue;
      final task = _find(pick.taskId);
      if (task == null || task.status != DownloadStatus.completed) continue;
      for (final episode in task.episodes) {
        if (episode.index != pick.episodeIndex) continue;
        if (!_isConvertibleEpisode(episode)) continue;
        targets.add(_ConversionTarget(task: task, episode: episode));
      }
    }
    final errors = <String>[];
    final readyToTrim = <Mp4Pick>[];
    var converted = 0;
    var savedToGallery = 0;
    String? galleryError;
    var processed = 0;
    for (var i = 0; i < targets.length; i++) {
      final episode = targets[i].episode;
      episode.queued = i != 0;
      episode.converting = i == 0;
      episode.conversionProgress = i == 0 ? 0 : null;
    }
    state = state.copyWith(
      isConversionRunning: true,
      conversionProgress: targets.isEmpty ? 1 : 0,
      conversionCompleted: 0,
      conversionTotal: targets.length,
      conversionLabel: targets.isEmpty ? null : '准备转换',
    );
    _emit();
    try {
      for (final target in targets) {
        final task = target.task;
        final episode = target.episode;
        final playlist = File(episode.localPath!);
        final episodeLabel = episode.playUrl.name;
        episode.queued = false;
        episode.converting = true;
        episode.conversionProgress = 0;
        _convertingIds.add(task.id);
        state = state.copyWith(
          conversionLabel: '${task.video.vodName ?? ''} · $episodeLabel',
        );
        _emit();

        try {
          if (!await playlist.exists()) {
            throw FileSystemException('本地播放列表不存在', playlist.path);
          }
          final duration = await _playlistDuration(playlist);
          final outputPath = '${playlist.parent.path}/video.mp4';
          final output = File(outputPath);
          if (!await output.exists() || await output.length() == 0) {
            final failure = await _transcodeToMp4(
              playlist: playlist,
              outputPath: outputPath,
              duration: duration,
              onProgress: (ratio) {
                episode.conversionProgress = ratio;
                state = state.copyWith(
                  conversionProgress: ratio == null
                      ? null
                      : ((processed + ratio) / targets.length).clamp(0.0, 1.0),
                  clearConversionProgress: ratio == null,
                );
                _emit();
              },
            );
            if (failure != null) throw StateError(failure);
          }
          episode.localPath = outputPath;
          episode.conversionProgress = 1;
          await _persist();
          converted++;
          final saved = await GalleryExport.saveVideo(
            outputPath,
            displayName: _galleryName(task, episode),
          );
          if (saved == null) {
            savedToGallery++;
          } else {
            galleryError ??= saved;
          }
          if (episodeKeepsOriginal(episode)) {
            readyToTrim.add(
              Mp4Pick(taskId: task.id, episodeIndex: episode.index),
            );
          }
        } catch (error) {
          errors.add('${task.video.vodName ?? ''} · $episodeLabel：$error');
        } finally {
          processed++;
          episode.converting = false;
          episode.queued = false;
          episode.conversionProgress = null;
          _convertingIds.remove(task.id);
          state = state.copyWith(
            conversionProgress: targets.isEmpty ? 1 : processed / targets.length,
            conversionCompleted: processed,
          );
          _emit();
        }
      }
      if (targets.isEmpty) {
        errors.add('没有可转换的视频');
      }
      return Mp4BatchResult(
        errors: errors,
        converted: converted,
        savedToGallery: savedToGallery,
        galleryError: galleryError,
        readyToTrim: readyToTrim,
      );
    } finally {
      for (final target in targets) {
        target.episode.converting = false;
        target.episode.queued = false;
        target.episode.conversionProgress = null;
      }
      _convertingIds.clear();
      _conversionRunning = false;
      state = state.copyWith(isConversionRunning: false, clearConversion: true);
      _emit();
    }
  }

  Future<String?> saveTaskToGallery(String taskId) async {
    final task = _find(taskId);
    if (task == null) return '找不到这个下载';
    var saved = 0;
    String? error;
    for (final episode in task.episodes) {
      final path = episode.localPath;
      if (path == null || !path.toLowerCase().endsWith('.mp4')) continue;
      final file = File(path);
      if (!await file.exists() || await file.length() == 0) continue;
      final failure = await GalleryExport.saveVideo(
        path,
        displayName: _galleryName(task, episode),
      );
      if (failure == null) {
        saved++;
      } else {
        error ??= failure;
      }
    }
    if (saved == 0) return error ?? '没有可放入相册的 MP4';
    if (error != null) return '已放入相册 $saved 个，其余失败：$error';
    return null;
  }

  Future<int> deleteOriginalMedia(List<Mp4Pick> picks) async {
    var removed = 0;
    final seen = <String>{};
    for (final pick in picks) {
      if (!seen.add('${pick.taskId}:${pick.episodeIndex}')) continue;
      final task = _find(pick.taskId);
      if (task == null) continue;
      for (final episode in task.episodes) {
        if (episode.index != pick.episodeIndex) continue;
        if (await _deleteEpisodeOriginal(episode)) removed++;
      }
    }
    if (removed > 0) _emit();
    return removed;
  }

  bool _isConvertibleEpisode(DownloadEpisode episode) =>
      episode.completed &&
      episode.localPath?.toLowerCase().endsWith('.m3u8') == true;

  String _galleryName(DownloadTask task, DownloadEpisode episode) {
    final raw = '${task.video.vodName ?? 'video'} ${episode.playUrl.name}';
    final cleaned = raw
        .replaceAll(RegExp(r'[\\/:*?"<>|\n\r]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final stem = cleaned.isEmpty
        ? 'video'
        : (cleaned.length > 70 ? cleaned.substring(0, 70) : cleaned);
    return '$stem.mp4';
  }

  Future<bool> _deleteEpisodeOriginal(DownloadEpisode episode) async {
    final path = episode.localPath;
    if (path == null || !path.toLowerCase().endsWith('.mp4')) return false;
    final mp4 = File(path);
    if (!await mp4.exists() || await mp4.length() == 0) return false;
    final dir = mp4.parent;
    final playlist = File('${dir.path}/index.m3u8');
    if (!await playlist.exists()) return false;
    final keep = _fileName(mp4.path);
    await for (final entity in dir.list(followLinks: false)) {
      if (_fileName(entity.path) == keep) continue;
      if (entity is Directory) {
        await _deleteTree(entity);
      } else {
        try {
          await entity.delete();
        } catch (_) {}
      }
    }
    return !await playlist.exists();
  }

  String _fileName(String path) {
    final normalized = path.replaceAll('\\', '/');
    final slash = normalized.lastIndexOf('/');
    return slash < 0 ? normalized : normalized.substring(slash + 1);
  }

  /// 精简版 ffmpeg 读 HLS 列表会报 Invalid data。
  /// 本地解开 AES-128 后，按分片封装，不再把 m3u8 交给 ffmpeg。
  Future<String?> _transcodeToMp4({
    required File playlist,
    required String outputPath,
    required double? duration,
    required void Function(double? ratio) onProgress,
  }) async {
    final stale = File('${playlist.parent.path}/ffmpeg_index.m3u8');
    if (await stale.exists()) await stale.delete();
    final work = Directory('${playlist.parent.path}/.mp4tmp');
    if (await work.exists()) await _deleteTree(work);
    await work.create();
    final staged = File('${work.path}/out.mp4');
    try {
      onProgress(null);
      final parsed = _readLocalPieces(playlist);
      if (parsed.error != null) return parsed.error;
      final pieces = parsed.pieces;
      if (pieces.isEmpty) return '没有可转换的本地分片';
      final stagedFiles = await _stagePieces(work, pieces);
      if (stagedFiles.error != null) return stagedFiles.error;
      var error = stagedFiles.fragmented
          ? await _remuxJoined(
              work,
              stagedFiles.files,
              staged,
              duration,
              onProgress,
            )
          : await _concatFiles(
              work,
              stagedFiles.files,
              staged,
              duration,
              onProgress,
            );
      if (error != null && !stagedFiles.fragmented) {
        error = await _remuxJoined(
          work,
          stagedFiles.files,
          staged,
          duration,
          onProgress,
        );
      }
      if (error != null) return error;
      final part = File('$outputPath.part');
      try {
        await staged.copy(part.path);
        final dest = File(outputPath);
        if (await dest.exists()) await dest.delete();
        await part.rename(dest.path);
      } catch (_) {
        if (await part.exists()) await part.delete();
        rethrow;
      }
      return null;
    } finally {
      if (await work.exists()) await _deleteTree(work);
    }
  }

  Future<void> _deleteTree(Directory dir) async {
    try {
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is Link) {
          await entity.delete();
        } else if (entity is Directory) {
          await _deleteTree(entity);
        } else if (entity is File) {
          await entity.delete();
        }
      }
      await dir.delete();
    } catch (_) {}
  }

  ({List<_LocalPiece> pieces, String? error}) _readLocalPieces(File playlist) {
    final sourceDir = playlist.parent;
    var text = playlist.readAsStringSync();
    if (text.startsWith('\uFEFF')) text = text.substring(1);
    final lines = text.split(RegExp(r'\r?\n'));
    final pieces = <_LocalPiece>[];
    final keys = <String, Uint8List?>{};
    var sequence = 0;
    Uint8List? key;
    Uint8List? fixedIv;
    var sampleAes = false;
    int? pendingLength;
    int? pendingOffset;
    final nextOffset = <String, int>{};
    String? mapKey;

    (int, int)? rangeFor(File file) {
      if (pendingLength == null) return null;
      final length = pendingLength!;
      final offset = pendingOffset ?? nextOffset[file.path] ?? 0;
      nextOffset[file.path] = offset + length;
      pendingLength = null;
      pendingOffset = null;
      return (offset, length);
    }

    void rememberRange(String line) {
      final match = RegExp(
        r'BYTERANGE[:=]"?(\d+)(?:@(\d+))?"?',
      ).firstMatch(line);
      if (match == null) return;
      pendingLength = int.parse(match.group(1)!);
      pendingOffset = match.group(2) == null
          ? null
          : int.parse(match.group(2)!);
    }

    for (final raw in lines) {
      var line = raw.trim();
      if (line.startsWith('\uFEFF')) line = line.substring(1);
      if (line.isEmpty) continue;
      if (line.startsWith('#EXT-X-MEDIA-SEQUENCE')) {
        final parts = line.split(':');
        sequence = int.tryParse(parts.length > 1 ? parts[1].trim() : '') ??
            sequence;
        continue;
      }
      if (line.startsWith('#EXT-X-BYTERANGE')) {
        rememberRange(line);
        continue;
      }
      if (line.startsWith('#EXT-X-KEY')) {
        if (line.toUpperCase().contains('METHOD=NONE')) {
          key = null;
          fixedIv = null;
          sampleAes = false;
          continue;
        }
        if (line.toUpperCase().contains('SAMPLE')) {
          sampleAes = true;
          key = null;
          fixedIv = null;
          continue;
        }
        sampleAes = false;
        final uri = _tagUri(line);
        fixedIv = _ivAttribute(line);
        if (uri == null) {
          key = null;
          continue;
        }
        final cached = keys[uri];
        if (keys.containsKey(uri)) {
          key = cached;
          continue;
        }
        final keyFile = _localMediaFile(sourceDir, uri);
        final loaded = keyFile == null ? null : _loadAesKey(keyFile);
        keys[uri] = loaded;
        key = loaded;
        continue;
      }
      if (line.startsWith('#EXT-X-MAP')) {
        rememberRange(line);
        final uri = _tagUri(line);
        if (uri == null) continue;
        final file = _localMediaFile(sourceDir, uri);
        if (file == null) {
          return (pieces: const [], error: '初始化分片不在本地，请重新下载后再转换');
        }
        final identity = '${file.path}:${pendingOffset ?? ''}:${pendingLength ?? ''}';
        final range = rangeFor(file);
        if (mapKey == identity) continue;
        mapKey = identity;
        pieces.add(
          _LocalPiece(
            file: file,
            offset: range?.$1,
            length: range?.$2,
            init: true,
          ),
        );
        continue;
      }
      if (line.startsWith('#')) continue;
      final file = _localMediaFile(sourceDir, line);
      if (file == null) {
        return (pieces: const [], error: '分片不在本地，请重新下载后再转换');
      }
      final range = rangeFor(file);
      if (!sampleAes && key == null && keys.values.any((item) => item == null)) {
        if (!_fileLooksLikeMedia(file)) {
          return (pieces: const [], error: '密钥不在本地，请重新下载后再转换');
        }
      }
      final alreadyClear = key != null && _fileLooksLikeMedia(file);
      final iv = key == null || alreadyClear
          ? null
          : (fixedIv ?? _ivForSequence(sequence));
      pieces.add(
        _LocalPiece(
          file: file,
          offset: range?.$1,
          length: range?.$2,
          key: alreadyClear ? null : key,
          iv: iv,
        ),
      );
      sequence++;
    }
    return (pieces: pieces, error: null);
  }

  String? _tagUri(String line) {
    final quoted = RegExp(r'URI="([^"]*)"').firstMatch(line);
    if (quoted != null) return quoted.group(1);
    return RegExp(r'URI=([^,\s]+)').firstMatch(line)?.group(1);
  }

  Uint8List? _ivAttribute(String line) {
    final match = RegExp(r'IV=0x([0-9a-fA-F]+)').firstMatch(line);
    if (match == null) return null;
    final hex = match.group(1)!;
    final padded = hex.length >= 32 ? hex.substring(hex.length - 32) : hex.padLeft(32, '0');
    return _hexToBytes(padded);
  }

  Uint8List _ivForSequence(int sequence) {
    final iv = Uint8List(16);
    var value = sequence;
    for (var i = 15; i >= 0 && value > 0; i--) {
      iv[i] = value & 0xff;
      value >>= 8;
    }
    return iv;
  }

  Uint8List? _loadAesKey(File file) {
    final bytes = file.readAsBytesSync();
    if (bytes.length == 16) return bytes;
    final compact = String.fromCharCodes(
      bytes.where((b) => b != 10 && b != 13 && b != 32),
    );
    if (RegExp(r'^[0-9a-fA-F]{32}$').hasMatch(compact)) {
      return _hexToBytes(compact);
    }
    return null;
  }

  bool _fileLooksLikeMedia(File file) => _looksLikeMedia(_readHead(file));

  Future<({List<File> files, bool fragmented, String? error})> _stagePieces(
    Directory work,
    List<_LocalPiece> pieces,
  ) async {
    final files = <File>[];
    final jobs = <Map<String, Object?>>[];
    final firstHead = _readHead(pieces.first.file);
    var fragmented =
        pieces.any((piece) => piece.init) || _isFmp4Bytes(firstHead);
    for (var i = 0; i < pieces.length; i++) {
      final piece = pieces[i];
      final needsBytes = piece.key != null || piece.offset != null;
      if (!needsBytes) {
        files.add(piece.file);
        continue;
      }
      final dest = File(
        '${work.path}/s${i.toString().padLeft(5, '0')}.bin',
      );
      files.add(dest);
      jobs.add({
        'src': piece.file.path,
        'dest': dest.path,
        'offset': piece.offset,
        'length': piece.length,
        'key': piece.key,
        'iv': piece.iv,
      });
    }
    if (jobs.isNotEmpty) {
      final error = await Isolate.run(() => _materializeAllSync(jobs));
      if (error != null) {
        return (files: files, fragmented: fragmented, error: error);
      }
      fragmented =
          pieces.any((piece) => piece.init) || _isFmp4Bytes(_readHead(files.first));
    }
    return (files: files, fragmented: fragmented, error: null);
  }

  File? _localMediaFile(Directory dir, String ref) {
    final value = ref.trim();
    if (value.isEmpty || value.contains('://')) return null;
    if (value.startsWith('/') && !value.startsWith('//')) {
      final absolute = File(value);
      if (absolute.existsSync()) return absolute;
      final byName = File('${dir.path}/${_basename(value)}');
      if (byName.existsSync()) return byName;
      return null;
    }
    if (RegExp(r'^[A-Za-z]:').hasMatch(value)) {
      final absolute = File(value);
      return absolute.existsSync() ? absolute : null;
    }
    final relative = File('${dir.path}/${value.replaceAll('\\', '/')}');
    return relative.existsSync() ? relative : null;
  }

  String _basename(String path) {
    final parts = path.replaceAll('\\', '/').split('/');
    return parts.isEmpty ? path : parts.last;
  }

  Future<String?> _concatFiles(
    Directory work,
    List<File> files,
    File staged,
    double? duration,
    void Function(double? ratio) onProgress,
  ) async {
    final list = File('${work.path}/list.txt');
    final lines = files.map((file) {
      final path = file.absolute.path.replaceAll('\\', '/').replaceAll("'", r"'\''");
      return "file '$path'";
    });
    await list.writeAsString('ffconcat version 1.0\n${lines.join('\n')}\n');
    return _muxAttempts(
      inputArgs: ['-f', 'concat', '-safe', '0', '-i', list.path],
      staged: staged,
      duration: duration,
      onProgress: onProgress,
    );
  }

  Future<String?> _remuxJoined(
    Directory work,
    List<File> files,
    File staged,
    double? duration,
    void Function(double? ratio) onProgress,
  ) async {
    final joined = File('${work.path}/joined.bin');
    final sink = joined.openWrite();
    for (final file in files) {
      await sink.addStream(file.openRead());
    }
    await sink.close();
    return _muxAttempts(
      inputArgs: ['-i', joined.path],
      staged: staged,
      duration: duration,
      onProgress: onProgress,
    );
  }

  Future<String?> _muxAttempts({
    required List<String> inputArgs,
    required File staged,
    required double? duration,
    required void Function(double? ratio) onProgress,
  }) async {
    const attempts = <List<String>>[
      ['-c', 'copy', '-bsf:a', 'aac_adtstoasc'],
      ['-c', 'copy'],
      [
        '-map',
        '0:v:0',
        '-map',
        '0:a:0?',
        '-c:v',
        'copy',
        '-c:a',
        'aac',
        '-b:a',
        '128k',
      ],
    ];
    String? lastError;
    for (final extra in attempts) {
      if (await staged.exists()) await staged.delete();
      final error = await _runFfmpeg(
        [
          '-y',
          '-fflags',
          '+genpts',
          ...inputArgs,
          if (extra.first != '-map') ...['-map', '0'],
          ...extra,
          '-movflags',
          '+faststart',
          staged.path,
        ],
        duration,
        onProgress,
      );
      if (error == null) return null;
      lastError = error;
    }
    return lastError;
  }

  Future<String?> _runFfmpeg(
    List<String> args,
    double? duration,
    void Function(double? ratio) onProgress,
  ) async {
    final completion = Completer<void>();
    final session = await FFmpegKit.executeWithArgumentsAsync(
      args,
      (_) {
        if (!completion.isCompleted) completion.complete();
      },
      null,
      (statistics) {
        final ratio = duration == null || duration <= 0
            ? null
            : (statistics.getTime() / (duration * 1000)).clamp(0.0, 1.0);
        onProgress(ratio);
      },
    );
    await completion.future;
    final returnCode = await session.getReturnCode();
    final output = File(args.last);
    if (ReturnCode.isSuccess(returnCode) &&
        await output.exists() &&
        await output.length() > 0) {
      return null;
    }
    if (await output.exists()) await output.delete();
    final logs = await session.getOutput();
    final lines = logs
            ?.split('\n')
            .map((line) => line.trim())
            .where((line) => line.isNotEmpty)
            .toList() ??
        const <String>[];
    final interesting = lines
        .where(
          (line) =>
              line.contains('Error') ||
              line.contains('Invalid') ||
              line.contains('not found') ||
              line.contains('failed'),
        )
        .toList();
    final picked = (interesting.isEmpty ? lines : interesting);
    if (picked.isEmpty) return '视频转换失败';
    final tail = picked.reversed.take(3).toList().reversed.join(' | ');
    final clipped = tail.length > 300 ? tail.substring(tail.length - 300) : tail;
    return '视频转换失败：$clipped';
  }

  Future<double?> _playlistDuration(File playlist) async {
    final content = await playlist.readAsString();
    final extinfPattern = RegExp(r'^#EXTINF:([\d.]+)', multiLine: true);
    final durations = extinfPattern
        .allMatches(content)
        .map((match) => double.tryParse(match.group(1) ?? ''))
        .whereType<double>();
    final total = durations.fold<double>(0, (sum, duration) => sum + duration);
    return total > 0 ? total : null;
  }

  Future<bool> addEpisodes(
    Site site,
    Video video,
    List<DownloadEpisode> episodes,
  ) async {
    if (!state.ready) await _init();

    DownloadTask? existing;
    for (final t in state.tasks) {
      if (_taskKey(t.site, t.video) == _taskKey(site, video)) {
        existing = t;
        break;
      }
    }

    if (existing != null) {
      final keys = existing.episodes.map(_episodeKey).toSet();
      var added = false;
      for (final e in episodes) {
        if (!keys.contains(_episodeKey(e))) {
          existing.episodes.add(e);
          keys.add(_episodeKey(e));
          added = true;
        }
      }
      existing.episodes.sort((a, b) => a.index.compareTo(b.index));
      if (!added && existing.finishedEpisodes >= existing.totalEpisodes) {
        return false;
      }
      if (existing.status != DownloadStatus.downloading) {
        existing.status = DownloadStatus.waiting;
        existing.errorMessage = null;
      }
      await _persist();
      _emit();
      if (existing.status != DownloadStatus.downloading) {
        unawaited(startTask(existing.id));
      }
      return true;
    }

    final task = DownloadTask(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      site: site,
      video: video,
      episodes: List<DownloadEpisode>.from(episodes)
        ..sort((a, b) => a.index.compareTo(b.index)),
      status: DownloadStatus.waiting,
    );
    state = state.copyWith(tasks: [...state.tasks, task]);
    await _persist();
    unawaited(startTask(task.id));
    return true;
  }

  Future<void> startTask(String id) async {
    final task = _find(id);
    if (task == null) return;
    if (task.status == DownloadStatus.completed) return;
    if (_activeIds.contains(id)) return;
    task.status = DownloadStatus.downloading;
    task.errorMessage = null;
    _emit();
    await _persist();
    await _startNextEpisode(task);
  }

  Future<void> pauseTask(String id) async {
    final task = _find(id);
    if (task == null) return;
    final token = _cancelTokens[id];
    if (token != null && !token.isCancelled) {
      token.cancel('paused');
    }
    task.status = DownloadStatus.paused;
    task.speed = 0;
    task.estimatedRemainingSeconds = null;
    await _persist();
    _emit();
    await _maybeDisableWakelock();
  }

  Future<void> resumeTask(String id) async {
    final task = _find(id);
    if (task == null) return;
    if (_activeIds.contains(id)) return;
    await startTask(id);
  }

  /// [deleteFiles] 为 true 时删除本地缓存目录
  Future<void> deleteTask(String id, {bool deleteFiles = true}) async {
    final task = _find(id);
    if (task == null) return;
    _progressStartedAt.remove(id);
    _progressStartValues.remove(id);

    final token = _cancelTokens.remove(id);
    if (token != null && !token.isCancelled) {
      token.cancel('deleted');
    }
    _activeIds.remove(id);

    if (deleteFiles) {
      try {
        final dir = await AppStorage.videoDownloadDir(
          siteKey: task.site.key,
          vodId: '${task.video.vodId}',
        );
        if (await dir.exists()) await dir.delete(recursive: true);
      } catch (_) {}
      for (final e in task.episodes) {
        if (e.localPath == null) continue;
        try {
          final f = File(e.localPath!);
          if (await f.exists()) await f.delete();
        } catch (_) {}
      }
    }

    state = state.copyWith(
      tasks: state.tasks.where((t) => t.id != id).toList(),
    );
    await _persist();
    await _maybeDisableWakelock();
  }

  /// 清空任务。[completedOnly] null=全部；true=仅已完成；false=仅下载中
  Future<void> deleteAllTasks({
    bool deleteFiles = true,
    bool? completedOnly,
  }) async {
    final targets = completedOnly == null
        ? List<DownloadTask>.from(state.tasks)
        : completedOnly
        ? state.completedTasks
        : state.activeTasks;
    for (final task in List<DownloadTask>.from(targets)) {
      await deleteTask(task.id, deleteFiles: deleteFiles);
    }
  }

  Future<String> downloadRootPath(DownloadTask task) async {
    final dir = await AppStorage.videoDownloadDir(
      siteKey: task.site.key,
      vodId: '${task.video.vodId}',
    );
    return dir.path;
  }

  DownloadTask? _find(String id) {
    for (final t in state.tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  String _safeName(String name) =>
      name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');

  String _guessExt(String url) {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? url.toLowerCase();
    if (path.contains('.mkv')) return '.mkv';
    if (path.contains('.webm')) return '.webm';
    if (path.contains('.mov')) return '.mov';
    return '.mp4';
  }

  Future<void> _maybeDisableWakelock() async {
    final any =
        _activeIds.isNotEmpty ||
        state.tasks.any((t) => t.status == DownloadStatus.downloading);
    if (!any) {
      try {
        await WakelockPlus.disable();
      } catch (_) {}
    }
  }

  Future<void> _persist() async {
    unawaited(
      DB().save(
        CacheKeys.downloadTasks,
        state.tasks.map((t) => t.serialize()).toList(),
      ),
    );
  }

  void _emit() {
    state = state.copyWith(tasks: List<DownloadTask>.from(state.tasks));
  }
}

class _LocalPiece {
  const _LocalPiece({
    required this.file,
    this.offset,
    this.length,
    this.key,
    this.iv,
    this.init = false,
  });

  final File file;
  final int? offset;
  final int? length;
  final Uint8List? key;
  final Uint8List? iv;
  final bool init;
}

String? _materializeAllSync(List<Map<String, Object?>> jobs) {
  for (final job in jobs) {
    try {
      final source = File(job['src']! as String);
      final offset = job['offset'] as int?;
      final length = job['length'] as int?;
      Uint8List bytes;
      if (offset != null && length != null) {
        final handle = source.openSync();
        try {
          handle.setPositionSync(offset);
          bytes = handle.readSync(length);
        } finally {
          handle.closeSync();
        }
      } else {
        bytes = source.readAsBytesSync();
      }
      final key = job['key'] as Uint8List?;
      final iv = job['iv'] as Uint8List?;
      if (key != null && iv != null && key.length == 16 && iv.length == 16) {
        if (!_looksLikeMedia(bytes)) {
          final clear = _decryptAes128(bytes, key, iv);
          if (_looksLikeMedia(clear)) {
            bytes = clear;
          } else {
            final zero = _decryptAes128(bytes, key, Uint8List(16));
            bytes = _looksLikeMedia(zero) ? zero : clear;
          }
        }
      }
      bytes = _trimToMedia(bytes);
      File(job['dest']! as String).writeAsBytesSync(bytes);
    } catch (error) {
      return '$error';
    }
  }
  return null;
}

Uint8List _decryptAes128(Uint8List data, Uint8List keyBytes, Uint8List ivBytes) {
  final key = enc.Key(keyBytes);
  final iv = enc.IV(ivBytes);
  try {
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
    return Uint8List.fromList(
      encrypter.decryptBytes(enc.Encrypted(data), iv: iv),
    );
  } catch (_) {
    try {
      final encrypter = enc.Encrypter(
        enc.AES(key, mode: enc.AESMode.cbc, padding: null),
      );
      return _stripPkcs7(
        Uint8List.fromList(encrypter.decryptBytes(enc.Encrypted(data), iv: iv)),
      );
    } catch (_) {
      return data;
    }
  }
}

Uint8List _stripPkcs7(Uint8List data) {
  if (data.isEmpty) return data;
  final pad = data.last;
  if (pad == 0 || pad > 16 || pad > data.length) return data;
  for (var i = 0; i < pad; i++) {
    if (data[data.length - 1 - i] != pad) return data;
  }
  return Uint8List.sublistView(data, 0, data.length - pad);
}

Uint8List _hexToBytes(String hex) {
  final out = Uint8List(hex.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

Uint8List _readHead(File file, [int count = 65536]) {
  final handle = file.openSync();
  try {
    final size = handle.lengthSync();
    if (size <= 0) return Uint8List(0);
    final n = size < count ? size : count;
    return handle.readSync(n);
  } finally {
    handle.closeSync();
  }
}

bool _looksLikeMedia(Uint8List bytes) =>
    _syncOffset(bytes) >= 0 || _isFmp4Bytes(bytes);

bool _isFmp4Bytes(Uint8List bytes) {
  final limit = bytes.length - 4;
  final n = limit < 512 ? limit : 512;
  for (var i = 0; i <= n; i++) {
    if (bytes[i] == 0x66 &&
        bytes[i + 1] == 0x74 &&
        bytes[i + 2] == 0x79 &&
        bytes[i + 3] == 0x70) {
      return true;
    }
    if (bytes[i] == 0x6d &&
        bytes[i + 1] == 0x6f &&
        bytes[i + 2] == 0x6f &&
        bytes[i + 3] == 0x66) {
      return true;
    }
  }
  return false;
}

int _syncOffset(Uint8List bytes) {
  final limit = bytes.length < 65536 ? bytes.length : 65536;
  for (final packet in [188, 192]) {
    final last = limit - packet * 2;
    for (var i = 0; i < last; i++) {
      if (bytes[i] == 0x47 &&
          bytes[i + packet] == 0x47 &&
          bytes[i + packet * 2] == 0x47) {
        return i;
      }
    }
  }
  return -1;
}

Uint8List _trimToMedia(Uint8List bytes) {
  final sync = _syncOffset(bytes);
  if (sync > 0) return Uint8List.sublistView(bytes, sync);
  if (_isFmp4Bytes(bytes)) {
    final limit = bytes.length - 4;
    final n = limit < 512 ? limit : 512;
    for (var i = 1; i <= n; i++) {
      final ftyp = bytes[i] == 0x66 &&
          bytes[i + 1] == 0x74 &&
          bytes[i + 2] == 0x79 &&
          bytes[i + 3] == 0x70;
      if (ftyp && i >= 4) {
        return Uint8List.sublistView(bytes, i - 4);
      }
    }
  }
  return bytes;
}
