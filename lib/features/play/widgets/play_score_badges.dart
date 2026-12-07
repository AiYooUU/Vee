import 'package:flutter/material.dart';
import 'package:vee_core/vee_core.dart';

/// 播放页评分行：豆 / IMDb / TMDB / 番茄 / 观众 / MC。
class PlayScoreBadges extends StatelessWidget {
  const PlayScoreBadges({super.key, required this.scores, this.fallback});

  final List<MediaScore> scores;
  final String? fallback;

  @override
  Widget build(BuildContext context) {
    if (scores.isEmpty) {
      final single = fallback;
      if (single == null || single.isEmpty) return const SizedBox.shrink();
      return _badge(
        context,
        '评分',
        const Color(0xFFF5C518),
        Colors.black,
        single,
      );
    }
    return Wrap(
      spacing: 10,
      runSpacing: 6,
      children: [
        for (final score in scores)
          switch (score.kind) {
            ScoreKind.douban => _badge(
              context,
              '豆',
              const Color(0xFF2E963D),
              Colors.white,
              score.compact,
            ),
            ScoreKind.imdb => _badge(
              context,
              'IMDb',
              const Color(0xFFF5C518),
              Colors.black,
              score.compact,
            ),
            ScoreKind.tmdb => _badge(
              context,
              'TMDB',
              const Color(0xFF01B4E4),
              Colors.white,
              score.compact,
            ),
            ScoreKind.rotten => _badge(
              context,
              '番茄',
              const Color(0xFFFA320A),
              Colors.white,
              score.compact,
            ),
            ScoreKind.rottenAudience => _badge(
              context,
              '观众',
              const Color(0xFFFFB400),
              Colors.black,
              score.compact,
            ),
            ScoreKind.metacritic => _badge(
              context,
              'MC',
              const Color(0xFF66CC33),
              Colors.white,
              score.compact,
            ),
          },
      ],
    );
  }

  Widget _badge(
    BuildContext context,
    String label,
    Color color,
    Color onColor,
    String value,
  ) {
    final valueColor = Theme.of(context).brightness == Brightness.dark
        ? Colors.white
        : Theme.of(context).colorScheme.onSurface;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            child: Text(
              label,
              style: TextStyle(
                color: onColor,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
