// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'site.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Site {

 String get key; String get name; String get api; String get url; String get spare; int get isUsing;/// 普通分类。与 [catPrivate] 一并作为配置分类；CMS 两者都空时从 `?ac=list` 拉。
 List<Category> get catnml;/// 私密分类（常与 [isPrivate] 站源一起用）。旧线路写在 `cato18`。
/// 与 [catnml] 同等对待：可单独配置，也可在 CMS 上省略改由接口拉取。
@JsonKey(readValue: _readCatPrivate) List<Category> get catPrivate; String get skipAd; String get playUrl;@JsonKey(readValue: _readSpider) String get spider;/// 线路声明的私密站源：历史/收藏自动进入私密页，不影响站源可见性。
/// 旧线路用 `minion` 表示同一件事。
@JsonKey(name: 'private', readValue: _readPrivate) bool get isPrivate;/// 发布页地址（base64 或明文），域名失效时从这里找新域名。
 String get portal;/// 判断新域名可用的首页特征，字符串（逗号分隔）或数组。
@JsonKey(readValue: _readProbe) List<String> get portalProbe;/// 直连失败时允许经自建服务端转发；未声明时跟随 [isPrivate]。
@JsonKey(readValue: _readAllowProxy) bool get allowProxy;/// 封面按原始宽高比一行一张展示；未声明时跟随 [isPrivate]。
@JsonKey(readValue: _readWideCover) bool get wideCover;/// CMS 封面请求带上接口源站的 Referer（防盗链图床）；未声明时跟随 [isPrivate]。
@JsonKey(readValue: _readCoverReferer) bool get coverReferer; bool get isHomeSite; bool get searchable;/// 用户是否启用该站源（本地偏好，默认全部使用）
 bool get enabled;/// Css（Headless Web）抓取配置；spider=Css 时必填。旧线路写在 `xpath`。
@JsonKey(readValue: _readCss) CssConfig? get css;
/// Create a copy of Site
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SiteCopyWith<Site> get copyWith => _$SiteCopyWithImpl<Site>(this as Site, _$identity);

  /// Serializes this Site to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Site&&(identical(other.key, key) || other.key == key)&&(identical(other.name, name) || other.name == name)&&(identical(other.api, api) || other.api == api)&&(identical(other.url, url) || other.url == url)&&(identical(other.spare, spare) || other.spare == spare)&&(identical(other.isUsing, isUsing) || other.isUsing == isUsing)&&const DeepCollectionEquality().equals(other.catnml, catnml)&&const DeepCollectionEquality().equals(other.catPrivate, catPrivate)&&(identical(other.skipAd, skipAd) || other.skipAd == skipAd)&&(identical(other.playUrl, playUrl) || other.playUrl == playUrl)&&(identical(other.spider, spider) || other.spider == spider)&&(identical(other.isPrivate, isPrivate) || other.isPrivate == isPrivate)&&(identical(other.portal, portal) || other.portal == portal)&&const DeepCollectionEquality().equals(other.portalProbe, portalProbe)&&(identical(other.allowProxy, allowProxy) || other.allowProxy == allowProxy)&&(identical(other.wideCover, wideCover) || other.wideCover == wideCover)&&(identical(other.coverReferer, coverReferer) || other.coverReferer == coverReferer)&&(identical(other.isHomeSite, isHomeSite) || other.isHomeSite == isHomeSite)&&(identical(other.searchable, searchable) || other.searchable == searchable)&&(identical(other.enabled, enabled) || other.enabled == enabled)&&(identical(other.css, css) || other.css == css));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,key,name,api,url,spare,isUsing,const DeepCollectionEquality().hash(catnml),const DeepCollectionEquality().hash(catPrivate),skipAd,playUrl,spider,isPrivate,portal,const DeepCollectionEquality().hash(portalProbe),allowProxy,wideCover,coverReferer,isHomeSite,searchable,enabled,css]);

@override
String toString() {
  return 'Site(key: $key, name: $name, api: $api, url: $url, spare: $spare, isUsing: $isUsing, catnml: $catnml, catPrivate: $catPrivate, skipAd: $skipAd, playUrl: $playUrl, spider: $spider, isPrivate: $isPrivate, portal: $portal, portalProbe: $portalProbe, allowProxy: $allowProxy, wideCover: $wideCover, coverReferer: $coverReferer, isHomeSite: $isHomeSite, searchable: $searchable, enabled: $enabled, css: $css)';
}


}

