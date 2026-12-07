import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'media_scorebook.dart';

/// Landscape backdrop, title logo and genres for one title.
class MediaArtwork {
  const MediaArtwork({
    this.backdrop,
    this.logo,
    this.genres = const [],
    this.overview,
  });

  final String? backdrop;
  final String? logo;
  final List<String> genres;
  final String? overview;

  static const empty = MediaArtwork();

  bool get isEmpty =>
      (backdrop ?? '').isEmpty && (logo ?? '').isEmpty && genres.isEmpty;

  Map<String, Object?> toJson() => {
    if (backdrop != null) 'b': backdrop,
    if (logo != null) 'l': logo,
    if (genres.isNotEmpty) 'g': genres,
    if (overview != null) 'o': overview,
  };

  factory MediaArtwork.fromJson(Map<String, Object?> json) => MediaArtwork(
    backdrop: json['b'] as String?,
    logo: json['l'] as String?,
    genres: (json['g'] as List?)?.whereType<String>().toList() ?? const [],
    overview: json['o'] as String?,
  );
}

/// TMDB backdrop + clearlogo lookup with an LRU cache.
///
/// Uses [MediaScorebook.tmdbApiKey]; without a key every lookup is empty.
/// Misses are cached too, so a title that TMDB does not know is asked once.
/// After [_maxFailures] network errors in a row TMDB is skipped for the rest of
/// the run (it is often unreachable on mainland networks).
abstract final class TmdbArtwork {
  static String apiBase = 'https://api.themoviedb.org/3';
  static String imageBase = 'https://image.tmdb.org/t/p';

  /// Persists the cache between runs. The app wires these to its key-value store.
  static String? Function()? loadStore;
  static void Function(String json)? saveStore;

  static const _maxCache = 300;
  static const _maxFailures = 3;
  static const _timeout = Duration(seconds: 4);

  static final Map<String, MediaArtwork> _cache = {};
  static final Map<String, Future<MediaArtwork>> _inflight = {};
  static bool _loaded = false;
  static int _failures = 0;
  static Timer? _saveTimer;

  static bool get available =>
      MediaScorebook.tmdbApiKey.trim().isNotEmpty && _failures < _maxFailures;

  static Future<MediaArtwork> lookup({required String title, String? year}) {
    final name = title.trim();
    if (name.isEmpty || name == '未知' || !available) {
      return Future.value(MediaArtwork.empty);
    }
    _restore();
    final y = _yearOf(year);
    final key = '$name|$y';
    final cached = _cache.remove(key);
    if (cached != null) {
      _cache[key] = cached;
      return Future.value(cached);
    }
    return _inflight[key] ??= _fetch(name, y).then((artwork) {
      _remember(key, artwork);
      return artwork;
    }).whenComplete(() => _inflight.remove(key));
  }

  static void clearCache() {
    _cache.clear();
    saveStore?.call('{}');
  }

  /// Visible for tests.
  static void resetForTest() {
    _cache.clear();
    _inflight.clear();
    _loaded = false;
    _failures = 0;
  }

  static void _restore() {
    if (_loaded) return;
    _loaded = true;
    final raw = loadStore?.call();
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (value is Map) {
          _cache[entry.key.toString()] = MediaArtwork.fromJson(
            Map<String, Object?>.from(value),
          );
        }
      }
    } catch (_) {}
  }

  static void _remember(String key, MediaArtwork artwork) {
    if (_cache.length >= _maxCache) _cache.remove(_cache.keys.first);
    _cache[key] = artwork;
    final save = saveStore;
    if (save == null) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 2), () {
      save(jsonEncode({for (final e in _cache.entries) e.key: e.value.toJson()}));
    });
  }

  static Future<MediaArtwork> _fetch(String title, String year) async {
    final key = Uri.encodeQueryComponent(MediaScorebook.tmdbApiKey.trim());
    final search = await _get(
      '$apiBase/search/multi?query=${Uri.encodeQueryComponent(title)}'
      '&language=zh-CN&include_adult=false&api_key=$key',
    );
    if (search == null) return MediaArtwork.empty;
    final hit = pickTmdbResult(search, title: title, year: year);
    if (hit == null) return MediaArtwork.empty;

    final images = await _get(
      '$apiBase/${hit.type}/${hit.id}/images'
      '?include_image_language=zh,en,null&api_key=$key',
    );
    final logo = images == null ? null : pickTmdbLogo(images);
    final backdrop = (images == null ? null : pickTmdbBackdrop(images)) ??
        hit.backdropPath;
    return MediaArtwork(
      backdrop: backdrop == null ? null : '$imageBase/w1280$backdrop',
      logo: logo == null ? null : '$imageBase/w500$logo',
      genres: hit.genres,
      overview: hit.overview,
    );
  }

  static Future<Object?> _get(String url) async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final request = await client.getUrl(Uri.parse(url)).timeout(_timeout);
      request.headers.set(HttpHeaders.userAgentHeader, 'Vee/1.0');
      final response = await request.close().timeout(_timeout);
      final body = await response.transform(utf8.decoder).join().timeout(_timeout);
      _failures = 0;
      if (response.statusCode != 200) return null;
      return jsonDecode(body);
    } catch (_) {
      _failures++;
      return null;
    } finally {
      client.close(force: true);
    }
  }
}

