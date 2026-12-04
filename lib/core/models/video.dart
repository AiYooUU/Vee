import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee_core/vee_core.dart';

part 'video.g.dart';

@JsonSerializable()
class Video {
  @JsonKey(readValue: _readVodId)
  final int vodId;

  @JsonKey(name: 'type_id', defaultValue: 0)
  final int? typeId;

  @JsonKey(name: 'type_name')
  final String? typeName;

  @JsonKey(readValue: _readVodName)
  final String? vodName;

  @JsonKey(readValue: _readVodPic)
  final String? vodPic;
  @JsonKey(name: 'vod_pic_cache', defaultValue: '')
  final String? vodPicCache;
  @JsonKey(name: 'vod_actor')
  final String? vodActor;
  @JsonKey(name: 'vod_director')
  final String? vodDirector;
  @JsonKey(name: 'vod_remarks')
  final String? vodRemarks;
  @JsonKey(name: 'vod_area')
  final String? vodArea;
  @JsonKey(name: 'vod_lang')
  final String? vodLang;
  @JsonKey(readValue: _readVodYear)
  final String? vodYear;
  @JsonKey(readValue: _readVodScore)
  final String? vodScore;
  @JsonKey(name: 'vod_content')
  final String? vodContent;
  @JsonKey(name: 'vod_play_from')
  final String? vodVendor;
  @JsonKey(readValue: _readVodPlayUrl)
  final String? vodPlayUrl;
  @JsonKey(name: 'vod_down_url')
  final String? vodDownUrl;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final String? detailUrl;

  /// 豆瓣 / IMDb / TMDB / 番茄 / 观众 / MC，以及补上的简介演职员。不进站点 JSON。
  @JsonKey(includeFromJson: false, includeToJson: false)
  final MediaProfile? scores;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final Map<String, List<PlayUrl>>? playUrlMap;

  const Video({
    required this.vodId,
    this.typeId,
    this.typeName,
    this.vodName,
    this.vodPic,
    this.vodPicCache,
    this.vodActor,
    this.vodDirector,
    this.vodRemarks,
    this.vodArea,
    this.vodLang,
    this.vodYear,
    this.vodScore,
    this.vodContent,
    this.vodVendor,
    this.vodPlayUrl,
    this.vodDownUrl,
    this.detailUrl,
    this.playUrlMap,
    this.scores,
  });

  /// 苹果 CMS 各站字段类型不统一（`type_id` 常是字符串），不用生成代码里的强转。
  factory Video.fromJson(Map<String, dynamic> json) => Video(
        vodId: _readVodId(json, 'vodId'),
        typeId: parseInt(json['type_id']) ?? 0,
        typeName: _asNullableString(json['type_name']),
        vodName: _readVodName(json, 'vodName'),
        vodPic: _readVodPic(json, 'vodPic'),
        vodPicCache: _asNullableString(json['vod_pic_cache']) ?? '',
        vodActor: _asNullableString(json['vod_actor']),
        vodDirector: _asNullableString(json['vod_director']),
        vodRemarks: _asNullableString(json['vod_remarks']),
        vodArea: _asNullableString(json['vod_area']),
        vodLang: _asNullableString(json['vod_lang']),
        vodYear: _readVodYear(json, 'vodYear'),
        vodScore: _readVodScore(json, 'vodScore'),
        vodContent: _asNullableString(json['vod_content']),
        vodVendor: _asNullableString(json['vod_play_from']),
        vodPlayUrl: _readVodPlayUrl(json, 'vodPlayUrl'),
        vodDownUrl: _asNullableString(json['vod_down_url']),
      );

  Map<String, dynamic> toJson() => _$VideoToJson(this);