/// @nodoc
abstract mixin class $SiteCopyWith<$Res>  {
  factory $SiteCopyWith(Site value, $Res Function(Site) _then) = _$SiteCopyWithImpl;
@useResult
$Res call({
 String key, String name, String api, String url, String spare, int isUsing, List<Category> catnml,@JsonKey(readValue: _readCatPrivate) List<Category> catPrivate, String skipAd, String playUrl,@JsonKey(readValue: _readSpider) String spider,@JsonKey(name: 'private', readValue: _readPrivate) bool isPrivate, String portal,@JsonKey(readValue: _readProbe) List<String> portalProbe,@JsonKey(readValue: _readAllowProxy) bool allowProxy,@JsonKey(readValue: _readWideCover) bool wideCover,@JsonKey(readValue: _readCoverReferer) bool coverReferer, bool isHomeSite, bool searchable, bool enabled,@JsonKey(readValue: _readCss) CssConfig? css
});


$CssConfigCopyWith<$Res>? get css;

}
/// @nodoc
class _$SiteCopyWithImpl<$Res>
    implements $SiteCopyWith<$Res> {
  _$SiteCopyWithImpl(this._self, this._then);

  final Site _self;
  final $Res Function(Site) _then;

/// Create a copy of Site
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? key = null,Object? name = null,Object? api = null,Object? url = null,Object? spare = null,Object? isUsing = null,Object? catnml = null,Object? catPrivate = null,Object? skipAd = null,Object? playUrl = null,Object? spider = null,Object? isPrivate = null,Object? portal = null,Object? portalProbe = null,Object? allowProxy = null,Object? wideCover = null,Object? coverReferer = null,Object? isHomeSite = null,Object? searchable = null,Object? enabled = null,Object? css = freezed,}) {
  return _then(_self.copyWith(
key: null == key ? _self.key : key // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,api: null == api ? _self.api : api // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,spare: null == spare ? _self.spare : spare // ignore: cast_nullable_to_non_nullable
as String,isUsing: null == isUsing ? _self.isUsing : isUsing // ignore: cast_nullable_to_non_nullable
as int,catnml: null == catnml ? _self.catnml : catnml // ignore: cast_nullable_to_non_nullable
as List<Category>,catPrivate: null == catPrivate ? _self.catPrivate : catPrivate // ignore: cast_nullable_to_non_nullable
as List<Category>,skipAd: null == skipAd ? _self.skipAd : skipAd // ignore: cast_nullable_to_non_nullable
as String,playUrl: null == playUrl ? _self.playUrl : playUrl // ignore: cast_nullable_to_non_nullable
as String,spider: null == spider ? _self.spider : spider // ignore: cast_nullable_to_non_nullable
as String,isPrivate: null == isPrivate ? _self.isPrivate : isPrivate // ignore: cast_nullable_to_non_nullable
as bool,portal: null == portal ? _self.portal : portal // ignore: cast_nullable_to_non_nullable
as String,portalProbe: null == portalProbe ? _self.portalProbe : portalProbe // ignore: cast_nullable_to_non_nullable
as List<String>,allowProxy: null == allowProxy ? _self.allowProxy : allowProxy // ignore: cast_nullable_to_non_nullable
as bool,wideCover: null == wideCover ? _self.wideCover : wideCover // ignore: cast_nullable_to_non_nullable
as bool,coverReferer: null == coverReferer ? _self.coverReferer : coverReferer // ignore: cast_nullable_to_non_nullable
as bool,isHomeSite: null == isHomeSite ? _self.isHomeSite : isHomeSite // ignore: cast_nullable_to_non_nullable
as bool,searchable: null == searchable ? _self.searchable : searchable // ignore: cast_nullable_to_non_nullable
as bool,enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,css: freezed == css ? _self.css : css // ignore: cast_nullable_to_non_nullable
as CssConfig?,
  ));
}
/// Create a copy of Site
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CssConfigCopyWith<$Res>? get css {
    if (_self.css == null) {
    return null;
  }

  return $CssConfigCopyWith<$Res>(_self.css!, (value) {
    return _then(_self.copyWith(css: value));
  });
}
}


