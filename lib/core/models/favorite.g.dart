// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'favorite.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Favorite _$FavoriteFromJson(Map<String, dynamic> json) => Favorite(
  site: Site.fromJson(json['site'] as Map<String, dynamic>),
  video: Video.fromJson(json['video'] as Map<String, dynamic>),
  updateTime: json['updateTime'] == null
      ? null
      : DateTime.parse(json['updateTime'] as String),
);

Map<String, dynamic> _$FavoriteToJson(Favorite instance) => <String, dynamic>{
  'site': instance.site.toJson(),
  'video': instance.video.toJson(),
  'updateTime': instance.updateTime?.toIso8601String(),
};
