class AppUpdate {
// 最新版本
  final String latestVersion;

  // 更新日志
  final String releaseNotes;

  // 下载地址
  final String downloadUrl;

  AppUpdate({
    required this.latestVersion,
    required this.releaseNotes,
    required this.downloadUrl,
  });

  factory AppUpdate.fromJson(Map<String, dynamic> json) {
    return AppUpdate(
      latestVersion: json['version'],
      releaseNotes: json['release_notes'] ?? '',
      downloadUrl: json['download_url'],
    );
  }
}