/// Adds pattern-matching-related methods to [Site].
extension SitePatterns on Site {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Site value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Site() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Site value)  $default,){
final _that = this;
switch (_that) {
case _Site():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Site value)?  $default,){
final _that = this;
switch (_that) {
case _Site() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String key,  String name,  String api,  String url,  String spare,  int isUsing,  List<Category> catnml, @JsonKey(readValue: _readCatPrivate)  List<Category> catPrivate,  String skipAd,  String playUrl, @JsonKey(readValue: _readSpider)  String spider, @JsonKey(name: 'private', readValue: _readPrivate)  bool isPrivate,  String portal, @JsonKey(readValue: _readProbe)  List<String> portalProbe, @JsonKey(readValue: _readAllowProxy)  bool allowProxy, @JsonKey(readValue: _readWideCover)  bool wideCover, @JsonKey(readValue: _readCoverReferer)  bool coverReferer,  bool isHomeSite,  bool searchable,  bool enabled, @JsonKey(readValue: _readCss)  CssConfig? css)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Site() when $default != null:
return $default(_that.key,_that.name,_that.api,_that.url,_that.spare,_that.isUsing,_that.catnml,_that.catPrivate,_that.skipAd,_that.playUrl,_that.spider,_that.isPrivate,_that.portal,_that.portalProbe,_that.allowProxy,_that.wideCover,_that.coverReferer,_that.isHomeSite,_that.searchable,_that.enabled,_that.css);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String key,  String name,  String api,  String url,  String spare,  int isUsing,  List<Category> catnml, @JsonKey(readValue: _readCatPrivate)  List<Category> catPrivate,  String skipAd,  String playUrl, @JsonKey(readValue: _readSpider)  String spider, @JsonKey(name: 'private', readValue: _readPrivate)  bool isPrivate,  String portal, @JsonKey(readValue: _readProbe)  List<String> portalProbe, @JsonKey(readValue: _readAllowProxy)  bool allowProxy, @JsonKey(readValue: _readWideCover)  bool wideCover, @JsonKey(readValue: _readCoverReferer)  bool coverReferer,  bool isHomeSite,  bool searchable,  bool enabled, @JsonKey(readValue: _readCss)  CssConfig? css)  $default,) {final _that = this;
switch (_that) {
case _Site():
return $default(_that.key,_that.name,_that.api,_that.url,_that.spare,_that.isUsing,_that.catnml,_that.catPrivate,_that.skipAd,_that.playUrl,_that.spider,_that.isPrivate,_that.portal,_that.portalProbe,_that.allowProxy,_that.wideCover,_that.coverReferer,_that.isHomeSite,_that.searchable,_that.enabled,_that.css);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String key,  String name,  String api,  String url,  String spare,  int isUsing,  List<Category> catnml, @JsonKey(readValue: _readCatPrivate)  List<Category> catPrivate,  String skipAd,  String playUrl, @JsonKey(readValue: _readSpider)  String spider, @JsonKey(name: 'private', readValue: _readPrivate)  bool isPrivate,  String portal, @JsonKey(readValue: _readProbe)  List<String> portalProbe, @JsonKey(readValue: _readAllowProxy)  bool allowProxy, @JsonKey(readValue: _readWideCover)  bool wideCover, @JsonKey(readValue: _readCoverReferer)  bool coverReferer,  bool isHomeSite,  bool searchable,  bool enabled, @JsonKey(readValue: _readCss)  CssConfig? css)?  $default,) {final _that = this;
switch (_that) {
case _Site() when $default != null:
return $default(_that.key,_that.name,_that.api,_that.url,_that.spare,_that.isUsing,_that.catnml,_that.catPrivate,_that.skipAd,_that.playUrl,_that.spider,_that.isPrivate,_that.portal,_that.portalProbe,_that.allowProxy,_that.wideCover,_that.coverReferer,_that.isHomeSite,_that.searchable,_that.enabled,_that.css);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Site extends Site {
  const _Site({required this.key, required this.name, required this.api, required this.url, required this.spare, required this.isUsing, final  List<Category> catnml = const <Category>[], @JsonKey(readValue: _readCatPrivate) final  List<Category> catPrivate = const <Category>[], required this.skipAd, required this.playUrl, @JsonKey(readValue: _readSpider) required this.spider, @JsonKey(name: 'private', readValue: _readPrivate) this.isPrivate = false, this.portal = '', @JsonKey(readValue: _readProbe) final  List<String> portalProbe = const <String>[], @JsonKey(readValue: _readAllowProxy) this.allowProxy = false, @JsonKey(readValue: _readWideCover) this.wideCover = false, @JsonKey(readValue: _readCoverReferer) this.coverReferer = false, this.isHomeSite = false, this.searchable = false, this.enabled = true, @JsonKey(readValue: _readCss) this.css}): _catnml = catnml,_catPrivate = catPrivate,_portalProbe = portalProbe,super._();
  factory _Site.fromJson(Map<String, dynamic> json) => _$SiteFromJson(json);

@override final  String key;
@override final  String name;
@override final  String api;
@override final  String url;
@override final  String spare;
@override final  int isUsing;
/// 普通分类。与 [catPrivate] 一并作为配置分类；CMS 两者都空时从 `?ac=list` 拉。
 final  List<Category> _catnml;
/// 普通分类。与 [catPrivate] 一并作为配置分类；CMS 两者都空时从 `?ac=list` 拉。
@override@JsonKey() List<Category> get catnml {
  if (_catnml is EqualUnmodifiableListView) return _catnml;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_catnml);
}

/// 私密分类（常与 [isPrivate] 站源一起用）。旧线路写在 `cato18`。
/// 与 [catnml] 同等对待：可单独配置，也可在 CMS 上省略改由接口拉取。
 final  List<Category> _catPrivate;
/// 私密分类（常与 [isPrivate] 站源一起用）。旧线路写在 `cato18`。
/// 与 [catnml] 同等对待：可单独配置，也可在 CMS 上省略改由接口拉取。
@override@JsonKey(readValue: _readCatPrivate) List<Category> get catPrivate {
  if (_catPrivate is EqualUnmodifiableListView) return _catPrivate;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_catPrivate);
}

@override final  String skipAd;
@override final  String playUrl;
@override@JsonKey(readValue: _readSpider) final  String spider;
/// 线路声明的私密站源：历史/收藏自动进入私密页，不影响站源可见性。
/// 旧线路用 `minion` 表示同一件事。
@override@JsonKey(name: 'private', readValue: _readPrivate) final  bool isPrivate;
/// 发布页地址（base64 或明文），域名失效时从这里找新域名。
@override@JsonKey() final  String portal;
/// 判断新域名可用的首页特征，字符串（逗号分隔）或数组。
 final  List<String> _portalProbe;
/// 判断新域名可用的首页特征，字符串（逗号分隔）或数组。
@override@JsonKey(readValue: _readProbe) List<String> get portalProbe {
  if (_portalProbe is EqualUnmodifiableListView) return _portalProbe;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_portalProbe);
}

