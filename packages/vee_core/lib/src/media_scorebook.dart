import 'dart:convert';
import 'dart:io';

import 'media_profile.dart';

/// Looks up synopsis and the score outlets in [ScoreKind].
///
/// WMDB (the same open endpoint TVBox lines already use) fills 豆瓣, IMDb,
/// 番茄新鲜度, plus synopsis / year / cast. It does not publish 观众口碑 or
/// Metacritic. Those two, and TMDB, are filled only when the matching key is
/// set: [omdbApiKey] or [tmdbApiKey]. A missing outlet is omitted, not zeroed.
abstract final class MediaScorebook {
  static String omdbApiKey = '';
  static String tmdbApiKey = '';

  static const _maxCache = 200;
  static final Map<String, MediaProfile> _cache = {};

  /// [kinds] null means every outlet. An empty set still returns text fields.
  static Future<MediaProfile> lookup({
    required String title,
    String? year,
    Set<ScoreKind>? kinds,
  }) async {
    final name = title.trim();
    if (name.isEmpty || name == '未知') return MediaProfile.empty;
    final y = _yearOf(year);
    final wanted = kinds ?? ScoreKind.values.toSet();
    final key = '$name|$y|${wanted.map((e) => e.name).join(',')}';
    final cached = _cache[key];
    if (cached != null) return cached;

    final profile = await _fetch(name, y, wanted);
    if (_cache.length >= _maxCache) _cache.remove(_cache.keys.first);
    _cache[key] = profile;
    return profile;
  }

  static void clearCache() => _cache.clear();

  static Future<MediaProfile> _fetch(
    String title,
    String year,
    Set<ScoreKind> kinds,
  ) async {
    MediaProfile profile = MediaProfile.empty;
    try {
      final query = StringBuffer(
        'https://api.wmdb.tv/api/v1/movie/search?limit=5&lang=Cn&q=${Uri.encodeQueryComponent(title)}',
      );
      if (year.isNotEmpty) query.write('&year=$year');
      final body = await _get(query.toString());
      if (body != null) profile = profileFromWmdb(jsonDecode(body), kinds);
    } catch (_) {}

    final needOmdb =
        omdbApiKey.trim().isNotEmpty &&
        (profile.scoreOf(ScoreKind.metacritic) == null &&
                kinds.contains(ScoreKind.metacritic) ||
            profile.scoreOf(ScoreKind.rotten) == null &&
                kinds.contains(ScoreKind.rotten) ||
            profile.scoreOf(ScoreKind.imdb) == null &&
                kinds.contains(ScoreKind.imdb));
    if (needOmdb) {
      profile = _merge(profile, await _fromOmdb(title, year, kinds));
    }

    if (tmdbApiKey.trim().isNotEmpty &&
        kinds.contains(ScoreKind.tmdb) &&
        profile.scoreOf(ScoreKind.tmdb) == null) {
      profile = _merge(profile, await _fromTmdb(title, year));
    }
    return profile;
  }

  static Future<MediaProfile> _fromOmdb(
    String title,
    String year,
    Set<ScoreKind> kinds,
  ) async {
    final y = year.isEmpty ? '' : '&y=$year';
    final body = await _get(
      'https://www.omdbapi.com/?t=${Uri.encodeQueryComponent(title)}$y&apikey=${Uri.encodeQueryComponent(omdbApiKey.trim())}',
    );
    if (body == null) return MediaProfile.empty;
    try {
      return profileFromOmdb(jsonDecode(body), kinds);
    } catch (_) {
      return MediaProfile.empty;
    }
  }

  static Future<MediaProfile> _fromTmdb(String title, String year) async {
    final y = year.isEmpty ? '' : '&year=$year';
    final body = await _get(
      'https://api.themoviedb.org/3/search/movie?query=${Uri.encodeQueryComponent(title)}$y&language=zh-CN&api_key=${Uri.encodeQueryComponent(tmdbApiKey.trim())}',
    );
    if (body == null) return MediaProfile.empty;
    try {
      return profileFromTmdb(jsonDecode(body));
    } catch (_) {
      return MediaProfile.empty;
    }
  }

  static MediaProfile _merge(MediaProfile base, MediaProfile extra) {
    if (extra.isEmpty) return base;
    final scores = [...base.scores];
    for (final score in extra.scores) {
      if (base.scoreOf(score.kind) == null) scores.add(score);
    }
    return MediaProfile(
      scores: scores,
      synopsis: _first(base.synopsis, extra.synopsis),
      year: _first(base.year, extra.year),
      actors: _first(base.actors, extra.actors),
      directors: _first(base.directors, extra.directors),
      area: _first(base.area, extra.area),
    );
  }

  static String? _first(String? a, String? b) {
    if (a != null && a.trim().isNotEmpty) return a;
    if (b != null && b.trim().isNotEmpty) return b;
    return null;
  }

