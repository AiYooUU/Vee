import 'package:freezed_annotation/freezed_annotation.dart';

part 'play_url.g.dart';

@JsonSerializable()
/// 播放地址
class PlayUrl {
  // 播放地址名称
  String name;
  // 视频播放地址
  String url;

  PlayUrl({required this.name, required this.url});

  factory PlayUrl.fromJson(Map<String, dynamic> json) =>
      _$PlayUrlFromJson(json);

  Map<String, dynamic> toJson() => _$PlayUrlToJson(this);
}