/// 直连失败时允许经自建服务端转发；未声明时跟随 [isPrivate]。
@override@JsonKey(readValue: _readAllowProxy) final  bool allowProxy;
/// 封面按原始宽高比一行一张展示；未声明时跟随 [isPrivate]。
@override@JsonKey(readValue: _readWideCover) final  bool wideCover;
/// CMS 封面请求带上接口源站的 Referer（防盗链图床）；未声明时跟随 [isPrivate]。
@override@JsonKey(readValue: _readCoverReferer) final  bool coverReferer;
@override@JsonKey() final  bool isHomeSite;
@override@JsonKey() final  bool searchable;
/// 用户是否启用该站源（本地偏好，默认全部使用）
@override@JsonKey() final  bool enabled;
/// Css（Headless Web）抓取配置；spider=Css 时必填。旧线路写在 `xpath`。
@override@JsonKey(readValue: _readCss) final  CssConfig? css;

/// Create a copy of Site
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SiteCopyWith<_Site> get copyWith => __$SiteCopyWithImpl<_Site>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SiteToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Site&&(identical(other.key, key) || other.key == key)&&(identical(other.name, name) || other.name == name)&&(identical(other.api, api) || other.api == api)&&(identical(other.url, url) || other.url == url)&&(identical(other.spare, spare) || other.spare == spare)&&(identical(other.isUsing, isUsing) || other.isUsing == isUsing)&&const DeepCollectionEquality().equals(other._catnml, _catnml)&&const DeepCollectionEquality().equals(other._catPrivate, _catPrivate)&&(identical(other.skipAd, skipAd) || other.skipAd == skipAd)&&(identical(other.playUrl, playUrl) || other.playUrl == playUrl)&&(identical(other.spider, spider) || other.spider == spider)&&(identical(other.isPrivate, isPrivate) || other.isPrivate == isPrivate)&&(identical(other.portal, portal) || other.portal == portal)&&const DeepCollectionEquality().equals(other._portalProbe, _portalProbe)&&(identical(other.allowProxy, allowProxy) || other.allowProxy == allowProxy)&&(identical(other.wideCover, wideCover) || other.wideCover == wideCover)&&(identical(other.coverReferer, coverReferer) || other.coverReferer == coverReferer)&&(identical(other.isHomeSite, isHomeSite) || other.isHomeSite == isHomeSite)&&(identical(other.searchable, searchable) || other.searchable == searchable)&&(identical(other.enabled, enabled) || other.enabled == enabled)&&(identical(other.css, css) || other.css == css));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,key,name,api,url,spare,isUsing,const DeepCollectionEquality().hash(_catnml),const DeepCollectionEquality().hash(_catPrivate),skipAd,playUrl,spider,isPrivate,portal,const DeepCollectionEquality().hash(_portalProbe),allowProxy,wideCover,coverReferer,isHomeSite,searchable,enabled,css]);

