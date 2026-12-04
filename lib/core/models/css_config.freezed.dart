// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'css_config.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PlaylistConfig {

 PlaylistMode get mode;/// panel / ul 选择器
 String get panel;/// 集数链接（相对 panel）
 String get link;/// panelsWithHeading：标题节点
 String? get heading;/// tabsWithPanels：tab 选择器
 String? get tab;/// tab 上取线路名的属性。`text` 表示用文本。默认 alt
 String? get tabNameAttr;/// 相对 tab 的线路名节点，优先于 [tabNameAttr]
 String? get tabNameSelector;/// tab 上指向 panel id 的属性，例如 data-target
 String? get tabTargetAttr;
/// Create a copy of PlaylistConfig
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlaylistConfigCopyWith<PlaylistConfig> get copyWith => _$PlaylistConfigCopyWithImpl<PlaylistConfig>(this as PlaylistConfig, _$identity);

  /// Serializes this PlaylistConfig to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlaylistConfig&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.panel, panel) || other.panel == panel)&&(identical(other.link, link) || other.link == link)&&(identical(other.heading, heading) || other.heading == heading)&&(identical(other.tab, tab) || other.tab == tab)&&(identical(other.tabNameAttr, tabNameAttr) || other.tabNameAttr == tabNameAttr)&&(identical(other.tabNameSelector, tabNameSelector) || other.tabNameSelector == tabNameSelector)&&(identical(other.tabTargetAttr, tabTargetAttr) || other.tabTargetAttr == tabTargetAttr));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,mode,panel,link,heading,tab,tabNameAttr,tabNameSelector,tabTargetAttr);

@override
String toString() {
  return 'PlaylistConfig(mode: $mode, panel: $panel, link: $link, heading: $heading, tab: $tab, tabNameAttr: $tabNameAttr, tabNameSelector: $tabNameSelector, tabTargetAttr: $tabTargetAttr)';
}


}

