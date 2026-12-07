import 'package:vee/core/models/danmaku_comment.dart';

/// 一条可切换的弹幕源（不同平台 / 匹配结果）。
class DanmakuSource {
  const DanmakuSource({
    required this.id,
    required this.label,
    required this.comments,
    this.titleScore = 0,
    this.episodeScore = 0,
  });

  final String id;
  final String label;
  final List<DanmakuComment> comments;

  /// 与当前播放剧名的标题匹配分，越高越像同一部剧。
  final int titleScore;

  /// 与当前播放集数的匹配分。100=同一集，0=无法判断，负分=明确不是这一集。
  final int episodeScore;

  int get count => comments.length;
}
