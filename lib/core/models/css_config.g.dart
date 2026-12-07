// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'css_config.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PlaylistConfig _$PlaylistConfigFromJson(Map<String, dynamic> json) =>
    _PlaylistConfig(
      mode: $enumDecode(_$PlaylistModeEnumMap, json['mode']),
      panel: json['panel'] as String,
      link: json['link'] as String,
      heading: json['heading'] as String?,
      tab: json['tab'] as String?,
      tabNameAttr: json['tabNameAttr'] as String? ?? 'alt',
      tabNameSelector: json['tabNameSelector'] as String?,
      tabTargetAttr: json['tabTargetAttr'] as String?,
    );

Map<String, dynamic> _$PlaylistConfigToJson(_PlaylistConfig instance) =>
    <String, dynamic>{
      'mode': _$PlaylistModeEnumMap[instance.mode]!,
      'panel': instance.panel,
      'link': instance.link,
      'heading': instance.heading,
      'tab': instance.tab,
      'tabNameAttr': instance.tabNameAttr,
      'tabNameSelector': instance.tabNameSelector,
      'tabTargetAttr': instance.tabTargetAttr,
    };

const _$PlaylistModeEnumMap = {
  PlaylistMode.panelsWithHeading: 'panelsWithHeading',
  PlaylistMode.tabsWithPanels: 'tabsWithPanels',
  PlaylistMode.detailSelf: 'detailSelf',
};

_SearchApiConfig _$SearchApiConfigFromJson(Map<String, dynamic> json) =>
    _SearchApiConfig(
      url: json['url'] as String,
      method: json['method'] as String? ?? 'POST',
      bodyType: json['bodyType'] as String? ?? 'form',
      body: (json['body'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, e as String),
      ),
      headers: (json['headers'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, e as String),
      ),
      list: json['list'] as String,
      id: json['id'] as String? ?? 'id',
      title: json['title'] as String? ?? 'title',
      pic: json['pic'] as String?,
      year: json['year'] as String?,
      content: json['content'] as String?,
      totalPages: json['totalPages'] as String?,
      detailUrl: json['detailUrl'] as String,
    );

Map<String, dynamic> _$SearchApiConfigToJson(_SearchApiConfig instance) =>
    <String, dynamic>{
      'url': instance.url,
      'method': instance.method,
      'bodyType': instance.bodyType,
      'body': instance.body,
      'headers': instance.headers,
      'list': instance.list,
      'id': instance.id,
      'title': instance.title,
      'pic': instance.pic,
      'year': instance.year,
      'content': instance.content,
      'totalPages': instance.totalPages,
      'detailUrl': instance.detailUrl,
    };