  Video copyWith({
    int? vodId,
    int? typeId,
    String? typeName,
    String? vodName,
    String? vodPic,
    String? vodPicCache,
    String? vodActor,
    String? vodDirector,
    String? vodRemarks,
    String? vodArea,
    String? vodLang,
    String? vodYear,
    String? vodScore,
    String? vodContent,
    String? vodVendor,
    String? vodPlayUrl,
    String? vodDownUrl,
    String? detailUrl,
    Map<String, List<PlayUrl>>? playUrlMap,
    MediaProfile? scores,
  }) {
    return Video(
      vodId: vodId ?? this.vodId,
      typeId: typeId ?? this.typeId,
      typeName: typeName ?? this.typeName,
      vodName: vodName ?? this.vodName,
      vodPic: vodPic ?? this.vodPic,
      vodPicCache: vodPicCache ?? this.vodPicCache,
      vodActor: vodActor ?? this.vodActor,
      vodDirector: vodDirector ?? this.vodDirector,
      vodRemarks: vodRemarks ?? this.vodRemarks,
      vodArea: vodArea ?? this.vodArea,
      vodLang: vodLang ?? this.vodLang,
      vodYear: vodYear ?? this.vodYear,
      vodScore: vodScore ?? this.vodScore,
      vodContent: vodContent ?? this.vodContent,
      vodVendor: vodVendor ?? this.vodVendor,
      vodPlayUrl: vodPlayUrl ?? this.vodPlayUrl,
      vodDownUrl: vodDownUrl ?? this.vodDownUrl,
      detailUrl: detailUrl ?? this.detailUrl,
      playUrlMap: playUrlMap ?? this.playUrlMap,
      scores: scores ?? this.scores,
    );
  }

  /// 页面上已经读到的简介、年份、演职员优先；空的和「不详」用 [profile] 补。
  Video mergeMedia(MediaProfile profile) {
    if (profile.isEmpty) return this;
    String? keep(String? current, String? incoming) {
      if (!_missingMeta(current)) return current;
      if (_missingMeta(incoming)) return current;
      return incoming!.trim();
    }

    return copyWith(
      vodContent: keep(vodContent, profile.synopsis),
      vodYear: keep(vodYear, profile.year),
      vodActor: keep(vodActor, profile.actors),
      vodDirector: keep(vodDirector, profile.directors),
      vodArea: keep(vodArea, profile.area),
      scores: profile,
    );
  }

  /// 空评分和 0 分不展示。有多来源评分时，手机端只用豆瓣，没有再用后面的。
  String? get displayScore {
    final remote = scores?.primary?.compact ?? '';
    if (remote.isNotEmpty) return remote;
    final raw = (vodScore ?? '').trim();
    if (raw.isEmpty) return null;
    final value = double.tryParse(raw);
    if (value != null && value == 0) return null;
    return raw;
  }
}

bool _missingMeta(String? value) {
  final text = (value ?? '').trim();
  return text.isEmpty || text == '不详' || text == '未知';
}

/// 读取VodId
int _readVodId(Map json, String field) {
  if (json['id'] != null) {
    return int.tryParse(json['id'].toString()) ?? 0;
  }
  // 历史记录 toJson 写的是 vodId；接口常见 vod_id
  return int.tryParse(
        (json['vod_id'] ?? json['vodId'] ?? json[field])?.toString() ?? '',
      ) ??
      0;
}

/// 读取VodName
String _readVodName(Map json, String field) {
  if (json['title'] != null && json['title'] is String) {
    return json['title'] ?? '';
  }

  return (json['vod_name'] ?? json['vodName'] ?? json[field] ?? '').toString();
}

/// 读取VodPic
String _readVodPic(Map json, String field) {
  if (json['pic'] != null && json['pic'] is Map) {
    return json['pic'] == null ? '' : Pic.fromJson(json['pic']).large ?? '';
  }

  // 接口多为 vod_pic；History 本地序列化写的是 vodPic —— 两者都要认
  return (json['vod_pic'] ?? json['vodPic'] ?? json[field] ?? '').toString();
}

