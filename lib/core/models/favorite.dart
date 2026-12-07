import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';

part 'favorite.g.dart';

@JsonSerializable(explicitToJson: true)
class Favorite {
  final Site site;
  final Video video;
  final DateTime? updateTime;

  const Favorite({required this.site, required this.video, this.updateTime});

  factory Favorite.fromJson(Map<String, dynamic> json) =>
      _$FavoriteFromJson(json);

  Map<String, dynamic> toJson() => _$FavoriteToJson(this);
}