  static Future<String?> _get(String url) async {
    final client = HttpClient();
    try {
      final request = await client
          .getUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 8));
      request.headers.set(HttpHeaders.userAgentHeader, 'Vee/1.0');
      final response = await request.close().timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      return await response.transform(utf8.decoder).join();
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}

/// Visible for tests. Picks the row whose year matches, otherwise the first.
MediaProfile profileFromWmdb(Object? decoded, Set<ScoreKind> kinds) {
  if (decoded is! Map) return MediaProfile.empty;
  final data = decoded['data'];
  if (data is! List || data.isEmpty) return MediaProfile.empty;
  final row = data.first;
  if (row is! Map) return MediaProfile.empty;

  final scores = <MediaScore>[];
  void add(ScoreKind kind, Object? raw) {
    if (!kinds.contains(kind)) return;
    final text = _number(raw);
    if (text == null) return;
    scores.add(MediaScore(kind: kind, value: text));
  }

  add(ScoreKind.douban, row['doubanRating']);
  add(ScoreKind.imdb, row['imdbRating']);
  add(ScoreKind.rotten, row['rottenRating']);

  final localized = _cnBlock(row['data']);
  final actors = _names(row['actor']);
  final directors = _names(row['director']);
  return MediaProfile(
    scores: scores,
    synopsis: _text(localized?['description']),
    year: _text(row['year']),
    actors: actors,
    directors: directors,
    area: _text(localized?['country']),
  );
}

MediaProfile profileFromOmdb(Object? decoded, Set<ScoreKind> kinds) {
  if (decoded is! Map || decoded['Response'] == 'False') {
    return MediaProfile.empty;
  }
  final scores = <MediaScore>[];
  void add(ScoreKind kind, String? raw) {
    if (!kinds.contains(kind) || raw == null) return;
    final text = _number(raw);
    if (text == null) return;
    scores.add(MediaScore(kind: kind, value: text));
  }

  add(ScoreKind.imdb, decoded['imdbRating']?.toString());
  add(ScoreKind.metacritic, decoded['Metascore']?.toString());
  final ratings = decoded['Ratings'];
  if (ratings is List) {
    for (final item in ratings) {
      if (item is! Map) continue;
      final source = item['Source']?.toString() ?? '';
      if (source.contains('Rotten')) {
        add(ScoreKind.rotten, item['Value']?.toString());
      }
    }
  }
  // OMDB Plot 几乎总是英文，只补评分 / 年份 / 演职员，不写简介
  return MediaProfile(
    scores: scores,
    year: _yearOf(decoded['Year']?.toString()),
    actors: _text(decoded['Actors']),
    directors: _text(decoded['Director']),
    area: _text(decoded['Country']),
  );
}

MediaProfile profileFromTmdb(Object? decoded) {
  if (decoded is! Map) return MediaProfile.empty;
  final results = decoded['results'];
  if (results is! List || results.isEmpty || results.first is! Map) {
    return MediaProfile.empty;
  }
  final row = results.first as Map;
  final vote = row['vote_average'];
  final value = vote is num ? vote.toStringAsFixed(1) : _number(vote);
  if (value == null || value.startsWith('0.0')) return MediaProfile.empty;
  final date = row['release_date']?.toString() ?? '';
  return MediaProfile(
    scores: [MediaScore(kind: ScoreKind.tmdb, value: value)],
    synopsis: _text(row['overview']),
    year: date.length >= 4 ? date.substring(0, 4) : null,
  );
}

Map<String, dynamic>? _cnBlock(Object? value) {
  if (value is! List) return null;
  Map<String, dynamic>? fallback;
  for (final item in value) {
    if (item is! Map) continue;
    final map = Map<String, dynamic>.from(item);
    fallback ??= map;
    if (map['lang']?.toString().toLowerCase() == 'cn') return map;
  }
  return fallback;
}

String? _names(Object? value) {
  if (value is! List) return null;
  final names = <String>[];
  for (final item in value) {
    if (names.length >= 8) break;
    if (item is! Map) continue;
    final block = _cnBlock(item['data']);
    final name = _text(block?['name']);
    if (name != null) names.add(name);
  }
  if (names.isEmpty) return null;
  return names.join(' / ');
}

String? _text(Object? value) {
  final text = value?.toString().trim() ?? '';
  if (text.isEmpty || text == 'N/A' || text == 'null') return null;
  return text;
}

String? _number(Object? value) {
  final text = _text(value);
  if (text == null) return null;
  final match = RegExp(r'\d+(?:\.\d+)?').firstMatch(text.replaceAll(',', ''));
  if (match == null) return null;
  final number = double.tryParse(match.group(0)!);
  if (number == null || number <= 0) return null;
  if (number == number.roundToDouble() && !match.group(0)!.contains('.')) {
    return number.toInt().toString();
  }
  return number.toStringAsFixed(1);
}

String _yearOf(String? raw) {
  final match = RegExp(r'(19|20)\d{2}').firstMatch(raw ?? '');
  return match?.group(0) ?? '';
}