_CssConfig _$CssConfigFromJson(Map<String, dynamic> json) => _CssConfig(
  categoryUrl: json['categoryUrl'] as String,
  categoryFirstUrl: json['categoryFirstUrl'] as String?,
  homeUrl: json['homeUrl'] as String?,
  searchUrl: json['searchUrl'] as String,
  searchPageUrl: json['searchPageUrl'] as String?,
  listItem: json['listItem'] as String,
  searchListItem: json['searchListItem'] as String?,
  thumb: json['thumb'] as String,
  link: json['link'] as String?,
  titleSelector: json['titleSelector'] as String?,
  picSelector: json['picSelector'] as String?,
  picAttr: json['picAttr'] as String?,
  picDecrypt: json['picDecrypt'] as bool? ?? false,
  picDecryptKey: json['picDecryptKey'] as String?,
  picDecryptIv: json['picDecryptIv'] as String?,
  yearSelector: json['yearSelector'] as String?,
  videoDefaults: (json['videoDefaults'] as Map<String, dynamic>?)?.map(
    (k, e) => MapEntry(k, e as String),
  ),
  keyAttr: json['keyAttr'] as String?,
  rating: json['rating'] as String?,
  ratingFromThumb: json['ratingFromThumb'] as bool? ?? false,
  status: json['status'] as String?,
  detailReady: json['detailReady'] as String,
  playlist: PlaylistConfig.fromJson(json['playlist'] as Map<String, dynamic>),
  playIframe: json['playIframe'] as String? ?? '#playleft iframe',
  mediaHint: json['mediaHint'] as String?,
  detailFollowLinks: json['detailFollowLinks'] as String?,
  detailFollowPrefer: json['detailFollowPrefer'] as String?,
  detailFollowSkip: json['detailFollowSkip'] as String?,
  playReferer: (json['playReferer'] as Map<String, dynamic>?)?.map(
    (k, e) => MapEntry(k, e as String),
  ),
  playAction: json['playAction'] as String? ?? '',
  categoryButton: json['categoryButton'] as String?,
  pageButton: json['pageButton'] as String?,
  openTarget: json['openTarget'] as String?,
  playButton: json['playButton'] as String?,
  searchInput: json['searchInput'] as String?,
  searchSubmit: json['searchSubmit'] as String?,
  searchPagination:
      $enumDecodeNullable(
        _$SearchPaginationModeEnumMap,
        json['searchPagination'],
      ) ??
      SearchPaginationMode.linkHrefs,
  searchPageLinks: json['searchPageLinks'] as String?,
  searchLastPageLink: json['searchLastPageLink'] as String?,
  searchMaxPages: (json['searchMaxPages'] as num?)?.toInt() ?? 5,
  searchApi: json['searchApi'] == null
      ? null
      : SearchApiConfig.fromJson(json['searchApi'] as Map<String, dynamic>),
  meta: json['meta'] == null
      ? null
      : PageMetaConfig.fromJson(json['meta'] as Map<String, dynamic>),
);

Map<String, dynamic> _$CssConfigToJson(
  _CssConfig instance,
) => <String, dynamic>{
  'categoryUrl': instance.categoryUrl,
  'categoryFirstUrl': instance.categoryFirstUrl,
  'homeUrl': instance.homeUrl,
  'searchUrl': instance.searchUrl,
  'searchPageUrl': instance.searchPageUrl,
  'listItem': instance.listItem,
  'searchListItem': instance.searchListItem,
  'thumb': instance.thumb,
  'link': instance.link,
  'titleSelector': instance.titleSelector,
  'picSelector': instance.picSelector,
  'picAttr': instance.picAttr,
  'picDecrypt': instance.picDecrypt,
  'picDecryptKey': instance.picDecryptKey,
  'picDecryptIv': instance.picDecryptIv,
  'yearSelector': instance.yearSelector,
  'videoDefaults': instance.videoDefaults,
  'keyAttr': instance.keyAttr,
  'rating': instance.rating,
  'ratingFromThumb': instance.ratingFromThumb,
  'status': instance.status,
  'detailReady': instance.detailReady,
  'playlist': instance.playlist,
  'playIframe': instance.playIframe,
  'mediaHint': instance.mediaHint,
  'detailFollowLinks': instance.detailFollowLinks,
  'detailFollowPrefer': instance.detailFollowPrefer,
  'detailFollowSkip': instance.detailFollowSkip,
  'playReferer': instance.playReferer,
  'playAction': instance.playAction,
  'categoryButton': instance.categoryButton,
  'pageButton': instance.pageButton,
  'openTarget': instance.openTarget,
  'playButton': instance.playButton,
  'searchInput': instance.searchInput,
  'searchSubmit': instance.searchSubmit,
  'searchPagination': _$SearchPaginationModeEnumMap[instance.searchPagination]!,
  'searchPageLinks': instance.searchPageLinks,
  'searchLastPageLink': instance.searchLastPageLink,
  'searchMaxPages': instance.searchMaxPages,
  'searchApi': instance.searchApi,
  'meta': instance.meta,
};

const _$SearchPaginationModeEnumMap = {
  SearchPaginationMode.linkHrefs: 'linkHrefs',
  SearchPaginationMode.numberedPages: 'numberedPages',
};
