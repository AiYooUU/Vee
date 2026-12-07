// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hot_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HotItem _$HotItemFromJson(Map<String, dynamic> json) => HotItem(
  query: json['Query'] as String,
  hotLevel: (json['HotLevel'] as num).toInt(),
);

Map<String, dynamic> _$HotItemToJson(HotItem instance) => <String, dynamic>{
  'Query': instance.query,
  'HotLevel': instance.hotLevel,
};

HotItems _$HotItemsFromJson(Map<String, dynamic> json) => HotItems(
  data: json['data'] == null
      ? null
      : HotListData.fromJson(json['data'] as Map<String, dynamic>),
  ret: (json['ret'] as num?)?.toInt(),
  msg: json['msg'] as String?,
);

Map<String, dynamic> _$HotItemsToJson(HotItems instance) => <String, dynamic>{
  'data': instance.data?.toJson(),
  'ret': instance.ret,
  'msg': instance.msg,
};

HotListData _$HotListDataFromJson(Map<String, dynamic> json) => HotListData(
  results:
      (json['Results'] as List<dynamic>?)
          ?.map((e) => HotListChannel.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$HotListDataToJson(HotListData instance) =>
    <String, dynamic>{
      'Results': instance.results.map((e) => e.toJson()).toList(),
    };

HotListChannel _$HotListChannelFromJson(Map<String, dynamic> json) =>
    HotListChannel(
      result: json['Result'] == null
          ? null
          : HotListResult.fromJson(json['Result'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$HotListChannelToJson(HotListChannel instance) =>
    <String, dynamic>{'Result': instance.result?.toJson()};

HotListResult _$HotListResultFromJson(Map<String, dynamic> json) =>
    HotListResult(
      listInfo:
          (json['ListInfo'] as List<dynamic>?)
              ?.map((e) => HotItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$HotListResultToJson(HotListResult instance) =>
    <String, dynamic>{
      'ListInfo': instance.listInfo.map((e) => e.toJson()).toList(),
    };
