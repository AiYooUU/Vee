// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

History _$HistoryFromJson(Map<String, dynamic> json) => History(
  site: Site.fromJson(json['site'] as Map<String, dynamic>),
  video: Video.fromJson(json['video'] as Map<String, dynamic>),
  playUrls: json['playUrls'] == null
      ? const {}
      : _playUrlsFromJson(json['playUrls']),
  videoIndex: json['videoIndex'] as String?,
  vendorName: json['vendorName'] as String?,
  vendorIndex: (json['vendorIndex'] as num?)?.toInt(),
  position: json['position'] as String?,
  updateTime: json['updateTime'] == null
      ? null
      : DateTime.parse(json['updateTime'] as String),
);

Map<String, dynamic> _$HistoryToJson(History instance) => <String, dynamic>{
  'site': instance.site.toJson(),
  'video': instance.video.toJson(),
  'playUrls': _playUrlsToJson(instance.playUrls),
  'videoIndex': instance.videoIndex,
  'vendorName': instance.vendorName,
  'vendorIndex': instance.vendorIndex,
  'position': instance.position,
  'updateTime': instance.updateTime?.toIso8601String(),
};

Histories _$HistoriesFromJson(Map<String, dynamic> json) => Histories(
  histories: (json['histories'] as List<dynamic>)
      .map((e) => History.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$HistoriesToJson(Histories instance) => <String, dynamic>{
  'histories': instance.histories,
};