class TmdbHit {
  const TmdbHit({
    required this.type,
    required this.id,
    this.backdropPath,
    this.genres = const [],
    this.overview,
  });

  final String type;
  final int id;
  final String? backdropPath;
  final List<String> genres;
  final String? overview;
}

/// Visible for tests. Movie / TV rows only; same year beats same title beats
/// the first row.
TmdbHit? pickTmdbResult(Object? decoded, {required String title, String year = ''}) {
  if (decoded is! Map) return null;
  final results = decoded['results'];
  if (results is! List) return null;
  final rows = [
    for (final row in results)
      if (row is Map &&
          (row['media_type'] == 'movie' || row['media_type'] == 'tv') &&
          row['id'] is int)
        row,
  ];
  if (rows.isEmpty) return null;

  String yearOf(Map row) {
    final date = (row['release_date'] ?? row['first_air_date'] ?? '').toString();
    return date.length >= 4 ? date.substring(0, 4) : '';
  }

  bool sameTitle(Map row) {
    final want = _normalize(title);
    return [row['title'], row['name'], row['original_title'], row['original_name']]
        .whereType<String>()
        .any((name) => _normalize(name) == want);
  }

  Map? best;
  if (year.isNotEmpty) {
    best = rows.where((row) => yearOf(row) == year && sameTitle(row)).firstOrNull ??
        rows.where((row) => yearOf(row) == year).firstOrNull;
  }
  best ??= rows.where(sameTitle).firstOrNull ?? rows.first;

  final type = best['media_type'] as String;
  final ids = best['genre_ids'];
  final names = type == 'tv' ? _tvGenres : _movieGenres;
  final genres = <String>[
    if (ids is List)
      for (final id in ids)
        if (names[id] != null) names[id]!,
  ];
  final backdrop = best['backdrop_path'];
  final overview = best['overview'];
  return TmdbHit(
    type: type,
    id: best['id'] as int,
    backdropPath: backdrop is String && backdrop.isNotEmpty ? backdrop : null,
    genres: genres.take(3).toList(),
    overview: overview is String && overview.trim().isNotEmpty
        ? overview.trim()
        : null,
  );
}

/// Visible for tests. 中文 > English > no language, then the best voted.
String? pickTmdbLogo(Object? decoded) {
  if (decoded is! Map) return null;
  final logos = decoded['logos'];
  if (logos is! List) return null;
  const order = ['zh', 'en', null];
  for (final lang in order) {
    final candidates = [
      for (final logo in logos)
        if (logo is Map &&
            logo['iso_639_1'] == lang &&
            logo['file_path'] is String &&
            !(logo['file_path'] as String).endsWith('.svg'))
          logo,
    ]..sort((a, b) => _vote(b).compareTo(_vote(a)));
    if (candidates.isNotEmpty) return candidates.first['file_path'] as String;
  }
  return null;
}

/// Visible for tests. Backdrops without baked-in text first, then any.
String? pickTmdbBackdrop(Object? decoded) {
  if (decoded is! Map) return null;
  final list = decoded['backdrops'];
  if (list is! List) return null;
  final rows = [
    for (final row in list)
      if (row is Map && row['file_path'] is String) row,
  ];
  if (rows.isEmpty) return null;
  final textless = rows.where((row) => row['iso_639_1'] == null).toList()
    ..sort((a, b) => _vote(b).compareTo(_vote(a)));
  if (textless.isNotEmpty) return textless.first['file_path'] as String;
  rows.sort((a, b) => _vote(b).compareTo(_vote(a)));
  return rows.first['file_path'] as String;
}

double _vote(Map row) {
  final v = row['vote_average'];
  return v is num ? v.toDouble() : 0;
}

String _normalize(String raw) =>
    raw.toLowerCase().replaceAll(RegExp(r'[\s\-_·:：,，.。!！?？]+'), '');

String _yearOf(String? raw) {
  final match = RegExp(r'(19|20)\d{2}').firstMatch(raw ?? '');
  return match?.group(0) ?? '';
}

const _movieGenres = <int, String>{
  28: '动作',
  12: '冒险',
  16: '动画',
  35: '喜剧',
  80: '犯罪',
  99: '纪录',
  18: '剧情',
  10751: '家庭',
  14: '奇幻',
  36: '历史',
  27: '恐怖',
  10402: '音乐',
  9648: '悬疑',
  10749: '爱情',
  878: '科幻',
  10770: '电视电影',
  53: '惊悚',
  10752: '战争',
  37: '西部',
};

const _tvGenres = <int, String>{
  10759: '动作冒险',
  16: '动画',
  35: '喜剧',
  80: '犯罪',
  99: '纪录',
  18: '剧情',
  10751: '家庭',
  10762: '儿童',
  9648: '悬疑',
  10763: '新闻',
  10764: '真人秀',
  10765: '科幻奇幻',
  10766: '肥皂剧',
  10767: '脱口秀',
  10768: '战争政治',
  37: '西部',
};
