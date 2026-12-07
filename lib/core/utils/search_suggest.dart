import 'package:lpinyin/lpinyin.dart';
import 'package:vee/core/models/hot_item.dart';

/// 根据输入字母/拼音，从热搜和历史中给出联想。
List<String> suggestSearch({
  required String query,
  required List<String> histories,
  required List<HotItem> hots,
  int limit = 8,
}) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) {
    return histories.take(limit).toList();
  }

  final scored = <_Scored>[];
  void consider(String title) {
    if (title.trim().isEmpty) return;
    final score = matchScore(title, q);
    if (score > 0) scored.add(_Scored(title, score));
  }

  for (final h in histories) {
    consider(h);
  }
  for (final hot in hots) {
    consider(hot.query);
  }

  scored.sort((a, b) => b.score.compareTo(a.score));
  final seen = <String>{};
  final out = <String>[];
  for (final item in scored) {
    if (seen.add(item.title)) out.add(item.title);
    if (out.length >= limit) break;
  }
  return out;
}

int matchScore(String title, String query) {
  final lower = title.toLowerCase();
  if (lower.startsWith(query)) return 100;
  if (lower.contains(query)) return 80;

  final pinyin = () {
    try {
      return PinyinHelper.getPinyinE(
        title,
        separator: '',
        defPinyin: '',
      ).toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    } catch (_) {
      return '';
    }
  }();
  if (pinyin.isNotEmpty) {
    if (pinyin.startsWith(query)) return 90;
    if (pinyin.contains(query)) return 65;
  }

  try {
    final short = PinyinHelper.getShortPinyin(title).toLowerCase();
    if (short.startsWith(query)) return 85;
    if (short.contains(query)) return 55;
  } catch (_) {}

  return 0;
}

class _Scored {
  const _Scored(this.title, this.score);
  final String title;
  final int score;
}
