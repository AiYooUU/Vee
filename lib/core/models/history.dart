import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';

part 'history.g.dart';

@JsonSerializable(explicitToJson: true)
class History {
  final Site site;
  final Video video;

  /// 格式化后的播放列表；旧历史可能没有该字段
  @JsonKey(fromJson: _playUrlsFromJson, toJson: _playUrlsToJson)
  final Map<String, List<PlayUrl>> playUrls;

  final String? videoIndex;

  /// 观看时所在线路名。旧历史没有该字段。
  final String? vendorName;

  /// 观看时所在线路下标，线路名对不上时用它。
  final int? vendorIndex;

  final String? position;
  final DateTime? updateTime;

  const History({
    required this.site,
    required this.video,
    this.playUrls = const {},
    this.videoIndex,
    this.vendorName,
    this.vendorIndex,
    this.position,
    this.updateTime,
  });

  factory History.fromJson(Map<String, dynamic> json) =>
      _$HistoryFromJson(json);

  Map<String, dynamic> toJson() => _$HistoryToJson(this);
}

Map<String, List<PlayUrl>> _playUrlsFromJson(dynamic raw) {
  if (raw is! Map) return const {};
  return raw.map(
    (k, e) => MapEntry(
      k.toString(),
      (e as List<dynamic>)
          .map((x) => PlayUrl.fromJson(x as Map<String, dynamic>))
          .toList(),
    ),
  );
}

Map<String, dynamic> _playUrlsToJson(Map<String, List<PlayUrl>> map) =>
    map.map((k, e) => MapEntry(k, e.map((x) => x.toJson()).toList()));

@JsonSerializable()
class Histories {
  @Default([])
  final List<History> histories;

  const Histories({required this.histories});

  factory Histories.fromJson(Map<String, dynamic> json) =>
      _$HistoriesFromJson(json);

  Map<String, dynamic> toJson() => _$HistoriesToJson(this);
}
