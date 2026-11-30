// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'video.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

// ignore: unused_element
Video _$VideoFromJson(Map<String, dynamic> json) => Video(
  vodId: (_readVodId(json, 'vodId') as num).toInt(),
  typeId: (json['type_id'] as num?)?.toInt() ?? 0,
  typeName: json['type_name'] as String?,
  vodName: _readVodName(json, 'vodName') as String?,
  vodPic: _readVodPic(json, 'vodPic') as String?,
  vodPicCache: json['vod_pic_cache'] as String? ?? '',
  vodActor: json['vod_actor'] as String?,
  vodDirector: json['vod_director'] as String?,
  vodRemarks: json['vod_remarks'] as String?,
  vodArea: json['vod_area'] as String?,
  vodLang: json['vod_lang'] as String?,
  vodYear: _readVodYear(json, 'vodYear') as String?,
  vodScore: _readVodScore(json, 'vodScore') as String?,
  vodContent: json['vod_content'] as String?,
  vodVendor: json['vod_play_from'] as String?,
  vodPlayUrl: _readVodPlayUrl(json, 'vodPlayUrl') as String?,
  vodDownUrl: json['vod_down_url'] as String?,
);

Map<String, dynamic> _$VideoToJson(Video instance) => <String, dynamic>{
  'vodId': instance.vodId,
  'type_id': instance.typeId,
  'type_name': instance.typeName,
  'vodName': instance.vodName,
  'vodPic': instance.vodPic,
  'vod_pic_cache': instance.vodPicCache,
  'vod_actor': instance.vodActor,
  'vod_director': instance.vodDirector,
  'vod_remarks': instance.vodRemarks,
  'vod_area': instance.vodArea,
  'vod_lang': instance.vodLang,
  'vodYear': instance.vodYear,
  'vodScore': instance.vodScore,
  'vod_content': instance.vodContent,
  'vod_play_from': instance.vodVendor,
  'vodPlayUrl': instance.vodPlayUrl,
  'vod_down_url': instance.vodDownUrl,
};

// ignore: unused_element
Videos _$VideosFromJson(Map<String, dynamic> json) => Videos(
  code: (json['code'] as num?)?.toInt(),
  msg: json['msg'] as String?,
  page: (json['page'] as num?)?.toInt(),
  pagecount: (json['pagecount'] as num?)?.toInt(),
  limit: (json['limit'] as num?)?.toInt(),
  total: (json['total'] as num?)?.toInt(),
  list: (json['list'] as List<dynamic>)
      .map((e) => Video.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$VideosToJson(Videos instance) => <String, dynamic>{
  'code': instance.code,
  'msg': instance.msg,
  'page': instance.page,
  'pagecount': instance.pagecount,
  'limit': instance.limit,
  'total': instance.total,
  'list': instance.list,
};