@override
String toString() {
  return 'Site(key: $key, name: $name, api: $api, url: $url, spare: $spare, isUsing: $isUsing, catnml: $catnml, catPrivate: $catPrivate, skipAd: $skipAd, playUrl: $playUrl, spider: $spider, isPrivate: $isPrivate, portal: $portal, portalProbe: $portalProbe, allowProxy: $allowProxy, wideCover: $wideCover, coverReferer: $coverReferer, isHomeSite: $isHomeSite, searchable: $searchable, enabled: $enabled, css: $css)';
}


}

/// @nodoc
abstract mixin class _$SiteCopyWith<$Res> implements $SiteCopyWith<$Res> {
  factory _$SiteCopyWith(_Site value, $Res Function(_Site) _then) = __$SiteCopyWithImpl;
@override @useResult
$Res call({
 String key, String name, String api, String url, String spare, int isUsing, List<Category> catnml,@JsonKey(readValue: _readCatPrivate) List<Category> catPrivate, String skipAd, String playUrl,@JsonKey(readValue: _readSpider) String spider,@JsonKey(name: 'private', readValue: _readPrivate) bool isPrivate, String portal,@JsonKey(readValue: _readProbe) List<String> portalProbe,@JsonKey(readValue: _readAllowProxy) bool allowProxy,@JsonKey(readValue: _readWideCover) bool wideCover,@JsonKey(readValue: _readCoverReferer) bool coverReferer, bool isHomeSite, bool searchable, bool enabled,@JsonKey(readValue: _readCss) CssConfig? css
});


@override $CssConfigCopyWith<$Res>? get css;

}
/// @nodoc
class __$SiteCopyWithImpl<$Res>
    implements _$SiteCopyWith<$Res> {
  __$SiteCopyWithImpl(this._self, this._then);

  final _Site _self;
  final $Res Function(_Site) _then;

/// Create a copy of Site
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? key = null,Object? name = null,Object? api = null,Object? url = null,Object? spare = null,Object? isUsing = null,Object? catnml = null,Object? catPrivate = null,Object? skipAd = null,Object? playUrl = null,Object? spider = null,Object? isPrivate = null,Object? portal = null,Object? portalProbe = null,Object? allowProxy = null,Object? wideCover = null,Object? coverReferer = null,Object? isHomeSite = null,Object? searchable = null,Object? enabled = null,Object? css = freezed,}) {
  return _then(_Site(
key: null == key ? _self.key : key // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,api: null == api ? _self.api : api // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,spare: null == spare ? _self.spare : spare // ignore: cast_nullable_to_non_nullable
as String,isUsing: null == isUsing ? _self.isUsing : isUsing // ignore: cast_nullable_to_non_nullable
as int,catnml: null == catnml ? _self._catnml : catnml // ignore: cast_nullable_to_non_nullable
as List<Category>,catPrivate: null == catPrivate ? _self._catPrivate : catPrivate // ignore: cast_nullable_to_non_nullable
as List<Category>,skipAd: null == skipAd ? _self.skipAd : skipAd // ignore: cast_nullable_to_non_nullable
as String,playUrl: null == playUrl ? _self.playUrl : playUrl // ignore: cast_nullable_to_non_nullable
as String,spider: null == spider ? _self.spider : spider // ignore: cast_nullable_to_non_nullable
as String,isPrivate: null == isPrivate ? _self.isPrivate : isPrivate // ignore: cast_nullable_to_non_nullable
as bool,portal: null == portal ? _self.portal : portal // ignore: cast_nullable_to_non_nullable
as String,portalProbe: null == portalProbe ? _self._portalProbe : portalProbe // ignore: cast_nullable_to_non_nullable
as List<String>,allowProxy: null == allowProxy ? _self.allowProxy : allowProxy // ignore: cast_nullable_to_non_nullable
as bool,wideCover: null == wideCover ? _self.wideCover : wideCover // ignore: cast_nullable_to_non_nullable
as bool,coverReferer: null == coverReferer ? _self.coverReferer : coverReferer // ignore: cast_nullable_to_non_nullable
as bool,isHomeSite: null == isHomeSite ? _self.isHomeSite : isHomeSite // ignore: cast_nullable_to_non_nullable
as bool,searchable: null == searchable ? _self.searchable : searchable // ignore: cast_nullable_to_non_nullable
as bool,enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,css: freezed == css ? _self.css : css // ignore: cast_nullable_to_non_nullable
as CssConfig?,
  ));
}