/// @nodoc
abstract mixin class $PlaylistConfigCopyWith<$Res>  {
  factory $PlaylistConfigCopyWith(PlaylistConfig value, $Res Function(PlaylistConfig) _then) = _$PlaylistConfigCopyWithImpl;
@useResult
$Res call({
 PlaylistMode mode, String panel, String link, String? heading, String? tab, String? tabNameAttr, String? tabNameSelector, String? tabTargetAttr
});




}
/// @nodoc
class _$PlaylistConfigCopyWithImpl<$Res>
    implements $PlaylistConfigCopyWith<$Res> {
  _$PlaylistConfigCopyWithImpl(this._self, this._then);

  final PlaylistConfig _self;
  final $Res Function(PlaylistConfig) _then;

/// Create a copy of PlaylistConfig
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mode = null,Object? panel = null,Object? link = null,Object? heading = freezed,Object? tab = freezed,Object? tabNameAttr = freezed,Object? tabNameSelector = freezed,Object? tabTargetAttr = freezed,}) {
  return _then(_self.copyWith(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as PlaylistMode,panel: null == panel ? _self.panel : panel // ignore: cast_nullable_to_non_nullable
as String,link: null == link ? _self.link : link // ignore: cast_nullable_to_non_nullable
as String,heading: freezed == heading ? _self.heading : heading // ignore: cast_nullable_to_non_nullable
as String?,tab: freezed == tab ? _self.tab : tab // ignore: cast_nullable_to_non_nullable
as String?,tabNameAttr: freezed == tabNameAttr ? _self.tabNameAttr : tabNameAttr // ignore: cast_nullable_to_non_nullable
as String?,tabNameSelector: freezed == tabNameSelector ? _self.tabNameSelector : tabNameSelector // ignore: cast_nullable_to_non_nullable
as String?,tabTargetAttr: freezed == tabTargetAttr ? _self.tabTargetAttr : tabTargetAttr // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PlaylistConfig].
extension PlaylistConfigPatterns on PlaylistConfig {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlaylistConfig value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlaylistConfig() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlaylistConfig value)  $default,){
final _that = this;
switch (_that) {
case _PlaylistConfig():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlaylistConfig value)?  $default,){
final _that = this;
switch (_that) {
case _PlaylistConfig() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( PlaylistMode mode,  String panel,  String link,  String? heading,  String? tab,  String? tabNameAttr,  String? tabNameSelector,  String? tabTargetAttr)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlaylistConfig() when $default != null:
return $default(_that.mode,_that.panel,_that.link,_that.heading,_that.tab,_that.tabNameAttr,_that.tabNameSelector,_that.tabTargetAttr);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( PlaylistMode mode,  String panel,  String link,  String? heading,  String? tab,  String? tabNameAttr,  String? tabNameSelector,  String? tabTargetAttr)  $default,) {final _that = this;
switch (_that) {
case _PlaylistConfig():
return $default(_that.mode,_that.panel,_that.link,_that.heading,_that.tab,_that.tabNameAttr,_that.tabNameSelector,_that.tabTargetAttr);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( PlaylistMode mode,  String panel,  String link,  String? heading,  String? tab,  String? tabNameAttr,  String? tabNameSelector,  String? tabTargetAttr)?  $default,) {final _that = this;
switch (_that) {
case _PlaylistConfig() when $default != null:
return $default(_that.mode,_that.panel,_that.link,_that.heading,_that.tab,_that.tabNameAttr,_that.tabNameSelector,_that.tabTargetAttr);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PlaylistConfig implements PlaylistConfig {
  const _PlaylistConfig({required this.mode, required this.panel, required this.link, this.heading, this.tab, this.tabNameAttr = 'alt', this.tabNameSelector, this.tabTargetAttr});
  factory _PlaylistConfig.fromJson(Map<String, dynamic> json) => _$PlaylistConfigFromJson(json);

@override final  PlaylistMode mode;
/// panel / ul 选择器
@override final  String panel;
/// 集数链接（相对 panel）
@override final  String link;
/// panelsWithHeading：标题节点
@override final  String? heading;
/// tabsWithPanels：tab 选择器
@override final  String? tab;
/// tab 上取线路名的属性。`text` 表示用文本。默认 alt
@override@JsonKey() final  String? tabNameAttr;
/// 相对 tab 的线路名节点，优先于 [tabNameAttr]
@override final  String? tabNameSelector;
/// tab 上指向 panel id 的属性，例如 data-target
@override final  String? tabTargetAttr;

/// Create a copy of PlaylistConfig
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlaylistConfigCopyWith<_PlaylistConfig> get copyWith => __$PlaylistConfigCopyWithImpl<_PlaylistConfig>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PlaylistConfigToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlaylistConfig&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.panel, panel) || other.panel == panel)&&(identical(other.link, link) || other.link == link)&&(identical(other.heading, heading) || other.heading == heading)&&(identical(other.tab, tab) || other.tab == tab)&&(identical(other.tabNameAttr, tabNameAttr) || other.tabNameAttr == tabNameAttr)&&(identical(other.tabNameSelector, tabNameSelector) || other.tabNameSelector == tabNameSelector)&&(identical(other.tabTargetAttr, tabTargetAttr) || other.tabTargetAttr == tabTargetAttr));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,mode,panel,link,heading,tab,tabNameAttr,tabNameSelector,tabTargetAttr);

@override
String toString() {
  return 'PlaylistConfig(mode: $mode, panel: $panel, link: $link, heading: $heading, tab: $tab, tabNameAttr: $tabNameAttr, tabNameSelector: $tabNameSelector, tabTargetAttr: $tabTargetAttr)';
}


}

/// @nodoc
abstract mixin class _$PlaylistConfigCopyWith<$Res> implements $PlaylistConfigCopyWith<$Res> {
  factory _$PlaylistConfigCopyWith(_PlaylistConfig value, $Res Function(_PlaylistConfig) _then) = __$PlaylistConfigCopyWithImpl;
@override @useResult
$Res call({
 PlaylistMode mode, String panel, String link, String? heading, String? tab, String? tabNameAttr, String? tabNameSelector, String? tabTargetAttr
});




}
/// @nodoc
class __$PlaylistConfigCopyWithImpl<$Res>
    implements _$PlaylistConfigCopyWith<$Res> {
  __$PlaylistConfigCopyWithImpl(this._self, this._then);

  final _PlaylistConfig _self;
  final $Res Function(_PlaylistConfig) _then;

/// Create a copy of PlaylistConfig
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mode = null,Object? panel = null,Object? link = null,Object? heading = freezed,Object? tab = freezed,Object? tabNameAttr = freezed,Object? tabNameSelector = freezed,Object? tabTargetAttr = freezed,}) {
  return _then(_PlaylistConfig(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as PlaylistMode,panel: null == panel ? _self.panel : panel // ignore: cast_nullable_to_non_nullable
as String,link: null == link ? _self.link : link // ignore: cast_nullable_to_non_nullable
as String,heading: freezed == heading ? _self.heading : heading // ignore: cast_nullable_to_non_nullable
as String?,tab: freezed == tab ? _self.tab : tab // ignore: cast_nullable_to_non_nullable
as String?,tabNameAttr: freezed == tabNameAttr ? _self.tabNameAttr : tabNameAttr // ignore: cast_nullable_to_non_nullable
as String?,tabNameSelector: freezed == tabNameSelector ? _self.tabNameSelector : tabNameSelector // ignore: cast_nullable_to_non_nullable
as String?,tabTargetAttr: freezed == tabTargetAttr ? _self.tabTargetAttr : tabTargetAttr // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$SearchApiConfig {

/// 接口地址：`{base}` `{wd}` `{page}`
 String get url;/// `GET` 或 `POST`
 String get method;/// 请求体编码：`multipart`、`form`（x-www-form-urlencoded）或 `json`
 String get bodyType;/// 请求体字段，值里可用 `{wd}` `{page}`
 Map<String, String>? get body;/// 额外请求头，值里可用 `{base}`
 Map<String, String>? get headers;/// 结果数组路径
 String get list; String get id; String get title; String? get pic; String? get year; String? get content;/// 总页数路径；没有时只取第一页
 String? get totalPages;/// 详情页地址：`{base}` `{id}`
 String get detailUrl;
/// Create a copy of SearchApiConfig
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SearchApiConfigCopyWith<SearchApiConfig> get copyWith => _$SearchApiConfigCopyWithImpl<SearchApiConfig>(this as SearchApiConfig, _$identity);

  /// Serializes this SearchApiConfig to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SearchApiConfig&&(identical(other.url, url) || other.url == url)&&(identical(other.method, method) || other.method == method)&&(identical(other.bodyType, bodyType) || other.bodyType == bodyType)&&const DeepCollectionEquality().equals(other.body, body)&&const DeepCollectionEquality().equals(other.headers, headers)&&(identical(other.list, list) || other.list == list)&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.pic, pic) || other.pic == pic)&&(identical(other.year, year) || other.year == year)&&(identical(other.content, content) || other.content == content)&&(identical(other.totalPages, totalPages) || other.totalPages == totalPages)&&(identical(other.detailUrl, detailUrl) || other.detailUrl == detailUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,url,method,bodyType,const DeepCollectionEquality().hash(body),const DeepCollectionEquality().hash(headers),list,id,title,pic,year,content,totalPages,detailUrl);

@override
String toString() {
  return 'SearchApiConfig(url: $url, method: $method, bodyType: $bodyType, body: $body, headers: $headers, list: $list, id: $id, title: $title, pic: $pic, year: $year, content: $content, totalPages: $totalPages, detailUrl: $detailUrl)';
}


}

/// @nodoc
abstract mixin class $SearchApiConfigCopyWith<$Res>  {
  factory $SearchApiConfigCopyWith(SearchApiConfig value, $Res Function(SearchApiConfig) _then) = _$SearchApiConfigCopyWithImpl;
@useResult
$Res call({
 String url, String method, String bodyType, Map<String, String>? body, Map<String, String>? headers, String list, String id, String title, String? pic, String? year, String? content, String? totalPages, String detailUrl
});




}
/// @nodoc
class _$SearchApiConfigCopyWithImpl<$Res>
    implements $SearchApiConfigCopyWith<$Res> {
  _$SearchApiConfigCopyWithImpl(this._self, this._then);

  final SearchApiConfig _self;
  final $Res Function(SearchApiConfig) _then;

/// Create a copy of SearchApiConfig
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? url = null,Object? method = null,Object? bodyType = null,Object? body = freezed,Object? headers = freezed,Object? list = null,Object? id = null,Object? title = null,Object? pic = freezed,Object? year = freezed,Object? content = freezed,Object? totalPages = freezed,Object? detailUrl = null,}) {
  return _then(_self.copyWith(
url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String,bodyType: null == bodyType ? _self.bodyType : bodyType // ignore: cast_nullable_to_non_nullable
as String,body: freezed == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as Map<String, String>?,headers: freezed == headers ? _self.headers : headers // ignore: cast_nullable_to_non_nullable
as Map<String, String>?,list: null == list ? _self.list : list // ignore: cast_nullable_to_non_nullable
as String,id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,pic: freezed == pic ? _self.pic : pic // ignore: cast_nullable_to_non_nullable
as String?,year: freezed == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as String?,content: freezed == content ? _self.content : content // ignore: cast_nullable_to_non_nullable
as String?,totalPages: freezed == totalPages ? _self.totalPages : totalPages // ignore: cast_nullable_to_non_nullable
as String?,detailUrl: null == detailUrl ? _self.detailUrl : detailUrl // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SearchApiConfig].
extension SearchApiConfigPatterns on SearchApiConfig {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SearchApiConfig value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SearchApiConfig() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SearchApiConfig value)  $default,){
final _that = this;
switch (_that) {
case _SearchApiConfig():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SearchApiConfig value)?  $default,){
final _that = this;
switch (_that) {
case _SearchApiConfig() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String url,  String method,  String bodyType,  Map<String, String>? body,  Map<String, String>? headers,  String list,  String id,  String title,  String? pic,  String? year,  String? content,  String? totalPages,  String detailUrl)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SearchApiConfig() when $default != null:
return $default(_that.url,_that.method,_that.bodyType,_that.body,_that.headers,_that.list,_that.id,_that.title,_that.pic,_that.year,_that.content,_that.totalPages,_that.detailUrl);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String url,  String method,  String bodyType,  Map<String, String>? body,  Map<String, String>? headers,  String list,  String id,  String title,  String? pic,  String? year,  String? content,  String? totalPages,  String detailUrl)  $default,) {final _that = this;
switch (_that) {
case _SearchApiConfig():
return $default(_that.url,_that.method,_that.bodyType,_that.body,_that.headers,_that.list,_that.id,_that.title,_that.pic,_that.year,_that.content,_that.totalPages,_that.detailUrl);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String url,  String method,  String bodyType,  Map<String, String>? body,  Map<String, String>? headers,  String list,  String id,  String title,  String? pic,  String? year,  String? content,  String? totalPages,  String detailUrl)?  $default,) {final _that = this;
switch (_that) {
case _SearchApiConfig() when $default != null:
return $default(_that.url,_that.method,_that.bodyType,_that.body,_that.headers,_that.list,_that.id,_that.title,_that.pic,_that.year,_that.content,_that.totalPages,_that.detailUrl);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SearchApiConfig implements SearchApiConfig {
  const _SearchApiConfig({required this.url, this.method = 'POST', this.bodyType = 'form', final  Map<String, String>? body, final  Map<String, String>? headers, required this.list, this.id = 'id', this.title = 'title', this.pic, this.year, this.content, this.totalPages, required this.detailUrl}): _body = body,_headers = headers;
  factory _SearchApiConfig.fromJson(Map<String, dynamic> json) => _$SearchApiConfigFromJson(json);

/// 接口地址：`{base}` `{wd}` `{page}`
@override final  String url;
/// `GET` 或 `POST`
@override@JsonKey() final  String method;
/// 请求体编码：`multipart`、`form`（x-www-form-urlencoded）或 `json`
@override@JsonKey() final  String bodyType;
/// 请求体字段，值里可用 `{wd}` `{page}`
 final  Map<String, String>? _body;
/// 请求体字段，值里可用 `{wd}` `{page}`
@override Map<String, String>? get body {
  final value = _body;
  if (value == null) return null;
  if (_body is EqualUnmodifiableMapView) return _body;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

/// 额外请求头，值里可用 `{base}`
 final  Map<String, String>? _headers;
/// 额外请求头，值里可用 `{base}`
@override Map<String, String>? get headers {
  final value = _headers;
  if (value == null) return null;
  if (_headers is EqualUnmodifiableMapView) return _headers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

/// 结果数组路径
@override final  String list;
@override@JsonKey() final  String id;
@override@JsonKey() final  String title;
@override final  String? pic;
@override final  String? year;
@override final  String? content;
/// 总页数路径；没有时只取第一页
@override final  String? totalPages;
/// 详情页地址：`{base}` `{id}`
@override final  String detailUrl;

/// Create a copy of SearchApiConfig
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SearchApiConfigCopyWith<_SearchApiConfig> get copyWith => __$SearchApiConfigCopyWithImpl<_SearchApiConfig>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SearchApiConfigToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SearchApiConfig&&(identical(other.url, url) || other.url == url)&&(identical(other.method, method) || other.method == method)&&(identical(other.bodyType, bodyType) || other.bodyType == bodyType)&&const DeepCollectionEquality().equals(other._body, _body)&&const DeepCollectionEquality().equals(other._headers, _headers)&&(identical(other.list, list) || other.list == list)&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.pic, pic) || other.pic == pic)&&(identical(other.year, year) || other.year == year)&&(identical(other.content, content) || other.content == content)&&(identical(other.totalPages, totalPages) || other.totalPages == totalPages)&&(identical(other.detailUrl, detailUrl) || other.detailUrl == detailUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,url,method,bodyType,const DeepCollectionEquality().hash(_body),const DeepCollectionEquality().hash(_headers),list,id,title,pic,year,content,totalPages,detailUrl);

@override
String toString() {
  return 'SearchApiConfig(url: $url, method: $method, bodyType: $bodyType, body: $body, headers: $headers, list: $list, id: $id, title: $title, pic: $pic, year: $year, content: $content, totalPages: $totalPages, detailUrl: $detailUrl)';
}


}

/// @nodoc
abstract mixin class _$SearchApiConfigCopyWith<$Res> implements $SearchApiConfigCopyWith<$Res> {
  factory _$SearchApiConfigCopyWith(_SearchApiConfig value, $Res Function(_SearchApiConfig) _then) = __$SearchApiConfigCopyWithImpl;
@override @useResult
$Res call({
 String url, String method, String bodyType, Map<String, String>? body, Map<String, String>? headers, String list, String id, String title, String? pic, String? year, String? content, String? totalPages, String detailUrl
});




}
/// @nodoc
class __$SearchApiConfigCopyWithImpl<$Res>
    implements _$SearchApiConfigCopyWith<$Res> {
  __$SearchApiConfigCopyWithImpl(this._self, this._then);

  final _SearchApiConfig _self;
  final $Res Function(_SearchApiConfig) _then;

/// Create a copy of SearchApiConfig
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? url = null,Object? method = null,Object? bodyType = null,Object? body = freezed,Object? headers = freezed,Object? list = null,Object? id = null,Object? title = null,Object? pic = freezed,Object? year = freezed,Object? content = freezed,Object? totalPages = freezed,Object? detailUrl = null,}) {
  return _then(_SearchApiConfig(
url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String,bodyType: null == bodyType ? _self.bodyType : bodyType // ignore: cast_nullable_to_non_nullable
as String,body: freezed == body ? _self._body : body // ignore: cast_nullable_to_non_nullable
as Map<String, String>?,headers: freezed == headers ? _self._headers : headers // ignore: cast_nullable_to_non_nullable
as Map<String, String>?,list: null == list ? _self.list : list // ignore: cast_nullable_to_non_nullable
as String,id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,pic: freezed == pic ? _self.pic : pic // ignore: cast_nullable_to_non_nullable
as String?,year: freezed == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as String?,content: freezed == content ? _self.content : content // ignore: cast_nullable_to_non_nullable
as String?,totalPages: freezed == totalPages ? _self.totalPages : totalPages // ignore: cast_nullable_to_non_nullable
as String?,detailUrl: null == detailUrl ? _self.detailUrl : detailUrl // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$CssConfig {

/// 分类页 URL：`{base}` `{id}` `{page}` `{-page}` `{/page}`
 String get categoryUrl;/// 第 1 页。空则用 [categoryUrl]。`{-page}`、`{/page}` 在第 1 页为空。
 String? get categoryFirstUrl;/// 分类 id 为 `/` 时的首页：`{base}`
 String? get homeUrl;/// 搜索首页：`{base}` `{wd}`
 String get searchUrl;/// 搜索分页（numberedPages）：`{base}` `{wd}` `{page}`
 String? get searchPageUrl;/// 分类列表项
 String get listItem;/// 搜索列表项；空则用 listItem
 String? get searchListItem;/// 相对列表项的封面节点。可以是 `a`，也可以和列表项是同一个节点。
 String get thumb;/// 链接节点。空则用 [thumb]。支持列表项自身、子孙或最近的祖先。
 String? get link;/// 标题节点（相对列表项），取文本。空则用链接的 title，再退到 img alt。
 String? get titleSelector;/// 封面节点（相对列表项）。空则从链接上读。
 String? get picSelector;/// 封面属性。空则依次尝试 data-original、data-src、z-image-loader-url、x-image-loader-url、src。
/// 写成 `/正则/` 时按属性名匹配，例如 `/^\w+-image-loader-url$/`。
 String? get picAttr;/// 封面是 AES-CBC（无填充）加密的图片，需配合 [picDecryptKey] / [picDecryptIv]。
 bool get picDecrypt;/// AES key（16/24/32 字节 UTF-8 文本）
 String? get picDecryptKey;/// AES iv（16 字节 UTF-8 文本）
 String? get picDecryptIv;/// 相对列表项的日期 / 年份节点，取文本写入 vodYear。
 String? get yearSelector;/// 列表与搜索结果缺省的展示字段：typeName、vodArea、vodLang、vodScore、vodVendor、vodYear。
 Map<String, String>? get videoDefaults;/// 卡片上的稳定键。没有 href 时写成点击播放地址。
 String? get keyAttr; String? get rating; bool get ratingFromThumb; String? get status;/// 详情页就绪
 String get detailReady; PlaylistConfig get playlist; String get playIframe;/// 播放地址里要额外认的片段，例如 `/media/`。`.m3u8` 始终会认。
 String? get mediaHint;/// 详情页没有播放器时（合集 / 汇总页），跟进这些链接，把各页的播放器合并成一个播放列表。
/// 只跟同域链接。
 String? get detailFollowLinks;/// 链接文本包含该词的优先跟进；有命中时忽略其它链接。
 String? get detailFollowPrefer;/// 链接文本包含该词的跳过。
 String? get detailFollowSkip;/// 直链 Referer，按 CDN 主机名匹配。键是主机片段，`*` 表示其余地址。
/// 值可以是完整 URL，或 `{origin}` / `{page}` / `{base}`。`-` 表示不发送。
/// 未命中时用播放页域名。
 Map<String, String>? get playReferer;/// `clickCard`：列表没有详情链接，打开首页后按分类按钮和卡片播放。
 String get playAction;/// 分类按钮。`{id}` 会换成分类 id。id 为 `/` 或 `all` 时不点。
 String? get categoryButton;/// 翻页按钮，文本等于页码。
 String? get pageButton;/// 相对卡片，要点击才会打开详情的节点。
 String? get openTarget;/// 详情里的播放按钮。
 String? get playButton;/// clickCard 站内搜索：输入框选择器，例如 `#searchInput`。
 String? get searchInput;/// clickCard 站内搜索：提交按钮，例如 `#searchSubmitBtn`。
 String? get searchSubmit; SearchPaginationMode get searchPagination; String? get searchPageLinks;/// 末页节点。有 href 时从地址里取页码；文本是 `1/9` 时取斜杠后面的总页数。
 String? get searchLastPageLink; int get searchMaxPages;/// 设置后搜索走 JSON 接口，忽略 searchUrl 等页面搜索配置。
 SearchApiConfig? get searchApi;/// 详情页简介 / 演职员 / 年份 / 站点评分。分组 JSON 的 `detail` 会填到这里。
 PageMetaConfig? get meta;
/// Create a copy of CssConfig
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CssConfigCopyWith<CssConfig> get copyWith => _$CssConfigCopyWithImpl<CssConfig>(this as CssConfig, _$identity);

  /// Serializes this CssConfig to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CssConfig&&(identical(other.categoryUrl, categoryUrl) || other.categoryUrl == categoryUrl)&&(identical(other.categoryFirstUrl, categoryFirstUrl) || other.categoryFirstUrl == categoryFirstUrl)&&(identical(other.homeUrl, homeUrl) || other.homeUrl == homeUrl)&&(identical(other.searchUrl, searchUrl) || other.searchUrl == searchUrl)&&(identical(other.searchPageUrl, searchPageUrl) || other.searchPageUrl == searchPageUrl)&&(identical(other.listItem, listItem) || other.listItem == listItem)&&(identical(other.searchListItem, searchListItem) || other.searchListItem == searchListItem)&&(identical(other.thumb, thumb) || other.thumb == thumb)&&(identical(other.link, link) || other.link == link)&&(identical(other.titleSelector, titleSelector) || other.titleSelector == titleSelector)&&(identical(other.picSelector, picSelector) || other.picSelector == picSelector)&&(identical(other.picAttr, picAttr) || other.picAttr == picAttr)&&(identical(other.picDecrypt, picDecrypt) || other.picDecrypt == picDecrypt)&&(identical(other.picDecryptKey, picDecryptKey) || other.picDecryptKey == picDecryptKey)&&(identical(other.picDecryptIv, picDecryptIv) || other.picDecryptIv == picDecryptIv)&&(identical(other.yearSelector, yearSelector) || other.yearSelector == yearSelector)&&const DeepCollectionEquality().equals(other.videoDefaults, videoDefaults)&&(identical(other.keyAttr, keyAttr) || other.keyAttr == keyAttr)&&(identical(other.rating, rating) || other.rating == rating)&&(identical(other.ratingFromThumb, ratingFromThumb) || other.ratingFromThumb == ratingFromThumb)&&(identical(other.status, status) || other.status == status)&&(identical(other.detailReady, detailReady) || other.detailReady == detailReady)&&(identical(other.playlist, playlist) || other.playlist == playlist)&&(identical(other.playIframe, playIframe) || other.playIframe == playIframe)&&(identical(other.mediaHint, mediaHint) || other.mediaHint == mediaHint)&&(identical(other.detailFollowLinks, detailFollowLinks) || other.detailFollowLinks == detailFollowLinks)&&(identical(other.detailFollowPrefer, detailFollowPrefer) || other.detailFollowPrefer == detailFollowPrefer)&&(identical(other.detailFollowSkip, detailFollowSkip) || other.detailFollowSkip == detailFollowSkip)&&const DeepCollectionEquality().equals(other.playReferer, playReferer)&&(identical(other.playAction, playAction) || other.playAction == playAction)&&(identical(other.categoryButton, categoryButton) || other.categoryButton == categoryButton)&&(identical(other.pageButton, pageButton) || other.pageButton == pageButton)&&(identical(other.openTarget, openTarget) || other.openTarget == openTarget)&&(identical(other.playButton, playButton) || other.playButton == playButton)&&(identical(other.searchInput, searchInput) || other.searchInput == searchInput)&&(identical(other.searchSubmit, searchSubmit) || other.searchSubmit == searchSubmit)&&(identical(other.searchPagination, searchPagination) || other.searchPagination == searchPagination)&&(identical(other.searchPageLinks, searchPageLinks) || other.searchPageLinks == searchPageLinks)&&(identical(other.searchLastPageLink, searchLastPageLink) || other.searchLastPageLink == searchLastPageLink)&&(identical(other.searchMaxPages, searchMaxPages) || other.searchMaxPages == searchMaxPages)&&(identical(other.searchApi, searchApi) || other.searchApi == searchApi)&&(identical(other.meta, meta) || other.meta == meta));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,categoryUrl,categoryFirstUrl,homeUrl,searchUrl,searchPageUrl,listItem,searchListItem,thumb,link,titleSelector,picSelector,picAttr,picDecrypt,picDecryptKey,picDecryptIv,yearSelector,const DeepCollectionEquality().hash(videoDefaults),keyAttr,rating,ratingFromThumb,status,detailReady,playlist,playIframe,mediaHint,detailFollowLinks,detailFollowPrefer,detailFollowSkip,const DeepCollectionEquality().hash(playReferer),playAction,categoryButton,pageButton,openTarget,playButton,searchInput,searchSubmit,searchPagination,searchPageLinks,searchLastPageLink,searchMaxPages,searchApi,meta]);

@override
String toString() {
  return 'CssConfig(categoryUrl: $categoryUrl, categoryFirstUrl: $categoryFirstUrl, homeUrl: $homeUrl, searchUrl: $searchUrl, searchPageUrl: $searchPageUrl, listItem: $listItem, searchListItem: $searchListItem, thumb: $thumb, link: $link, titleSelector: $titleSelector, picSelector: $picSelector, picAttr: $picAttr, picDecrypt: $picDecrypt, picDecryptKey: $picDecryptKey, picDecryptIv: $picDecryptIv, yearSelector: $yearSelector, videoDefaults: $videoDefaults, keyAttr: $keyAttr, rating: $rating, ratingFromThumb: $ratingFromThumb, status: $status, detailReady: $detailReady, playlist: $playlist, playIframe: $playIframe, mediaHint: $mediaHint, detailFollowLinks: $detailFollowLinks, detailFollowPrefer: $detailFollowPrefer, detailFollowSkip: $detailFollowSkip, playReferer: $playReferer, playAction: $playAction, categoryButton: $categoryButton, pageButton: $pageButton, openTarget: $openTarget, playButton: $playButton, searchInput: $searchInput, searchSubmit: $searchSubmit, searchPagination: $searchPagination, searchPageLinks: $searchPageLinks, searchLastPageLink: $searchLastPageLink, searchMaxPages: $searchMaxPages, searchApi: $searchApi, meta: $meta)';
}


}

/// @nodoc
abstract mixin class $CssConfigCopyWith<$Res>  {
  factory $CssConfigCopyWith(CssConfig value, $Res Function(CssConfig) _then) = _$CssConfigCopyWithImpl;
@useResult
$Res call({
 String categoryUrl, String? categoryFirstUrl, String? homeUrl, String searchUrl, String? searchPageUrl, String listItem, String? searchListItem, String thumb, String? link, String? titleSelector, String? picSelector, String? picAttr, bool picDecrypt, String? picDecryptKey, String? picDecryptIv, String? yearSelector, Map<String, String>? videoDefaults, String? keyAttr, String? rating, bool ratingFromThumb, String? status, String detailReady, PlaylistConfig playlist, String playIframe, String? mediaHint, String? detailFollowLinks, String? detailFollowPrefer, String? detailFollowSkip, Map<String, String>? playReferer, String playAction, String? categoryButton, String? pageButton, String? openTarget, String? playButton, String? searchInput, String? searchSubmit, SearchPaginationMode searchPagination, String? searchPageLinks, String? searchLastPageLink, int searchMaxPages, SearchApiConfig? searchApi, PageMetaConfig? meta
});


$PlaylistConfigCopyWith<$Res> get playlist;$SearchApiConfigCopyWith<$Res>? get searchApi;

}
/// @nodoc
class _$CssConfigCopyWithImpl<$Res>
    implements $CssConfigCopyWith<$Res> {
  _$CssConfigCopyWithImpl(this._self, this._then);

  final CssConfig _self;
  final $Res Function(CssConfig) _then;

/// Create a copy of CssConfig
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? categoryUrl = null,Object? categoryFirstUrl = freezed,Object? homeUrl = freezed,Object? searchUrl = null,Object? searchPageUrl = freezed,Object? listItem = null,Object? searchListItem = freezed,Object? thumb = null,Object? link = freezed,Object? titleSelector = freezed,Object? picSelector = freezed,Object? picAttr = freezed,Object? picDecrypt = null,Object? picDecryptKey = freezed,Object? picDecryptIv = freezed,Object? yearSelector = freezed,Object? videoDefaults = freezed,Object? keyAttr = freezed,Object? rating = freezed,Object? ratingFromThumb = null,Object? status = freezed,Object? detailReady = null,Object? playlist = null,Object? playIframe = null,Object? mediaHint = freezed,Object? detailFollowLinks = freezed,Object? detailFollowPrefer = freezed,Object? detailFollowSkip = freezed,Object? playReferer = freezed,Object? playAction = null,Object? categoryButton = freezed,Object? pageButton = freezed,Object? openTarget = freezed,Object? playButton = freezed,Object? searchInput = freezed,Object? searchSubmit = freezed,Object? searchPagination = null,Object? searchPageLinks = freezed,Object? searchLastPageLink = freezed,Object? searchMaxPages = null,Object? searchApi = freezed,Object? meta = freezed,}) {
  return _then(_self.copyWith(
categoryUrl: null == categoryUrl ? _self.categoryUrl : categoryUrl // ignore: cast_nullable_to_non_nullable
as String,categoryFirstUrl: freezed == categoryFirstUrl ? _self.categoryFirstUrl : categoryFirstUrl // ignore: cast_nullable_to_non_nullable
as String?,homeUrl: freezed == homeUrl ? _self.homeUrl : homeUrl // ignore: cast_nullable_to_non_nullable
as String?,searchUrl: null == searchUrl ? _self.searchUrl : searchUrl // ignore: cast_nullable_to_non_nullable
as String,searchPageUrl: freezed == searchPageUrl ? _self.searchPageUrl : searchPageUrl // ignore: cast_nullable_to_non_nullable
as String?,listItem: null == listItem ? _self.listItem : listItem // ignore: cast_nullable_to_non_nullable
as String,searchListItem: freezed == searchListItem ? _self.searchListItem : searchListItem // ignore: cast_nullable_to_non_nullable
as String?,thumb: null == thumb ? _self.thumb : thumb // ignore: cast_nullable_to_non_nullable
as String,link: freezed == link ? _self.link : link // ignore: cast_nullable_to_non_nullable
as String?,titleSelector: freezed == titleSelector ? _self.titleSelector : titleSelector // ignore: cast_nullable_to_non_nullable
as String?,picSelector: freezed == picSelector ? _self.picSelector : picSelector // ignore: cast_nullable_to_non_nullable
as String?,picAttr: freezed == picAttr ? _self.picAttr : picAttr // ignore: cast_nullable_to_non_nullable
as String?,picDecrypt: null == picDecrypt ? _self.picDecrypt : picDecrypt // ignore: cast_nullable_to_non_nullable
as bool,picDecryptKey: freezed == picDecryptKey ? _self.picDecryptKey : picDecryptKey // ignore: cast_nullable_to_non_nullable
as String?,picDecryptIv: freezed == picDecryptIv ? _self.picDecryptIv : picDecryptIv // ignore: cast_nullable_to_non_nullable
as String?,yearSelector: freezed == yearSelector ? _self.yearSelector : yearSelector // ignore: cast_nullable_to_non_nullable
as String?,videoDefaults: freezed == videoDefaults ? _self.videoDefaults : videoDefaults // ignore: cast_nullable_to_non_nullable
as Map<String, String>?,keyAttr: freezed == keyAttr ? _self.keyAttr : keyAttr // ignore: cast_nullable_to_non_nullable
as String?,rating: freezed == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as String?,ratingFromThumb: null == ratingFromThumb ? _self.ratingFromThumb : ratingFromThumb // ignore: cast_nullable_to_non_nullable
as bool,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String?,detailReady: null == detailReady ? _self.detailReady : detailReady // ignore: cast_nullable_to_non_nullable
as String,playlist: null == playlist ? _self.playlist : playlist // ignore: cast_nullable_to_non_nullable
as PlaylistConfig,playIframe: null == playIframe ? _self.playIframe : playIframe // ignore: cast_nullable_to_non_nullable
as String,mediaHint: freezed == mediaHint ? _self.mediaHint : mediaHint // ignore: cast_nullable_to_non_nullable
as String?,detailFollowLinks: freezed == detailFollowLinks ? _self.detailFollowLinks : detailFollowLinks // ignore: cast_nullable_to_non_nullable
as String?,detailFollowPrefer: freezed == detailFollowPrefer ? _self.detailFollowPrefer : detailFollowPrefer // ignore: cast_nullable_to_non_nullable
as String?,detailFollowSkip: freezed == detailFollowSkip ? _self.detailFollowSkip : detailFollowSkip // ignore: cast_nullable_to_non_nullable
as String?,playReferer: freezed == playReferer ? _self.playReferer : playReferer // ignore: cast_nullable_to_non_nullable
as Map<String, String>?,playAction: null == playAction ? _self.playAction : playAction // ignore: cast_nullable_to_non_nullable
as String,categoryButton: freezed == categoryButton ? _self.categoryButton : categoryButton // ignore: cast_nullable_to_non_nullable
as String?,pageButton: freezed == pageButton ? _self.pageButton : pageButton // ignore: cast_nullable_to_non_nullable
as String?,openTarget: freezed == openTarget ? _self.openTarget : openTarget // ignore: cast_nullable_to_non_nullable
as String?,playButton: freezed == playButton ? _self.playButton : playButton // ignore: cast_nullable_to_non_nullable
as String?,searchInput: freezed == searchInput ? _self.searchInput : searchInput // ignore: cast_nullable_to_non_nullable
as String?,searchSubmit: freezed == searchSubmit ? _self.searchSubmit : searchSubmit // ignore: cast_nullable_to_non_nullable
as String?,searchPagination: null == searchPagination ? _self.searchPagination : searchPagination // ignore: cast_nullable_to_non_nullable
as SearchPaginationMode,searchPageLinks: freezed == searchPageLinks ? _self.searchPageLinks : searchPageLinks // ignore: cast_nullable_to_non_nullable
as String?,searchLastPageLink: freezed == searchLastPageLink ? _self.searchLastPageLink : searchLastPageLink // ignore: cast_nullable_to_non_nullable
as String?,searchMaxPages: null == searchMaxPages ? _self.searchMaxPages : searchMaxPages // ignore: cast_nullable_to_non_nullable
as int,searchApi: freezed == searchApi ? _self.searchApi : searchApi // ignore: cast_nullable_to_non_nullable
as SearchApiConfig?,meta: freezed == meta ? _self.meta : meta // ignore: cast_nullable_to_non_nullable
as PageMetaConfig?,
  ));
}
/// Create a copy of CssConfig
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlaylistConfigCopyWith<$Res> get playlist {
  
  return $PlaylistConfigCopyWith<$Res>(_self.playlist, (value) {
    return _then(_self.copyWith(playlist: value));
  });
}/// Create a copy of CssConfig
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SearchApiConfigCopyWith<$Res>? get searchApi {
    if (_self.searchApi == null) {
    return null;
  }

  return $SearchApiConfigCopyWith<$Res>(_self.searchApi!, (value) {
    return _then(_self.copyWith(searchApi: value));
  });
}
}


/// Adds pattern-matching-related methods to [CssConfig].
extension CssConfigPatterns on CssConfig {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CssConfig value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CssConfig() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CssConfig value)  $default,){
final _that = this;
switch (_that) {
case _CssConfig():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CssConfig value)?  $default,){
final _that = this;
switch (_that) {
case _CssConfig() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String categoryUrl,  String? categoryFirstUrl,  String? homeUrl,  String searchUrl,  String? searchPageUrl,  String listItem,  String? searchListItem,  String thumb,  String? link,  String? titleSelector,  String? picSelector,  String? picAttr,  bool picDecrypt,  String? picDecryptKey,  String? picDecryptIv,  String? yearSelector,  Map<String, String>? videoDefaults,  String? keyAttr,  String? rating,  bool ratingFromThumb,  String? status,  String detailReady,  PlaylistConfig playlist,  String playIframe,  String? mediaHint,  String? detailFollowLinks,  String? detailFollowPrefer,  String? detailFollowSkip,  Map<String, String>? playReferer,  String playAction,  String? categoryButton,  String? pageButton,  String? openTarget,  String? playButton,  String? searchInput,  String? searchSubmit,  SearchPaginationMode searchPagination,  String? searchPageLinks,  String? searchLastPageLink,  int searchMaxPages,  SearchApiConfig? searchApi,  PageMetaConfig? meta)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CssConfig() when $default != null:
return $default(_that.categoryUrl,_that.categoryFirstUrl,_that.homeUrl,_that.searchUrl,_that.searchPageUrl,_that.listItem,_that.searchListItem,_that.thumb,_that.link,_that.titleSelector,_that.picSelector,_that.picAttr,_that.picDecrypt,_that.picDecryptKey,_that.picDecryptIv,_that.yearSelector,_that.videoDefaults,_that.keyAttr,_that.rating,_that.ratingFromThumb,_that.status,_that.detailReady,_that.playlist,_that.playIframe,_that.mediaHint,_that.detailFollowLinks,_that.detailFollowPrefer,_that.detailFollowSkip,_that.playReferer,_that.playAction,_that.categoryButton,_that.pageButton,_that.openTarget,_that.playButton,_that.searchInput,_that.searchSubmit,_that.searchPagination,_that.searchPageLinks,_that.searchLastPageLink,_that.searchMaxPages,_that.searchApi,_that.meta);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String categoryUrl,  String? categoryFirstUrl,  String? homeUrl,  String searchUrl,  String? searchPageUrl,  String listItem,  String? searchListItem,  String thumb,  String? link,  String? titleSelector,  String? picSelector,  String? picAttr,  bool picDecrypt,  String? picDecryptKey,  String? picDecryptIv,  String? yearSelector,  Map<String, String>? videoDefaults,  String? keyAttr,  String? rating,  bool ratingFromThumb,  String? status,  String detailReady,  PlaylistConfig playlist,  String playIframe,  String? mediaHint,  String? detailFollowLinks,  String? detailFollowPrefer,  String? detailFollowSkip,  Map<String, String>? playReferer,  String playAction,  String? categoryButton,  String? pageButton,  String? openTarget,  String? playButton,  String? searchInput,  String? searchSubmit,  SearchPaginationMode searchPagination,  String? searchPageLinks,  String? searchLastPageLink,  int searchMaxPages,  SearchApiConfig? searchApi,  PageMetaConfig? meta)  $default,) {final _that = this;
switch (_that) {
case _CssConfig():
return $default(_that.categoryUrl,_that.categoryFirstUrl,_that.homeUrl,_that.searchUrl,_that.searchPageUrl,_that.listItem,_that.searchListItem,_that.thumb,_that.link,_that.titleSelector,_that.picSelector,_that.picAttr,_that.picDecrypt,_that.picDecryptKey,_that.picDecryptIv,_that.yearSelector,_that.videoDefaults,_that.keyAttr,_that.rating,_that.ratingFromThumb,_that.status,_that.detailReady,_that.playlist,_that.playIframe,_that.mediaHint,_that.detailFollowLinks,_that.detailFollowPrefer,_that.detailFollowSkip,_that.playReferer,_that.playAction,_that.categoryButton,_that.pageButton,_that.openTarget,_that.playButton,_that.searchInput,_that.searchSubmit,_that.searchPagination,_that.searchPageLinks,_that.searchLastPageLink,_that.searchMaxPages,_that.searchApi,_that.meta);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String categoryUrl,  String? categoryFirstUrl,  String? homeUrl,  String searchUrl,  String? searchPageUrl,  String listItem,  String? searchListItem,  String thumb,  String? link,  String? titleSelector,  String? picSelector,  String? picAttr,  bool picDecrypt,  String? picDecryptKey,  String? picDecryptIv,  String? yearSelector,  Map<String, String>? videoDefaults,  String? keyAttr,  String? rating,  bool ratingFromThumb,  String? status,  String detailReady,  PlaylistConfig playlist,  String playIframe,  String? mediaHint,  String? detailFollowLinks,  String? detailFollowPrefer,  String? detailFollowSkip,  Map<String, String>? playReferer,  String playAction,  String? categoryButton,  String? pageButton,  String? openTarget,  String? playButton,  String? searchInput,  String? searchSubmit,  SearchPaginationMode searchPagination,  String? searchPageLinks,  String? searchLastPageLink,  int searchMaxPages,  SearchApiConfig? searchApi,  PageMetaConfig? meta)?  $default,) {final _that = this;
switch (_that) {
case _CssConfig() when $default != null:
return $default(_that.categoryUrl,_that.categoryFirstUrl,_that.homeUrl,_that.searchUrl,_that.searchPageUrl,_that.listItem,_that.searchListItem,_that.thumb,_that.link,_that.titleSelector,_that.picSelector,_that.picAttr,_that.picDecrypt,_that.picDecryptKey,_that.picDecryptIv,_that.yearSelector,_that.videoDefaults,_that.keyAttr,_that.rating,_that.ratingFromThumb,_that.status,_that.detailReady,_that.playlist,_that.playIframe,_that.mediaHint,_that.detailFollowLinks,_that.detailFollowPrefer,_that.detailFollowSkip,_that.playReferer,_that.playAction,_that.categoryButton,_that.pageButton,_that.openTarget,_that.playButton,_that.searchInput,_that.searchSubmit,_that.searchPagination,_that.searchPageLinks,_that.searchLastPageLink,_that.searchMaxPages,_that.searchApi,_that.meta);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CssConfig extends CssConfig {
  const _CssConfig({required this.categoryUrl, this.categoryFirstUrl, this.homeUrl, required this.searchUrl, this.searchPageUrl, required this.listItem, this.searchListItem, required this.thumb, this.link, this.titleSelector, this.picSelector, this.picAttr, this.picDecrypt = false, this.picDecryptKey, this.picDecryptIv, this.yearSelector, final  Map<String, String>? videoDefaults, this.keyAttr, this.rating, this.ratingFromThumb = false, this.status, required this.detailReady, required this.playlist, this.playIframe = '#playleft iframe', this.mediaHint, this.detailFollowLinks, this.detailFollowPrefer, this.detailFollowSkip, final  Map<String, String>? playReferer, this.playAction = '', this.categoryButton, this.pageButton, this.openTarget, this.playButton, this.searchInput, this.searchSubmit, this.searchPagination = SearchPaginationMode.linkHrefs, this.searchPageLinks, this.searchLastPageLink, this.searchMaxPages = 5, this.searchApi, this.meta}): _videoDefaults = videoDefaults,_playReferer = playReferer,super._();
  factory _CssConfig.fromJson(Map<String, dynamic> json) => _$CssConfigFromJson(json);

/// 分类页 URL：`{base}` `{id}` `{page}` `{-page}` `{/page}`
@override final  String categoryUrl;
/// 第 1 页。空则用 [categoryUrl]。`{-page}`、`{/page}` 在第 1 页为空。
@override final  String? categoryFirstUrl;
/// 分类 id 为 `/` 时的首页：`{base}`
@override final  String? homeUrl;
/// 搜索首页：`{base}` `{wd}`
@override final  String searchUrl;
/// 搜索分页（numberedPages）：`{base}` `{wd}` `{page}`
@override final  String? searchPageUrl;
/// 分类列表项
@override final  String listItem;
/// 搜索列表项；空则用 listItem
@override final  String? searchListItem;
/// 相对列表项的封面节点。可以是 `a`，也可以和列表项是同一个节点。
@override final  String thumb;
/// 链接节点。空则用 [thumb]。支持列表项自身、子孙或最近的祖先。
@override final  String? link;
/// 标题节点（相对列表项），取文本。空则用链接的 title，再退到 img alt。
@override final  String? titleSelector;
/// 封面节点（相对列表项）。空则从链接上读。
@override final  String? picSelector;
/// 封面属性。空则依次尝试 data-original、data-src、z-image-loader-url、x-image-loader-url、src。
/// 写成 `/正则/` 时按属性名匹配，例如 `/^\w+-image-loader-url$/`。
@override final  String? picAttr;
/// 封面是 AES-CBC（无填充）加密的图片，需配合 [picDecryptKey] / [picDecryptIv]。
@override@JsonKey() final  bool picDecrypt;
/// AES key（16/24/32 字节 UTF-8 文本）
@override final  String? picDecryptKey;
/// AES iv（16 字节 UTF-8 文本）
@override final  String? picDecryptIv;
/// 相对列表项的日期 / 年份节点，取文本写入 vodYear。
@override final  String? yearSelector;
/// 列表与搜索结果缺省的展示字段：typeName、vodArea、vodLang、vodScore、vodVendor、vodYear。
 final  Map<String, String>? _videoDefaults;
/// 列表与搜索结果缺省的展示字段：typeName、vodArea、vodLang、vodScore、vodVendor、vodYear。
@override Map<String, String>? get videoDefaults {
  final value = _videoDefaults;
  if (value == null) return null;
  if (_videoDefaults is EqualUnmodifiableMapView) return _videoDefaults;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

/// 卡片上的稳定键。没有 href 时写成点击播放地址。
@override final  String? keyAttr;
@override final  String? rating;
@override@JsonKey() final  bool ratingFromThumb;
@override final  String? status;
/// 详情页就绪
@override final  String detailReady;
@override final  PlaylistConfig playlist;
@override@JsonKey() final  String playIframe;
/// 播放地址里要额外认的片段，例如 `/media/`。`.m3u8` 始终会认。
@override final  String? mediaHint;
/// 详情页没有播放器时（合集 / 汇总页），跟进这些链接，把各页的播放器合并成一个播放列表。
/// 只跟同域链接。
@override final  String? detailFollowLinks;
/// 链接文本包含该词的优先跟进；有命中时忽略其它链接。
@override final  String? detailFollowPrefer;
/// 链接文本包含该词的跳过。
@override final  String? detailFollowSkip;
/// 直链 Referer，按 CDN 主机名匹配。键是主机片段，`*` 表示其余地址。
/// 值可以是完整 URL，或 `{origin}` / `{page}` / `{base}`。`-` 表示不发送。
/// 未命中时用播放页域名。
 final  Map<String, String>? _playReferer;
/// 直链 Referer，按 CDN 主机名匹配。键是主机片段，`*` 表示其余地址。
/// 值可以是完整 URL，或 `{origin}` / `{page}` / `{base}`。`-` 表示不发送。
/// 未命中时用播放页域名。
@override Map<String, String>? get playReferer {
  final value = _playReferer;
  if (value == null) return null;
  if (_playReferer is EqualUnmodifiableMapView) return _playReferer;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

/// `clickCard`：列表没有详情链接，打开首页后按分类按钮和卡片播放。
@override@JsonKey() final  String playAction;
/// 分类按钮。`{id}` 会换成分类 id。id 为 `/` 或 `all` 时不点。
@override final  String? categoryButton;
/// 翻页按钮，文本等于页码。
@override final  String? pageButton;
/// 相对卡片，要点击才会打开详情的节点。
@override final  String? openTarget;
/// 详情里的播放按钮。
@override final  String? playButton;
/// clickCard 站内搜索：输入框选择器，例如 `#searchInput`。
@override final  String? searchInput;
/// clickCard 站内搜索：提交按钮，例如 `#searchSubmitBtn`。
@override final  String? searchSubmit;
@override@JsonKey() final  SearchPaginationMode searchPagination;
@override final  String? searchPageLinks;
/// 末页节点。有 href 时从地址里取页码；文本是 `1/9` 时取斜杠后面的总页数。
@override final  String? searchLastPageLink;
@override@JsonKey() final  int searchMaxPages;
/// 设置后搜索走 JSON 接口，忽略 searchUrl 等页面搜索配置。
@override final  SearchApiConfig? searchApi;
/// 详情页简介 / 演职员 / 年份 / 站点评分。分组 JSON 的 `detail` 会填到这里。
@override final  PageMetaConfig? meta;

/// Create a copy of CssConfig
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CssConfigCopyWith<_CssConfig> get copyWith => __$CssConfigCopyWithImpl<_CssConfig>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CssConfigToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CssConfig&&(identical(other.categoryUrl, categoryUrl) || other.categoryUrl == categoryUrl)&&(identical(other.categoryFirstUrl, categoryFirstUrl) || other.categoryFirstUrl == categoryFirstUrl)&&(identical(other.homeUrl, homeUrl) || other.homeUrl == homeUrl)&&(identical(other.searchUrl, searchUrl) || other.searchUrl == searchUrl)&&(identical(other.searchPageUrl, searchPageUrl) || other.searchPageUrl == searchPageUrl)&&(identical(other.listItem, listItem) || other.listItem == listItem)&&(identical(other.searchListItem, searchListItem) || other.searchListItem == searchListItem)&&(identical(other.thumb, thumb) || other.thumb == thumb)&&(identical(other.link, link) || other.link == link)&&(identical(other.titleSelector, titleSelector) || other.titleSelector == titleSelector)&&(identical(other.picSelector, picSelector) || other.picSelector == picSelector)&&(identical(other.picAttr, picAttr) || other.picAttr == picAttr)&&(identical(other.picDecrypt, picDecrypt) || other.picDecrypt == picDecrypt)&&(identical(other.picDecryptKey, picDecryptKey) || other.picDecryptKey == picDecryptKey)&&(identical(other.picDecryptIv, picDecryptIv) || other.picDecryptIv == picDecryptIv)&&(identical(other.yearSelector, yearSelector) || other.yearSelector == yearSelector)&&const DeepCollectionEquality().equals(other._videoDefaults, _videoDefaults)&&(identical(other.keyAttr, keyAttr) || other.keyAttr == keyAttr)&&(identical(other.rating, rating) || other.rating == rating)&&(identical(other.ratingFromThumb, ratingFromThumb) || other.ratingFromThumb == ratingFromThumb)&&(identical(other.status, status) || other.status == status)&&(identical(other.detailReady, detailReady) || other.detailReady == detailReady)&&(identical(other.playlist, playlist) || other.playlist == playlist)&&(identical(other.playIframe, playIframe) || other.playIframe == playIframe)&&(identical(other.mediaHint, mediaHint) || other.mediaHint == mediaHint)&&(identical(other.detailFollowLinks, detailFollowLinks) || other.detailFollowLinks == detailFollowLinks)&&(identical(other.detailFollowPrefer, detailFollowPrefer) || other.detailFollowPrefer == detailFollowPrefer)&&(identical(other.detailFollowSkip, detailFollowSkip) || other.detailFollowSkip == detailFollowSkip)&&const DeepCollectionEquality().equals(other._playReferer, _playReferer)&&(identical(other.playAction, playAction) || other.playAction == playAction)&&(identical(other.categoryButton, categoryButton) || other.categoryButton == categoryButton)&&(identical(other.pageButton, pageButton) || other.pageButton == pageButton)&&(identical(other.openTarget, openTarget) || other.openTarget == openTarget)&&(identical(other.playButton, playButton) || other.playButton == playButton)&&(identical(other.searchInput, searchInput) || other.searchInput == searchInput)&&(identical(other.searchSubmit, searchSubmit) || other.searchSubmit == searchSubmit)&&(identical(other.searchPagination, searchPagination) || other.searchPagination == searchPagination)&&(identical(other.searchPageLinks, searchPageLinks) || other.searchPageLinks == searchPageLinks)&&(identical(other.searchLastPageLink, searchLastPageLink) || other.searchLastPageLink == searchLastPageLink)&&(identical(other.searchMaxPages, searchMaxPages) || other.searchMaxPages == searchMaxPages)&&(identical(other.searchApi, searchApi) || other.searchApi == searchApi)&&(identical(other.meta, meta) || other.meta == meta));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,categoryUrl,categoryFirstUrl,homeUrl,searchUrl,searchPageUrl,listItem,searchListItem,thumb,link,titleSelector,picSelector,picAttr,picDecrypt,picDecryptKey,picDecryptIv,yearSelector,const DeepCollectionEquality().hash(_videoDefaults),keyAttr,rating,ratingFromThumb,status,detailReady,playlist,playIframe,mediaHint,detailFollowLinks,detailFollowPrefer,detailFollowSkip,const DeepCollectionEquality().hash(_playReferer),playAction,categoryButton,pageButton,openTarget,playButton,searchInput,searchSubmit,searchPagination,searchPageLinks,searchLastPageLink,searchMaxPages,searchApi,meta]);

@override
String toString() {
  return 'CssConfig(categoryUrl: $categoryUrl, categoryFirstUrl: $categoryFirstUrl, homeUrl: $homeUrl, searchUrl: $searchUrl, searchPageUrl: $searchPageUrl, listItem: $listItem, searchListItem: $searchListItem, thumb: $thumb, link: $link, titleSelector: $titleSelector, picSelector: $picSelector, picAttr: $picAttr, picDecrypt: $picDecrypt, picDecryptKey: $picDecryptKey, picDecryptIv: $picDecryptIv, yearSelector: $yearSelector, videoDefaults: $videoDefaults, keyAttr: $keyAttr, rating: $rating, ratingFromThumb: $ratingFromThumb, status: $status, detailReady: $detailReady, playlist: $playlist, playIframe: $playIframe, mediaHint: $mediaHint, detailFollowLinks: $detailFollowLinks, detailFollowPrefer: $detailFollowPrefer, detailFollowSkip: $detailFollowSkip, playReferer: $playReferer, playAction: $playAction, categoryButton: $categoryButton, pageButton: $pageButton, openTarget: $openTarget, playButton: $playButton, searchInput: $searchInput, searchSubmit: $searchSubmit, searchPagination: $searchPagination, searchPageLinks: $searchPageLinks, searchLastPageLink: $searchLastPageLink, searchMaxPages: $searchMaxPages, searchApi: $searchApi, meta: $meta)';
}


}

/// @nodoc
abstract mixin class _$CssConfigCopyWith<$Res> implements $CssConfigCopyWith<$Res> {
  factory _$CssConfigCopyWith(_CssConfig value, $Res Function(_CssConfig) _then) = __$CssConfigCopyWithImpl;
@override @useResult
$Res call({
 String categoryUrl, String? categoryFirstUrl, String? homeUrl, String searchUrl, String? searchPageUrl, String listItem, String? searchListItem, String thumb, String? link, String? titleSelector, String? picSelector, String? picAttr, bool picDecrypt, String? picDecryptKey, String? picDecryptIv, String? yearSelector, Map<String, String>? videoDefaults, String? keyAttr, String? rating, bool ratingFromThumb, String? status, String detailReady, PlaylistConfig playlist, String playIframe, String? mediaHint, String? detailFollowLinks, String? detailFollowPrefer, String? detailFollowSkip, Map<String, String>? playReferer, String playAction, String? categoryButton, String? pageButton, String? openTarget, String? playButton, String? searchInput, String? searchSubmit, SearchPaginationMode searchPagination, String? searchPageLinks, String? searchLastPageLink, int searchMaxPages, SearchApiConfig? searchApi, PageMetaConfig? meta
});


@override $PlaylistConfigCopyWith<$Res> get playlist;@override $SearchApiConfigCopyWith<$Res>? get searchApi;

}
/// @nodoc
class __$CssConfigCopyWithImpl<$Res>
    implements _$CssConfigCopyWith<$Res> {
  __$CssConfigCopyWithImpl(this._self, this._then);

  final _CssConfig _self;
  final $Res Function(_CssConfig) _then;

/// Create a copy of CssConfig
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? categoryUrl = null,Object? categoryFirstUrl = freezed,Object? homeUrl = freezed,Object? searchUrl = null,Object? searchPageUrl = freezed,Object? listItem = null,Object? searchListItem = freezed,Object? thumb = null,Object? link = freezed,Object? titleSelector = freezed,Object? picSelector = freezed,Object? picAttr = freezed,Object? picDecrypt = null,Object? picDecryptKey = freezed,Object? picDecryptIv = freezed,Object? yearSelector = freezed,Object? videoDefaults = freezed,Object? keyAttr = freezed,Object? rating = freezed,Object? ratingFromThumb = null,Object? status = freezed,Object? detailReady = null,Object? playlist = null,Object? playIframe = null,Object? mediaHint = freezed,Object? detailFollowLinks = freezed,Object? detailFollowPrefer = freezed,Object? detailFollowSkip = freezed,Object? playReferer = freezed,Object? playAction = null,Object? categoryButton = freezed,Object? pageButton = freezed,Object? openTarget = freezed,Object? playButton = freezed,Object? searchInput = freezed,Object? searchSubmit = freezed,Object? searchPagination = null,Object? searchPageLinks = freezed,Object? searchLastPageLink = freezed,Object? searchMaxPages = null,Object? searchApi = freezed,Object? meta = freezed,}) {
  return _then(_CssConfig(
categoryUrl: null == categoryUrl ? _self.categoryUrl : categoryUrl // ignore: cast_nullable_to_non_nullable
as String,categoryFirstUrl: freezed == categoryFirstUrl ? _self.categoryFirstUrl : categoryFirstUrl // ignore: cast_nullable_to_non_nullable
as String?,homeUrl: freezed == homeUrl ? _self.homeUrl : homeUrl // ignore: cast_nullable_to_non_nullable
as String?,searchUrl: null == searchUrl ? _self.searchUrl : searchUrl // ignore: cast_nullable_to_non_nullable
as String,searchPageUrl: freezed == searchPageUrl ? _self.searchPageUrl : searchPageUrl // ignore: cast_nullable_to_non_nullable
as String?,listItem: null == listItem ? _self.listItem : listItem // ignore: cast_nullable_to_non_nullable
as String,searchListItem: freezed == searchListItem ? _self.searchListItem : searchListItem // ignore: cast_nullable_to_non_nullable
as String?,thumb: null == thumb ? _self.thumb : thumb // ignore: cast_nullable_to_non_nullable
as String,link: freezed == link ? _self.link : link // ignore: cast_nullable_to_non_nullable
as String?,titleSelector: freezed == titleSelector ? _self.titleSelector : titleSelector // ignore: cast_nullable_to_non_nullable
as String?,picSelector: freezed == picSelector ? _self.picSelector : picSelector // ignore: cast_nullable_to_non_nullable
as String?,picAttr: freezed == picAttr ? _self.picAttr : picAttr // ignore: cast_nullable_to_non_nullable
as String?,picDecrypt: null == picDecrypt ? _self.picDecrypt : picDecrypt // ignore: cast_nullable_to_non_nullable
as bool,picDecryptKey: freezed == picDecryptKey ? _self.picDecryptKey : picDecryptKey // ignore: cast_nullable_to_non_nullable
as String?,picDecryptIv: freezed == picDecryptIv ? _self.picDecryptIv : picDecryptIv // ignore: cast_nullable_to_non_nullable
as String?,yearSelector: freezed == yearSelector ? _self.yearSelector : yearSelector // ignore: cast_nullable_to_non_nullable
as String?,videoDefaults: freezed == videoDefaults ? _self._videoDefaults : videoDefaults // ignore: cast_nullable_to_non_nullable
as Map<String, String>?,keyAttr: freezed == keyAttr ? _self.keyAttr : keyAttr // ignore: cast_nullable_to_non_nullable
as String?,rating: freezed == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as String?,ratingFromThumb: null == ratingFromThumb ? _self.ratingFromThumb : ratingFromThumb // ignore: cast_nullable_to_non_nullable
as bool,status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String?,detailReady: null == detailReady ? _self.detailReady : detailReady // ignore: cast_nullable_to_non_nullable
as String,playlist: null == playlist ? _self.playlist : playlist // ignore: cast_nullable_to_non_nullable
as PlaylistConfig,playIframe: null == playIframe ? _self.playIframe : playIframe // ignore: cast_nullable_to_non_nullable
as String,mediaHint: freezed == mediaHint ? _self.mediaHint : mediaHint // ignore: cast_nullable_to_non_nullable
as String?,detailFollowLinks: freezed == detailFollowLinks ? _self.detailFollowLinks : detailFollowLinks // ignore: cast_nullable_to_non_nullable
as String?,detailFollowPrefer: freezed == detailFollowPrefer ? _self.detailFollowPrefer : detailFollowPrefer // ignore: cast_nullable_to_non_nullable
as String?,detailFollowSkip: freezed == detailFollowSkip ? _self.detailFollowSkip : detailFollowSkip // ignore: cast_nullable_to_non_nullable
as String?,playReferer: freezed == playReferer ? _self._playReferer : playReferer // ignore: cast_nullable_to_non_nullable
as Map<String, String>?,playAction: null == playAction ? _self.playAction : playAction // ignore: cast_nullable_to_non_nullable
as String,categoryButton: freezed == categoryButton ? _self.categoryButton : categoryButton // ignore: cast_nullable_to_non_nullable
as String?,pageButton: freezed == pageButton ? _self.pageButton : pageButton // ignore: cast_nullable_to_non_nullable
as String?,openTarget: freezed == openTarget ? _self.openTarget : openTarget // ignore: cast_nullable_to_non_nullable
as String?,playButton: freezed == playButton ? _self.playButton : playButton // ignore: cast_nullable_to_non_nullable
as String?,searchInput: freezed == searchInput ? _self.searchInput : searchInput // ignore: cast_nullable_to_non_nullable
as String?,searchSubmit: freezed == searchSubmit ? _self.searchSubmit : searchSubmit // ignore: cast_nullable_to_non_nullable
as String?,searchPagination: null == searchPagination ? _self.searchPagination : searchPagination // ignore: cast_nullable_to_non_nullable
as SearchPaginationMode,searchPageLinks: freezed == searchPageLinks ? _self.searchPageLinks : searchPageLinks // ignore: cast_nullable_to_non_nullable
as String?,searchLastPageLink: freezed == searchLastPageLink ? _self.searchLastPageLink : searchLastPageLink // ignore: cast_nullable_to_non_nullable
as String?,searchMaxPages: null == searchMaxPages ? _self.searchMaxPages : searchMaxPages // ignore: cast_nullable_to_non_nullable
as int,searchApi: freezed == searchApi ? _self.searchApi : searchApi // ignore: cast_nullable_to_non_nullable
as SearchApiConfig?,meta: freezed == meta ? _self.meta : meta // ignore: cast_nullable_to_non_nullable
as PageMetaConfig?,
  ));
}

/// Create a copy of CssConfig
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlaylistConfigCopyWith<$Res> get playlist {
  
  return $PlaylistConfigCopyWith<$Res>(_self.playlist, (value) {
    return _then(_self.copyWith(playlist: value));
  });
}/// Create a copy of CssConfig
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SearchApiConfigCopyWith<$Res>? get searchApi {
    if (_self.searchApi == null) {
    return null;
  }

  return $SearchApiConfigCopyWith<$Res>(_self.searchApi!, (value) {
    return _then(_self.copyWith(searchApi: value));
  });
}
}

// dart format on
