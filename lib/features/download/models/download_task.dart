import 'dart:convert';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';

enum DownloadStatus {
  waiting,
  downloading,
  paused,
  completed,
  failed,
  canceled,
}

class DownloadEpisode {
  DownloadEpisode({
    required this.index,
    required this.playUrl,
    this.completed = false,
    this.localPath,
    this.taskId,
  });

  int index;
  PlayUrl playUrl;
  bool completed;
  String? localPath;
  String? taskId;
  bool converting = false;
  bool queued = false;
  double? conversionProgress;

  Map<String, dynamic> toJson() => {
    'index': index,
    'playUrl': playUrl.toJson(),
    'completed': completed,
    'localPath': localPath,
    'taskId': taskId,
  };

  factory DownloadEpisode.fromJson(Map<String, dynamic> json) {
    return DownloadEpisode(
      index: json['index'] as int,
      playUrl: PlayUrl.fromJson(json['playUrl'] as Map<String, dynamic>),
      completed: json['completed'] as bool? ?? false,
      localPath: json['localPath'] as String?,
      taskId: json['taskId'] as String?,
    );
  }
}

class DownloadTask {
  DownloadTask({
    required this.id,
    required this.site,
    required this.video,
    required this.episodes,
    this.status = DownloadStatus.waiting,
    this.progress = 0.0,
    this.speed = 0.0,
    DateTime? createTime,
    this.completeTime,
    this.errorMessage,
  }) : createTime = createTime ?? DateTime.now();

  String id;
  Site site;
  Video video;
  List<DownloadEpisode> episodes;
  DownloadStatus status;
  double progress;
  double speed;
  int? estimatedRemainingSeconds;
  DateTime createTime;
  DateTime? completeTime;
  String? errorMessage;

  int get totalEpisodes => episodes.length;
  int get finishedEpisodes => episodes.where((e) => e.completed).length;

  String get displayStatus {
    switch (status) {
      case DownloadStatus.waiting:
        return '等待中';
      case DownloadStatus.downloading:
        return '下载中';
      case DownloadStatus.paused:
        return '已暂停';
      case DownloadStatus.completed:
        return '已完成';
      case DownloadStatus.failed:
        return '下载失败';
      case DownloadStatus.canceled:
        return '已取消';
    }
  }

  String get episodeLabel {
    if (episodes.length == 1) return episodes.first.playUrl.name;
    return '已缓存 $finishedEpisodes/${episodes.length} 集';
  }

  String get progressText {
    if (status == DownloadStatus.completed) {
      return '已下载 ${episodes.length} 集';
    }
    return '${(progress * 100).toStringAsFixed(0)}%';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'site': site.toJson(),
    'video': video.toJson(),
    'episodes': episodes.map((e) => e.toJson()).toList(),
    'status': status.name,
    'progress': progress,
    'speed': speed,
    'createTime': createTime.toIso8601String(),
    'completeTime': completeTime?.toIso8601String(),
    'errorMessage': errorMessage,
  };

  factory DownloadTask.fromJson(Map<String, dynamic> json) {
    return DownloadTask(
      id: json['id'] as String,
      site: Site.fromJson(json['site'] as Map<String, dynamic>),
      video: Video.fromJson(json['video'] as Map<String, dynamic>),
      episodes: (json['episodes'] as List<dynamic>)
          .map((e) => DownloadEpisode.fromJson(e as Map<String, dynamic>))
          .toList(),
      status: DownloadStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => DownloadStatus.waiting,
      ),
      progress: (json['progress'] as num?)?.toDouble() ?? 0,
      speed: (json['speed'] as num?)?.toDouble() ?? 0,
      createTime:
          DateTime.tryParse(json['createTime'] as String? ?? '') ??
          DateTime.now(),
      completeTime: json['completeTime'] == null
          ? null
          : DateTime.tryParse(json['completeTime'] as String),
      errorMessage: json['errorMessage'] as String?,
    );
  }

  String serialize() => jsonEncode(toJson());

  factory DownloadTask.deserialize(String raw) =>
      DownloadTask.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}
