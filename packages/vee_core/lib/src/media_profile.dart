/// One outlet in the score row used on TV.
///
/// Mobile shows [MediaProfile.primary] only. TV can render every present kind:
/// 豆 / IMDb / TMDB / 番茄 / 观众 / MC.
enum ScoreKind {
  douban,
  imdb,
  tmdb,
  rotten,
  rottenAudience,
  metacritic,
}

class MediaScore {
  const MediaScore({required this.kind, required this.value});

  final ScoreKind kind;

  /// `7.9` or `77`. Percent kinds do not include the `%` sign.
  final String value;

  String get label => switch (kind) {
    ScoreKind.douban => '豆',
    ScoreKind.imdb => 'IMDb',
    ScoreKind.tmdb => 'TMDB',
    ScoreKind.rotten => '番茄',
    ScoreKind.rottenAudience => '观众',
    ScoreKind.metacritic => 'MC',
  };

  bool get isPercent =>
      kind == ScoreKind.rotten ||
      kind == ScoreKind.rottenAudience ||
      kind == ScoreKind.metacritic;

  /// Single number for the mobile row.
  String get compact {
    final raw = value.trim();
    if (raw.isEmpty) return '';
    if (isPercent && !raw.endsWith('%')) return '$raw%';
    return raw;
  }
}

/// Synopsis and scores for one title.
///
/// Text fields come from the page when the spider could read them, otherwise
/// from the shared lookup. Scores are only the outlets that actually returned
/// a number.
class MediaProfile {
  const MediaProfile({
    this.scores = const [],
    this.synopsis,
    this.year,
    this.actors,
    this.directors,
    this.area,
  });

  final List<MediaScore> scores;
  final String? synopsis;
  final String? year;
  final String? actors;
  final String? directors;
  final String? area;

  static const empty = MediaProfile();

  MediaScore? scoreOf(ScoreKind kind) {
    for (final score in scores) {
      if (score.kind == kind && score.value.trim().isNotEmpty) return score;
    }
    return null;
  }

  /// Mobile default: 豆瓣, then IMDb, then whatever else arrived.
  MediaScore? get primary {
    const order = [
      ScoreKind.douban,
      ScoreKind.imdb,
      ScoreKind.tmdb,
      ScoreKind.rotten,
      ScoreKind.rottenAudience,
      ScoreKind.metacritic,
    ];
    for (final kind in order) {
      final score = scoreOf(kind);
      if (score != null) return score;
    }
    return null;
  }

  bool get isEmpty =>
      scores.isEmpty &&
      _blank(synopsis) &&
      _blank(year) &&
      _blank(actors) &&
      _blank(directors) &&
      _blank(area);
}

bool _blank(String? value) => value == null || value.trim().isEmpty;
