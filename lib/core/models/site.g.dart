// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'site.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Site _$SiteFromJson(Map<String, dynamic> json) => _Site(
  key: json['key'] as String,
  name: json['name'] as String,
  api: json['api'] as String,
  url: json['url'] as String,
  spare: json['spare'] as String,
  isUsing: (json['isUsing'] as num).toInt(),
  catnml:
      (json['catnml'] as List<dynamic>?)
          ?.map((e) => Category.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <Category>[],
  catPrivate:
      (_readCatPrivate(json, 'catPrivate') as List<dynamic>?)
          ?.map((e) => Category.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <Category>[],
  skipAd: json['skipAd'] as String,
  playUrl: json['playUrl'] as String,
  spider: _readSpider(json, 'spider') as String,
  isPrivate: _readPrivate(json, 'private') as bool? ?? false,
  portal: json['portal'] as String? ?? '',
  portalProbe:
      (_readProbe(json, 'portalProbe') as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
  allowProxy: _readAllowProxy(json, 'allowProxy') as bool? ?? false,
  wideCover: _readWideCover(json, 'wideCover') as bool? ?? false,
  coverReferer: _readCoverReferer(json, 'coverReferer') as bool? ?? false,
  isHomeSite: json['isHomeSite'] as bool? ?? false,
  searchable: json['searchable'] as bool? ?? false,
  enabled: json['enabled'] as bool? ?? true,
  css: _readCss(json, 'css') == null
      ? null
      : CssConfig.fromJson(_readCss(json, 'css') as Map<String, dynamic>),
);

Map<String, dynamic> _$SiteToJson(_Site instance) => <String, dynamic>{
  'key': instance.key,
  'name': instance.name,
  'api': instance.api,
  'url': instance.url,
  'spare': instance.spare,
  'isUsing': instance.isUsing,
  'catnml': instance.catnml,
  'catPrivate': instance.catPrivate,
  'skipAd': instance.skipAd,
  'playUrl': instance.playUrl,
  'spider': instance.spider,
  'private': instance.isPrivate,
  'portal': instance.portal,
  'portalProbe': instance.portalProbe,
  'allowProxy': instance.allowProxy,
  'wideCover': instance.wideCover,
  'coverReferer': instance.coverReferer,
  'isHomeSite': instance.isHomeSite,
  'searchable': instance.searchable,
  'enabled': instance.enabled,
  'css': instance.css,
};

_Sites _$SitesFromJson(Map<String, dynamic> json) => _Sites(
  sites:
      (json['sites'] as List<dynamic>?)
          ?.map((e) => Site.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$SitesToJson(_Sites instance) => <String, dynamic>{
  'sites': instance.sites,
};
