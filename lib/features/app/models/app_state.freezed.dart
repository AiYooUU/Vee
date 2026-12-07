// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AppState {

 List<Site> get siteList; String? get snackBarMessage; int get imageSize;/// 当前线路 JSON 的 wallpaper；用户自定义壁纸优先于它。
 String get catalogWallpaperUrl;
/// Create a copy of AppState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppStateCopyWith<AppState> get copyWith => _$AppStateCopyWithImpl<AppState>(this as AppState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppState&&const DeepCollectionEquality().equals(other.siteList, siteList)&&(identical(other.snackBarMessage, snackBarMessage) || other.snackBarMessage == snackBarMessage)&&(identical(other.imageSize, imageSize) || other.imageSize == imageSize)&&(identical(other.catalogWallpaperUrl, catalogWallpaperUrl) || other.catalogWallpaperUrl == catalogWallpaperUrl));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(siteList),snackBarMessage,imageSize,catalogWallpaperUrl);

@override
String toString() {
  return 'AppState(siteList: $siteList, snackBarMessage: $snackBarMessage, imageSize: $imageSize, catalogWallpaperUrl: $catalogWallpaperUrl)';
}


}

/// @nodoc
abstract mixin class $AppStateCopyWith<$Res>  {
  factory $AppStateCopyWith(AppState value, $Res Function(AppState) _then) = _$AppStateCopyWithImpl;
@useResult
$Res call({
 List<Site> siteList, String? snackBarMessage, int imageSize, String catalogWallpaperUrl
});




}
/// @nodoc
class _$AppStateCopyWithImpl<$Res>
    implements $AppStateCopyWith<$Res> {
  _$AppStateCopyWithImpl(this._self, this._then);

  final AppState _self;
  final $Res Function(AppState) _then;

/// Create a copy of AppState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? siteList = null,Object? snackBarMessage = freezed,Object? imageSize = null,Object? catalogWallpaperUrl = null,}) {
  return _then(_self.copyWith(
siteList: null == siteList ? _self.siteList : siteList // ignore: cast_nullable_to_non_nullable
as List<Site>,snackBarMessage: freezed == snackBarMessage ? _self.snackBarMessage : snackBarMessage // ignore: cast_nullable_to_non_nullable
as String?,imageSize: null == imageSize ? _self.imageSize : imageSize // ignore: cast_nullable_to_non_nullable
as int,catalogWallpaperUrl: null == catalogWallpaperUrl ? _self.catalogWallpaperUrl : catalogWallpaperUrl // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [AppState].
extension AppStatePatterns on AppState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppState value)  $default,){
final _that = this;
switch (_that) {
case _AppState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppState value)?  $default,){
final _that = this;
switch (_that) {
case _AppState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<Site> siteList,  String? snackBarMessage,  int imageSize,  String catalogWallpaperUrl)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppState() when $default != null:
return $default(_that.siteList,_that.snackBarMessage,_that.imageSize,_that.catalogWallpaperUrl);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<Site> siteList,  String? snackBarMessage,  int imageSize,  String catalogWallpaperUrl)  $default,) {final _that = this;
switch (_that) {
case _AppState():
return $default(_that.siteList,_that.snackBarMessage,_that.imageSize,_that.catalogWallpaperUrl);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<Site> siteList,  String? snackBarMessage,  int imageSize,  String catalogWallpaperUrl)?  $default,) {final _that = this;
switch (_that) {
case _AppState() when $default != null:
return $default(_that.siteList,_that.snackBarMessage,_that.imageSize,_that.catalogWallpaperUrl);case _:
  return null;

}
}

}

/// @nodoc


class _AppState implements AppState {
  const _AppState({final  List<Site> siteList = const [], this.snackBarMessage, this.imageSize = 3, this.catalogWallpaperUrl = ''}): _siteList = siteList;
  

 final  List<Site> _siteList;
@override@JsonKey() List<Site> get siteList {
  if (_siteList is EqualUnmodifiableListView) return _siteList;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_siteList);
}

@override final  String? snackBarMessage;
@override@JsonKey() final  int imageSize;
/// 当前线路 JSON 的 wallpaper；用户自定义壁纸优先于它。
@override@JsonKey() final  String catalogWallpaperUrl;

/// Create a copy of AppState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppStateCopyWith<_AppState> get copyWith => __$AppStateCopyWithImpl<_AppState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppState&&const DeepCollectionEquality().equals(other._siteList, _siteList)&&(identical(other.snackBarMessage, snackBarMessage) || other.snackBarMessage == snackBarMessage)&&(identical(other.imageSize, imageSize) || other.imageSize == imageSize)&&(identical(other.catalogWallpaperUrl, catalogWallpaperUrl) || other.catalogWallpaperUrl == catalogWallpaperUrl));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_siteList),snackBarMessage,imageSize,catalogWallpaperUrl);

@override
String toString() {
  return 'AppState(siteList: $siteList, snackBarMessage: $snackBarMessage, imageSize: $imageSize, catalogWallpaperUrl: $catalogWallpaperUrl)';
}


}

/// @nodoc
abstract mixin class _$AppStateCopyWith<$Res> implements $AppStateCopyWith<$Res> {
  factory _$AppStateCopyWith(_AppState value, $Res Function(_AppState) _then) = __$AppStateCopyWithImpl;
@override @useResult
$Res call({
 List<Site> siteList, String? snackBarMessage, int imageSize, String catalogWallpaperUrl
});




}
/// @nodoc
class __$AppStateCopyWithImpl<$Res>
    implements _$AppStateCopyWith<$Res> {
  __$AppStateCopyWithImpl(this._self, this._then);

  final _AppState _self;
  final $Res Function(_AppState) _then;

/// Create a copy of AppState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? siteList = null,Object? snackBarMessage = freezed,Object? imageSize = null,Object? catalogWallpaperUrl = null,}) {
  return _then(_AppState(
siteList: null == siteList ? _self._siteList : siteList // ignore: cast_nullable_to_non_nullable
as List<Site>,snackBarMessage: freezed == snackBarMessage ? _self.snackBarMessage : snackBarMessage // ignore: cast_nullable_to_non_nullable
as String?,imageSize: null == imageSize ? _self.imageSize : imageSize // ignore: cast_nullable_to_non_nullable
as int,catalogWallpaperUrl: null == catalogWallpaperUrl ? _self.catalogWallpaperUrl : catalogWallpaperUrl // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
