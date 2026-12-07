class Notice {
  final bool shouldNotice;
  final bool needUnlock;
  final String noticeTitle;
  final String noticeContent;
  final int buttonCount;

  Notice({
    required this.shouldNotice,
    required this.needUnlock,
    required this.noticeTitle,
    required this.noticeContent,
    required this.buttonCount,
  });

  /// 用于判断「同一条通知」是否已被确认；内容变更后会重新弹出。
  String get fingerprint => '$noticeTitle\u0001$noticeContent';

  /// 规范化按钮数：仅支持 1（仅确认）或 2（稍后 + 确认）
  int get normalizedButtonCount => buttonCount <= 1 ? 1 : 2;

  factory Notice.fromJson(Map<String, dynamic> json) {
    final rawCount = json['button_count'];
    final count = rawCount is int
        ? rawCount
        : int.tryParse('$rawCount') ?? 1;

    return Notice(
      shouldNotice: json['should_notice'] == true,
      needUnlock: json['need_unlock'] == true,
      noticeTitle: '${json['notice_title'] ?? ''}',
      noticeContent: '${json['notice_content'] ?? ''}',
      buttonCount: count,
    );
  }
}
