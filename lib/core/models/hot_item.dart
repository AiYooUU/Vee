import 'dart:convert';

import 'package:json_annotation/json_annotation.dart';

part 'hot_item.g.dart';

@JsonSerializable()
class HotItem {
  @JsonKey(name: 'Query')
  final String query;

  @JsonKey(name: 'HotLevel')
  final int hotLevel;

  const HotItem({required this.query, required this.hotLevel});

  factory HotItem.fromJson(Map<String, dynamic> json) =>
      _$HotItemFromJson(json);

  Map<String, dynamic> toJson() => _$HotItemToJson(this);
}

@JsonSerializable(explicitToJson: true)
class HotItems {
  final HotListData? data;
  final int? ret;
  final String? msg;

  const HotItems({this.data, this.ret, this.msg});

  List<HotItem> get list {
    final items = <({HotItem item, int sourceIndex})>[];
    var sourceIndex = 0;
    for (final channel in data?.results ?? const <HotListChannel>[]) {
      for (final item in channel.result?.listInfo ?? const <HotItem>[]) {
        items.add((item: item, sourceIndex: sourceIndex++));
      }
    }

    items.sort((a, b) {
      final levelComparison = b.item.hotLevel.compareTo(a.item.hotLevel);
      return levelComparison != 0
          ? levelComparison
          : a.sourceIndex.compareTo(b.sourceIndex);
    });

    return [for (final entry in items) entry.item];
  }

  factory HotItems.fromJson(Object? json) {
    final Object? payload = json is String ? jsonDecode(json) : json;
    if (payload is! Map) {
      throw const FormatException('Invalid hot-list response');
    }
    return _$HotItemsFromJson(Map<String, dynamic>.from(payload));
  }

  Map<String, dynamic> toJson() => _$HotItemsToJson(this);
}

@JsonSerializable(explicitToJson: true)
class HotListData {
  @JsonKey(name: 'Results')
  final List<HotListChannel> results;

  const HotListData({this.results = const []});

  factory HotListData.fromJson(Map<String, dynamic> json) =>
      _$HotListDataFromJson(json);

  Map<String, dynamic> toJson() => _$HotListDataToJson(this);
}

@JsonSerializable(explicitToJson: true)
class HotListChannel {
  @JsonKey(name: 'Result')
  final HotListResult? result;

  const HotListChannel({this.result});

  factory HotListChannel.fromJson(Map<String, dynamic> json) =>
      _$HotListChannelFromJson(json);

  Map<String, dynamic> toJson() => _$HotListChannelToJson(this);
}

@JsonSerializable(explicitToJson: true)
class HotListResult {
  @JsonKey(name: 'ListInfo')
  final List<HotItem> listInfo;

  const HotListResult({this.listInfo = const []});

  factory HotListResult.fromJson(Map<String, dynamic> json) =>
      _$HotListResultFromJson(json);

  Map<String, dynamic> toJson() => _$HotListResultToJson(this);
}
