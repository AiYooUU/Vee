import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:vee/core/config/app_config.dart';
import 'package:vee/core/models/danmaku_comment.dart';
import 'package:vee/core/models/danmaku_source.dart';
import 'package:vee/core/utils/http.dart';
import 'package:pool/pool.dart';

/// danmu_api 客户端。
///
/// 同时走 FongMi 候选和弹弹play match，先按标题匹配度筛选，
/// 再优先同一集，最后才用弹幕条数打平。
class DanmakuApi {
  DanmakuApi._();

  static final Map<String, List<DanmakuSource>> _cache = {};
  static final Dio _dio = Http().createDio(
    options: BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 90),
      sendTimeout: const Duration(seconds: 15),
      responseType: ResponseType.json,
    ),
  );

  static String normalizeBase(String? url) {
    final raw = (url == null || url.trim().isEmpty)
        ? AppConfig.danmakuApiUrl
        : url.trim();
    return raw.replaceAll(RegExp(r'/+$'), '');
  }

  static Future<List<DanmakuSource>> fetchSources({
    required String apiBase,
    required String title,
    required String episode,
    CancelToken? cancelToken,
  }) async {
    final name = title.trim();
    if (name.isEmpty) return const [];

    final base = normalizeBase(apiBase);
    if (base.isEmpty) return const [];
    final ep = episode.trim();
    final cacheKey = '$base|$name|$ep|v4';
    final cached = _cache[cacheKey];
    if (cached != null) return cached;

    final jobs = <_SourceJob>[];
    try {
      jobs.addAll(
        await _listFongmi(
          base: base,
          name: name,
          episode: ep,
          cancelToken: cancelToken,
        ),
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
    } catch (_) {}

    try {
      jobs.addAll(
        await _listMatch(
          base: base,
          name: name,
          episode: ep,
          cancelToken: cancelToken,
        ),
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
    } catch (_) {}

    final unique = <String, _SourceJob>{};
    for (final job in jobs) {
      unique.putIfAbsent(job.url, () => job);
    }
    final wantEp = episodeNumber(ep);
    final picked = _pickJobs(unique.values.toList(), wantEp: wantEp);

    final pool = Pool(3);
    final sources = <DanmakuSource>[];
    try {
      await Future.wait(
        picked.map((job) {
          return pool.withResource(() async {
            if (cancelToken?.isCancelled ?? false) return;
            try {
              final comments = await _fetchComments(job.url, cancelToken);
              if (comments.isEmpty) return;
              sources.add(
                DanmakuSource(
                  id: job.url,
                  label: job.label,
                  comments: comments,
                  titleScore: job.titleScore,
                  episodeScore: job.episodeScore,
                ),
              );
            } on DioException catch (e) {
              if (CancelToken.isCancel(e)) rethrow;
            } catch (_) {}
          });
        }),
      );
    } finally {
      await pool.close();
    }

    sources.sort(_compareSources);
    _cache[cacheKey] = sources;
    return sources;
  }

  static Future<List<_SourceJob>> _listFongmi({
    required String base,
    required String name,
    required String episode,
    CancelToken? cancelToken,
  }) async {
    final res = await _dio.get<dynamic>(
      '$base/api/v2/fongmi/danmaku',
      queryParameters: {'name': name, 'episode': episode},
      cancelToken: cancelToken,
    );
    final items = res.data;
    if (items is! List || items.isEmpty) return const [];

    final jobs = <_SourceJob>[];
    for (final item in items.take(40)) {
      if (item is! Map) continue;
      final url = item['url']?.toString() ?? '';
      if (url.isEmpty) continue;
      final rawName = item['name']?.toString() ?? '候选源';
      jobs.add(
        _SourceJob(
          url: url,
          label: rawName.trim().isEmpty ? '候选源' : rawName.trim(),
          titleScore: _titleScore(name, rawName),
          episodeScore: _episodeScore(episode, rawName),
        ),
      );
    }
    return jobs;
  }

  static Future<List<_SourceJob>> _listMatch({
    required String base,
    required String name,
    required String episode,
    CancelToken? cancelToken,
  }) async {
    final fileNames = <String>{if (episode.isNotEmpty) '$name $episode', name};
    final jobs = <_SourceJob>[];
    final seenIds = <String>{};

    for (final fileName in fileNames) {
      final res = await _dio.post<dynamic>(
        '$base/api/v2/match',
        data: {'fileName': fileName},
        cancelToken: cancelToken,
      );
      final data = res.data;
      if (data is! Map) continue;
      final matches = data['matches'];
      if (matches is! List) continue;
      for (final item in matches.take(12)) {
        if (item is! Map) continue;
        final episodeId = item['episodeId'];
        if (episodeId == null) continue;
        final id = episodeId.toString();
        if (!seenIds.add(id)) continue;
        final anime = item['animeTitle']?.toString() ?? name;
        final ep = item['episodeTitle']?.toString() ?? '';
        final from =
            item['typeDescription']?.toString() ??
            item['type']?.toString() ??
            '';
        jobs.add(
          _SourceJob(
            url: '$base/api/v2/comment/$id?format=json',
            label: [
              anime,
              if (ep.isNotEmpty) ep,
              if (from.isNotEmpty) from,
            ].join(' '),
            titleScore: _titleScore(name, anime),
            episodeScore: _episodeScore(
              episode,
              [anime, ep].where((s) => s.isNotEmpty).join(' '),
            ),
          ),
        );
      }
    }
    return jobs;
  }

  /// 有高分同名结果时丢掉「宿敌交锋」这类子串误伤；同一集优先进入拉取列表。
  static List<_SourceJob> _pickJobs(List<_SourceJob> jobs, {int? wantEp}) {
    if (jobs.isEmpty) return const [];
    jobs.sort((a, b) {
      final byEp = b.episodeScore.compareTo(a.episodeScore);
      if (byEp != 0) return byEp;
      return b.titleScore.compareTo(a.titleScore);
    });
    final best = jobs.map((j) => j.titleScore).reduce((a, b) => a > b ? a : b);
    final threshold = best >= 80 ? 70 : (best >= 50 ? 40 : 0);
    final filtered = [
      for (final job in jobs)
        if (job.titleScore >= threshold) job,
    ];
    if (wantEp != null) {
      final matched = [
        for (final job in filtered)
          if (job.episodeScore >= 100) job,
      ];
      if (matched.isNotEmpty) {
        final rest = [
          for (final job in filtered)
            if (job.episodeScore < 100) job,
        ];
        return [...matched.take(6), ...rest.take(4)];
      }
    }
    return filtered.take(8).toList();
  }

  static int _compareSources(DanmakuSource a, DanmakuSource b) {
    final byEp = b.episodeScore.compareTo(a.episodeScore);
    if (byEp != 0) return byEp;
    final byScore = b.titleScore.compareTo(a.titleScore);
    if (byScore != 0) return byScore;
    return b.count.compareTo(a.count);
  }

  /// 「交锋」对「交锋(2026)」高分；对「宿敌交锋」低分。
  static int _titleScore(String query, String candidate) {
    final q = _parseTitle(query);
    final c = _parseTitle(candidate);
    if (q.core.isEmpty || c.core.isEmpty) return 0;

    var score = 0;
    if (q.core == c.core) {
      score = 100;
    } else if (c.core.startsWith(q.core) &&
        _isLooseSuffix(c.core.substring(q.core.length))) {
      score = 86;
    } else if (q.core.startsWith(c.core) &&
        _isLooseSuffix(q.core.substring(c.core.length))) {
      score = 82;
    } else if (c.core.contains(q.core) || q.core.contains(c.core)) {
      score = 18;
    } else {
      score = _prefixScore(q.core, c.core);
    }

    if (q.year != null && c.year != null) {
      score += q.year == c.year ? 16 : -30;
    }
    return score;
  }

  /// 当前播放集数 vs 候选源名称：交锋_03 / 第三集 都识别为第 3 集。
  static int _episodeScore(String queryEpisode, String candidate) {
    final want = episodeNumber(queryEpisode);
    if (want == null) return 0;
    final got = episodeNumber(candidate);
    if (got == want) return 100;
    if (got == null) return 0;
    return -80;
  }

  static int? episodeNumber(String raw) {
    if (raw.trim().isEmpty) return null;
    var text = raw.trim();
    text = text.replaceAll(RegExp(r'[\(（](?:19|20)\d{2}[\)）]'), ' ');
    text = text.replaceAll(RegExp(r'(?:19|20)\d{2}'), ' ');

    final numbered = RegExp(r'第\s*([0-9]{1,4})\s*[集期话章]').firstMatch(text);
    if (numbered != null) {
      return _validEpisode(int.tryParse(numbered.group(1)!));
    }
    final cn = RegExp(r'第\s*([一二三四五六七八九十零〇两]+)\s*[集期话章]').firstMatch(text);
    if (cn != null) {
      return _validEpisode(_chineseNum(cn.group(1)!));
    }
    final epTag = RegExp(r'(?:EP|ep|E)0*([0-9]{1,3})(?:\D|$)').firstMatch(text);
    if (epTag != null) {
      return _validEpisode(int.tryParse(epTag.group(1)!));
    }
    final under = RegExp(r'[_\-]0*([0-9]{1,3})(?:\D|$)').firstMatch(text);
    if (under != null) {
      return _validEpisode(int.tryParse(under.group(1)!));
    }
    final trailing = RegExp(r'0*([0-9]{1,3})\s*[集期话章]\s*$').firstMatch(text);
    if (trailing != null) {
      return _validEpisode(int.tryParse(trailing.group(1)!));
    }
    return _validEpisode(int.tryParse(text));
  }

  static int? _validEpisode(int? n) {
    if (n == null || n < 1 || n > 999) return null;
    if (n >= 1900 && n <= 2099) return null;
    return n;
  }

  static int? _chineseNum(String s) {
    if (s.isEmpty) return null;
    const digits = {
      '零': 0,
      '〇': 0,
      '一': 1,
      '二': 2,
      '两': 2,
      '三': 3,
      '四': 4,
      '五': 5,
      '六': 6,
      '七': 7,
      '八': 8,
      '九': 9,
    };
    if (s == '十') return 10;
    if (s.contains('十')) {
      final parts = s.split('十');
      final tens = parts[0].isEmpty ? 1 : digits[parts[0]];
      final ones = parts[1].isEmpty ? 0 : digits[parts[1]];
      if (tens == null || ones == null) return null;
      return tens * 10 + ones;
    }
    return digits[s];
  }

  static _TitleBits _parseTitle(String raw) {
    var text = raw.trim();
    int? year;

    final yearParen = RegExp(r'[\(（]((?:19|20)\d{2})[\)）]');
    final yearMatch = yearParen.firstMatch(text);
    if (yearMatch != null) {
      year = int.tryParse(yearMatch.group(1)!);
      // 括号年份前才是剧名，避免吃到后面的集名/平台
      text = text.substring(0, yearMatch.start);
    } else {
      final cut = text
          .split(RegExp(r'【|\[|from\s', caseSensitive: false))
          .first;
      text = cut;
      final trail = RegExp(r'(?:19|20)\d{2}').firstMatch(text);
      if (trail != null) {
        year = int.tryParse(trail.group(0)!);
        text = text.replaceAll(RegExp(r'(?:19|20)\d{2}'), ' ');
      }
    }

    text = text.replaceAll(RegExp(r'【[^】]*】'), ' ');
    text = text.replaceAll(RegExp(r'\[[^\]]*\]'), ' ');
    text = text.replaceAll(RegExp(r'第\s*[0-9一二三四五六七八九十百零]+\s*[集期话章季部]'), ' ');
    text = text.replaceAll(RegExp(r'[^\u4e00-\u9fffA-Za-z]'), '');
    return _TitleBits(core: text, year: year);
  }

  static bool _isLooseSuffix(String extra) {
    if (extra.isEmpty) return true;
    return RegExp(
      r'^(第?[0-9一二三四五六七八九十]+[季部弹]|续集?|前传|后传|番外|特别篇|SP|篇)$',
      caseSensitive: false,
    ).hasMatch(extra);
  }

  static int _prefixScore(String a, String b) {
    final n = a.length < b.length ? a.length : b.length;
    var i = 0;
    while (i < n && a[i] == b[i]) {
      i++;
    }
    if (i == 0) return 0;
    final longer = a.length > b.length ? a.length : b.length;
    return ((i * 50) / longer).round();
  }

  static Future<List<DanmakuComment>> _fetchComments(
    String url,
    CancelToken? cancelToken,
  ) async {
    var target = url.trim();
    if (target.contains('format=xml')) {
      target = target.replaceAll('format=xml', 'format=json');
    } else if (!target.contains('format=')) {
      target += target.contains('?') ? '&format=json' : '?format=json';
    }

    final res = await _dio.get<dynamic>(
      target,
      cancelToken: cancelToken,
      options: Options(receiveTimeout: const Duration(seconds: 20)),
    );
    return parseComments(res.data);
  }

  static List<DanmakuComment> parseComments(dynamic data) {
    if (data == null) return const [];

    if (data is String) {
      return _parseXml(data);
    }

    if (data is List) {
      return _parseList(data);
    }

    if (data is Map) {
      final comments = data['comments'];
      if (comments is List) return _parseList(comments);
      if (data['danmuku'] is List) return _parseList(data['danmuku']);
    }

    return const [];
  }

  static List<DanmakuComment> _parseList(List<dynamic> raw) {
    final out = <DanmakuComment>[];
    for (final item in raw) {
      if (item is Map) {
        final p = item['p']?.toString() ?? '';
        final m = item['m']?.toString() ?? item['text']?.toString() ?? '';
        final parsed = DanmakuComment.tryParse(p: p, text: m);
        if (parsed != null) out.add(parsed);
      } else if (item is List && item.length >= 4) {
        final time = _asDouble(item[0]);
        final mode = _asInt(item[1]) ?? 1;
        final color = _asInt(item[2]) ?? 0xFFFFFF;
        final text = item[3].toString();
        if (text.trim().isEmpty) continue;
        out.add(
          DanmakuComment(
            time: time,
            text: text,
            color: Color(0xFF000000 | (color & 0xFFFFFF)),
            mode: mode,
          ),
        );
      }
    }
    out.sort((a, b) => a.time.compareTo(b.time));
    return out;
  }

  static List<DanmakuComment> _parseXml(String xml) {
    final out = <DanmakuComment>[];
    final re = RegExp(r'<d p="([^"]+)">([^<]*)</d>');
    for (final match in re.allMatches(xml)) {
      final parsed = DanmakuComment.tryParse(
        p: match.group(1) ?? '',
        text: _unescapeXml(match.group(2) ?? ''),
      );
      if (parsed != null) out.add(parsed);
    }
    out.sort((a, b) => a.time.compareTo(b.time));
    return out;
  }

  static String _unescapeXml(String s) => s
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&#39;', "'");

  static double _asDouble(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  static int? _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }
}

class _TitleBits {
  const _TitleBits({required this.core, this.year});

  final String core;
  final int? year;
}

class _SourceJob {
  const _SourceJob({
    required this.url,
    required this.label,
    required this.titleScore,
    this.episodeScore = 0,
  });

  final String url;
  final String label;
  final int titleScore;
  final int episodeScore;
}