/// Create a copy of Site
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CssConfigCopyWith<$Res>? get css {
    if (_self.css == null) {
    return null;
  }

  return $CssConfigCopyWith<$Res>(_self.css!, (value) {
    return _then(_self.copyWith(css: value));
  });
}
}


/// @nodoc
mixin _$Sites {

 List<Site> get sites;
/// Create a copy of Sites
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SitesCopyWith<Sites> get copyWith => _$SitesCopyWithImpl<Sites>(this as Sites, _$identity);

  /// Serializes this Sites to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Sites&&const DeepCollectionEquality().equals(other.sites, sites));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(sites));

@override
String toString() {
  return 'Sites(sites: $sites)';
}


}

/// @nodoc
abstract mixin class $SitesCopyWith<$Res>  {
  factory $SitesCopyWith(Sites value, $Res Function(Sites) _then) = _$SitesCopyWithImpl;
@useResult
$Res call({
 List<Site> sites
});




}
/// @nodoc
class _$SitesCopyWithImpl<$Res>
    implements $SitesCopyWith<$Res> {
  _$SitesCopyWithImpl(this._self, this._then);

  final Sites _self;
  final $Res Function(Sites) _then;

/// Create a copy of Sites
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sites = null,}) {
  return _then(_self.copyWith(
sites: null == sites ? _self.sites : sites // ignore: cast_nullable_to_non_nullable
as List<Site>,
  ));
}

}


/// Adds pattern-matching-related methods to [Sites].
extension SitesPatterns on Sites {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Sites value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Sites() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Sites value)  $default,){
final _that = this;
switch (_that) {
case _Sites():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Sites value)?  $default,){
final _that = this;
switch (_that) {
case _Sites() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<Site> sites)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Sites() when $default != null:
return $default(_that.sites);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<Site> sites)  $default,) {final _that = this;
switch (_that) {
case _Sites():
return $default(_that.sites);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<Site> sites)?  $default,) {final _that = this;
switch (_that) {
case _Sites() when $default != null:
return $default(_that.sites);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Sites implements Sites {
  const _Sites({final  List<Site> sites = const []}): _sites = sites;
  factory _Sites.fromJson(Map<String, dynamic> json) => _$SitesFromJson(json);

 final  List<Site> _sites;
@override@JsonKey() List<Site> get sites {
  if (_sites is EqualUnmodifiableListView) return _sites;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sites);
}


/// Create a copy of Sites
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SitesCopyWith<_Sites> get copyWith => __$SitesCopyWithImpl<_Sites>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SitesToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Sites&&const DeepCollectionEquality().equals(other._sites, _sites));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_sites));

@override
String toString() {
  return 'Sites(sites: $sites)';
}


}

/// @nodoc
abstract mixin class _$SitesCopyWith<$Res> implements $SitesCopyWith<$Res> {
  factory _$SitesCopyWith(_Sites value, $Res Function(_Sites) _then) = __$SitesCopyWithImpl;
@override @useResult
$Res call({
 List<Site> sites
});




}
/// @nodoc
class __$SitesCopyWithImpl<$Res>
    implements _$SitesCopyWith<$Res> {
  __$SitesCopyWithImpl(this._self, this._then);

  final _Sites _self;
  final $Res Function(_Sites) _then;

/// Create a copy of Sites
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sites = null,}) {
  return _then(_Sites(
sites: null == sites ? _self._sites : sites // ignore: cast_nullable_to_non_nullable
as List<Site>,
  ));
}


}

// dart format on