/// 读取VodYear
String _readVodYear(Map json, String field) {
  if (json['year'] != null && json['year'] is String) {
    return json['year'] ?? '';
  }

  return (json['vod_year'] ?? json['vodYear'] ?? json[field] ?? '').toString();
}

/// 读取VodScore
String _readVodScore(Map json, String field) {
  if (json['rating'] != null && json['rating'] is Map) {
    return Rating.fromJson(json['rating']).value.toString();
  }

  return (json['vod_score'] ?? json['vodScore'] ?? json[field] ?? '')
      .toString();
}

/// 读取VodPlayUrl
String _readVodPlayUrl(Map json, String field) {
  if (json['vod_url'] != null && json['vod_url'] is String) {
    return json['vod_url'] ?? '';
  }

  return (json['vod_play_url'] ?? json['vodPlayUrl'] ?? json[field] ?? '')
      .toString();
}

@JsonSerializable()
class Videos {
  @JsonKey(name: 'code')
  final int? code;
  @JsonKey(name: 'msg')
  final String? msg;
  @JsonKey(name: 'page')
  final int? page;
  @JsonKey(name: 'pagecount')
  final int? pagecount;
  @JsonKey(name: 'limit')
  final int? limit;
  @JsonKey(name: 'total')
  final int? total;
  @Default([])
  final List<Video> list;

  const Videos({
    this.code,
    this.msg,
    this.page,
    this.pagecount,
    this.limit,
    this.total,
    required this.list,
  });

  /// 网络爬虫无结果时常只有 `{code:-1,msg:"No data."}`、没有 `list`。
  /// 生成代码会对 null list 强转失败，这里走可空解析。
  factory Videos.fromJson(Map<String, dynamic> json) =>
      Videos.fromJsonWithKey(json, 'list');

  Map<String, dynamic> toJson() => _$VideosToJson(this);

  factory Videos.fromJsonWithKey(Map<String, dynamic> json, String itemKey) {
    final rawList = json[itemKey];

    final videos = <Video>[];
    if (rawList is List) {
      for (final e in rawList) {
        if (e is Map<String, dynamic>) {
          videos.add(Video.fromJson(e));
        } else if (e is Map) {
          videos.add(Video.fromJson(Map<String, dynamic>.from(e)));
        }
      }
    }

    return Videos(
      code: parseInt(json['code']),
      msg: json['msg']?.toString(),
      page: parseInt(json['page']),
      pagecount: parseInt(json['pagecount']),
      limit: parseInt(json['limit']),
      total: parseInt(json['total']),
      list: videos,
    );
  }
}

int? parseInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value; // 如果已经是 int，直接返回
  if (value is double) return value.toInt();
  if (value is String) {
    return int.tryParse(value.trim()); // 尝试将 String 转为 int，失败返回 null
  }
  return null; // 其他类型返回 null
}

String? _asNullableString(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? '' : text;
}

// -----------------------------豆瓣---------------------------------//
/// 豆瓣封面
class Pic {
  String? large;
  String? normal;

  Pic({this.large, this.normal});

  Pic.fromJson(Map<String, dynamic> json) {
    if (json["large"] is String) {
      large = json["large"];
    }
    if (json["normal"] is String) {
      normal = json["normal"];
    }
  }
}

/// 豆瓣评分
class Rating {
  int count = 0;
  int max = 0;
  double starCount = 0.0;
  double value = 0.0;
  Rating({
    required this.count,
    required this.max,
    required this.starCount,
    required this.value,
  });

  Rating.fromJson(Map<String, dynamic> json) {
    if (json["count"] is int) {
      count = json["count"];
    }
    if (json["max"] is int) {
      max = json["max"];
    }
    if (json["star_count"] is double) {
      starCount = json["star_count"];
    }
    if (json["value"] is double) {
      value = json["value"];
    }
  }
}
// -----------------------------豆瓣---------------------------------//

// -----------------------------其他---------------------------------//
