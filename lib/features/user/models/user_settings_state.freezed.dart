// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_settings_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$UserSettingsState {

 bool get useHistory; bool get useImageResult; bool get skipAd; bool get autoPlay; bool get picInPic;/// 首页封面瀑布流；关闭时按固定比例网格显示
 bool get homeWaterfall; VideoDecodeMode get decodeMode;/// 资源线路 key：custom:id；未添加线路时为空
 String get resourceLine;/// 弹幕总开关
 bool get danmakuEnabled;/// 弹幕 API 根地址（含 token）。空则使用应用默认地址
 String get danmakuApiUrl;/// 弹幕显示区域：25 / 50 / 75 / 100
 DanmakuArea get danmakuArea;/// 弹幕滚动速度
 DanmakuSpeed get danmakuSpeed;/// 弹幕字体大小（像素），介于 [danmakuFontSizeMin] 与 20 之间
 int get danmakuFontSize;/// 弹幕字体最小值（像素），默认 10
 int get danmakuFontSizeMin;/// 打开私密历史/收藏前是否要求指纹或锁屏验证
 bool get protectPrivateLists;/// 移动端全局背景图 URL；空则回退主题底色
 String get wallpaperUrl;
/// Create a copy of UserSettingsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserSettingsStateCopyWith<UserSettingsState> get copyWith => _$UserSettingsStateCopyWithImpl<UserSettingsState>(this as UserSettingsState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserSettingsState&&(identical(other.useHistory, useHistory) || other.useHistory == useHistory)&&(identical(other.useImageResult, useImageResult) || other.useImageResult == useImageResult)&&(identical(other.skipAd, skipAd) || other.skipAd == skipAd)&&(identical(other.autoPlay, autoPlay) || other.autoPlay == autoPlay)&&(identical(other.picInPic, picInPic) || other.picInPic == picInPic)&&(identical(other.homeWaterfall, homeWaterfall) || other.homeWaterfall == homeWaterfall)&&(identical(other.decodeMode, decodeMode) || other.decodeMode == decodeMode)&&(identical(other.resourceLine, resourceLine) || other.resourceLine == resourceLine)&&(identical(other.danmakuEnabled, danmakuEnabled) || other.danmakuEnabled == danmakuEnabled)&&(identical(other.danmakuApiUrl, danmakuApiUrl) || other.danmakuApiUrl == danmakuApiUrl)&&(identical(other.danmakuArea, danmakuArea) || other.danmakuArea == danmakuArea)&&(identical(other.danmakuSpeed, danmakuSpeed) || other.danmakuSpeed == danmakuSpeed)&&(identical(other.danmakuFontSize, danmakuFontSize) || other.danmakuFontSize == danmakuFontSize)&&(identical(other.danmakuFontSizeMin, danmakuFontSizeMin) || other.danmakuFontSizeMin == danmakuFontSizeMin)&&(identical(other.protectPrivateLists, protectPrivateLists) || other.protectPrivateLists == protectPrivateLists)&&(identical(other.wallpaperUrl, wallpaperUrl) || other.wallpaperUrl == wallpaperUrl));
}


@override
int get hashCode => Object.hash(runtimeType,useHistory,useImageResult,skipAd,autoPlay,picInPic,homeWaterfall,decodeMode,resourceLine,danmakuEnabled,danmakuApiUrl,danmakuArea,danmakuSpeed,danmakuFontSize,danmakuFontSizeMin,protectPrivateLists,wallpaperUrl);

@override
String toString() {
  return 'UserSettingsState(useHistory: $useHistory, useImageResult: $useImageResult, skipAd: $skipAd, autoPlay: $autoPlay, picInPic: $picInPic, homeWaterfall: $homeWaterfall, decodeMode: $decodeMode, resourceLine: $resourceLine, danmakuEnabled: $danmakuEnabled, danmakuApiUrl: $danmakuApiUrl, danmakuArea: $danmakuArea, danmakuSpeed: $danmakuSpeed, danmakuFontSize: $danmakuFontSize, danmakuFontSizeMin: $danmakuFontSizeMin, protectPrivateLists: $protectPrivateLists, wallpaperUrl: $wallpaperUrl)';
}


}

/// @nodoc
abstract mixin class $UserSettingsStateCopyWith<$Res>  {
  factory $UserSettingsStateCopyWith(UserSettingsState value, $Res Function(UserSettingsState) _then) = _$UserSettingsStateCopyWithImpl;
@useResult
$Res call({
 bool useHistory, bool useImageResult, bool skipAd, bool autoPlay, bool picInPic, bool homeWaterfall, VideoDecodeMode decodeMode, String resourceLine, bool danmakuEnabled, String danmakuApiUrl, DanmakuArea danmakuArea, DanmakuSpeed danmakuSpeed, int danmakuFontSize, int danmakuFontSizeMin, bool protectPrivateLists, String wallpaperUrl
});




}
/// @nodoc
class _$UserSettingsStateCopyWithImpl<$Res>
    implements $UserSettingsStateCopyWith<$Res> {
  _$UserSettingsStateCopyWithImpl(this._self, this._then);

  final UserSettingsState _self;
  final $Res Function(UserSettingsState) _then;

/// Create a copy of UserSettingsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? useHistory = null,Object? useImageResult = null,Object? skipAd = null,Object? autoPlay = null,Object? picInPic = null,Object? homeWaterfall = null,Object? decodeMode = null,Object? resourceLine = null,Object? danmakuEnabled = null,Object? danmakuApiUrl = null,Object? danmakuArea = null,Object? danmakuSpeed = null,Object? danmakuFontSize = null,Object? danmakuFontSizeMin = null,Object? protectPrivateLists = null,Object? wallpaperUrl = null,}) {
  return _then(_self.copyWith(
useHistory: null == useHistory ? _self.useHistory : useHistory // ignore: cast_nullable_to_non_nullable
as bool,useImageResult: null == useImageResult ? _self.useImageResult : useImageResult // ignore: cast_nullable_to_non_nullable
as bool,skipAd: null == skipAd ? _self.skipAd : skipAd // ignore: cast_nullable_to_non_nullable
as bool,autoPlay: null == autoPlay ? _self.autoPlay : autoPlay // ignore: cast_nullable_to_non_nullable
as bool,picInPic: null == picInPic ? _self.picInPic : picInPic // ignore: cast_nullable_to_non_nullable
as bool,homeWaterfall: null == homeWaterfall ? _self.homeWaterfall : homeWaterfall // ignore: cast_nullable_to_non_nullable
as bool,decodeMode: null == decodeMode ? _self.decodeMode : decodeMode // ignore: cast_nullable_to_non_nullable
as VideoDecodeMode,resourceLine: null == resourceLine ? _self.resourceLine : resourceLine // ignore: cast_nullable_to_non_nullable
as String,danmakuEnabled: null == danmakuEnabled ? _self.danmakuEnabled : danmakuEnabled // ignore: cast_nullable_to_non_nullable
as bool,danmakuApiUrl: null == danmakuApiUrl ? _self.danmakuApiUrl : danmakuApiUrl // ignore: cast_nullable_to_non_nullable
as String,danmakuArea: null == danmakuArea ? _self.danmakuArea : danmakuArea // ignore: cast_nullable_to_non_nullable
as DanmakuArea,danmakuSpeed: null == danmakuSpeed ? _self.danmakuSpeed : danmakuSpeed // ignore: cast_nullable_to_non_nullable
as DanmakuSpeed,danmakuFontSize: null == danmakuFontSize ? _self.danmakuFontSize : danmakuFontSize // ignore: cast_nullable_to_non_nullable
as int,danmakuFontSizeMin: null == danmakuFontSizeMin ? _self.danmakuFontSizeMin : danmakuFontSizeMin // ignore: cast_nullable_to_non_nullable
as int,protectPrivateLists: null == protectPrivateLists ? _self.protectPrivateLists : protectPrivateLists // ignore: cast_nullable_to_non_nullable
as bool,wallpaperUrl: null == wallpaperUrl ? _self.wallpaperUrl : wallpaperUrl // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [UserSettingsState].
extension UserSettingsStatePatterns on UserSettingsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserSettingsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserSettingsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserSettingsState value)  $default,){
final _that = this;
switch (_that) {
case _UserSettingsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserSettingsState value)?  $default,){
final _that = this;
switch (_that) {
case _UserSettingsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool useHistory,  bool useImageResult,  bool skipAd,  bool autoPlay,  bool picInPic,  bool homeWaterfall,  VideoDecodeMode decodeMode,  String resourceLine,  bool danmakuEnabled,  String danmakuApiUrl,  DanmakuArea danmakuArea,  DanmakuSpeed danmakuSpeed,  int danmakuFontSize,  int danmakuFontSizeMin,  bool protectPrivateLists,  String wallpaperUrl)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserSettingsState() when $default != null:
return $default(_that.useHistory,_that.useImageResult,_that.skipAd,_that.autoPlay,_that.picInPic,_that.homeWaterfall,_that.decodeMode,_that.resourceLine,_that.danmakuEnabled,_that.danmakuApiUrl,_that.danmakuArea,_that.danmakuSpeed,_that.danmakuFontSize,_that.danmakuFontSizeMin,_that.protectPrivateLists,_that.wallpaperUrl);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool useHistory,  bool useImageResult,  bool skipAd,  bool autoPlay,  bool picInPic,  bool homeWaterfall,  VideoDecodeMode decodeMode,  String resourceLine,  bool danmakuEnabled,  String danmakuApiUrl,  DanmakuArea danmakuArea,  DanmakuSpeed danmakuSpeed,  int danmakuFontSize,  int danmakuFontSizeMin,  bool protectPrivateLists,  String wallpaperUrl)  $default,) {final _that = this;
switch (_that) {
case _UserSettingsState():
return $default(_that.useHistory,_that.useImageResult,_that.skipAd,_that.autoPlay,_that.picInPic,_that.homeWaterfall,_that.decodeMode,_that.resourceLine,_that.danmakuEnabled,_that.danmakuApiUrl,_that.danmakuArea,_that.danmakuSpeed,_that.danmakuFontSize,_that.danmakuFontSizeMin,_that.protectPrivateLists,_that.wallpaperUrl);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool useHistory,  bool useImageResult,  bool skipAd,  bool autoPlay,  bool picInPic,  bool homeWaterfall,  VideoDecodeMode decodeMode,  String resourceLine,  bool danmakuEnabled,  String danmakuApiUrl,  DanmakuArea danmakuArea,  DanmakuSpeed danmakuSpeed,  int danmakuFontSize,  int danmakuFontSizeMin,  bool protectPrivateLists,  String wallpaperUrl)?  $default,) {final _that = this;
switch (_that) {
case _UserSettingsState() when $default != null:
return $default(_that.useHistory,_that.useImageResult,_that.skipAd,_that.autoPlay,_that.picInPic,_that.homeWaterfall,_that.decodeMode,_that.resourceLine,_that.danmakuEnabled,_that.danmakuApiUrl,_that.danmakuArea,_that.danmakuSpeed,_that.danmakuFontSize,_that.danmakuFontSizeMin,_that.protectPrivateLists,_that.wallpaperUrl);case _:
  return null;

}
}

}

/// @nodoc


class _UserSettingsState implements UserSettingsState {
  const _UserSettingsState({this.useHistory = true, this.useImageResult = false, this.skipAd = true, this.autoPlay = true, this.picInPic = true, this.homeWaterfall = false, this.decodeMode = VideoDecodeMode.auto, this.resourceLine = '', this.danmakuEnabled = false, this.danmakuApiUrl = '', this.danmakuArea = DanmakuArea.p50, this.danmakuSpeed = DanmakuSpeed.standard, this.danmakuFontSize = 14, this.danmakuFontSizeMin = 10, this.protectPrivateLists = false, this.wallpaperUrl = ''});
  

@override@JsonKey() final  bool useHistory;
@override@JsonKey() final  bool useImageResult;
@override@JsonKey() final  bool skipAd;
@override@JsonKey() final  bool autoPlay;
@override@JsonKey() final  bool picInPic;
/// 首页封面瀑布流；关闭时按固定比例网格显示
@override@JsonKey() final  bool homeWaterfall;
@override@JsonKey() final  VideoDecodeMode decodeMode;
/// 资源线路 key：custom:id；未添加线路时为空
@override@JsonKey() final  String resourceLine;
/// 弹幕总开关
@override@JsonKey() final  bool danmakuEnabled;
/// 弹幕 API 根地址（含 token）。空则使用应用默认地址
@override@JsonKey() final  String danmakuApiUrl;
/// 弹幕显示区域：25 / 50 / 75 / 100
@override@JsonKey() final  DanmakuArea danmakuArea;
/// 弹幕滚动速度
@override@JsonKey() final  DanmakuSpeed danmakuSpeed;
/// 弹幕字体大小（像素），介于 [danmakuFontSizeMin] 与 20 之间
@override@JsonKey() final  int danmakuFontSize;
/// 弹幕字体最小值（像素），默认 10
@override@JsonKey() final  int danmakuFontSizeMin;
/// 打开私密历史/收藏前是否要求指纹或锁屏验证
@override@JsonKey() final  bool protectPrivateLists;
/// 移动端全局背景图 URL；空则回退主题底色
@override@JsonKey() final  String wallpaperUrl;

/// Create a copy of UserSettingsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserSettingsStateCopyWith<_UserSettingsState> get copyWith => __$UserSettingsStateCopyWithImpl<_UserSettingsState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserSettingsState&&(identical(other.useHistory, useHistory) || other.useHistory == useHistory)&&(identical(other.useImageResult, useImageResult) || other.useImageResult == useImageResult)&&(identical(other.skipAd, skipAd) || other.skipAd == skipAd)&&(identical(other.autoPlay, autoPlay) || other.autoPlay == autoPlay)&&(identical(other.picInPic, picInPic) || other.picInPic == picInPic)&&(identical(other.homeWaterfall, homeWaterfall) || other.homeWaterfall == homeWaterfall)&&(identical(other.decodeMode, decodeMode) || other.decodeMode == decodeMode)&&(identical(other.resourceLine, resourceLine) || other.resourceLine == resourceLine)&&(identical(other.danmakuEnabled, danmakuEnabled) || other.danmakuEnabled == danmakuEnabled)&&(identical(other.danmakuApiUrl, danmakuApiUrl) || other.danmakuApiUrl == danmakuApiUrl)&&(identical(other.danmakuArea, danmakuArea) || other.danmakuArea == danmakuArea)&&(identical(other.danmakuSpeed, danmakuSpeed) || other.danmakuSpeed == danmakuSpeed)&&(identical(other.danmakuFontSize, danmakuFontSize) || other.danmakuFontSize == danmakuFontSize)&&(identical(other.danmakuFontSizeMin, danmakuFontSizeMin) || other.danmakuFontSizeMin == danmakuFontSizeMin)&&(identical(other.protectPrivateLists, protectPrivateLists) || other.protectPrivateLists == protectPrivateLists)&&(identical(other.wallpaperUrl, wallpaperUrl) || other.wallpaperUrl == wallpaperUrl));
}


@override
int get hashCode => Object.hash(runtimeType,useHistory,useImageResult,skipAd,autoPlay,picInPic,homeWaterfall,decodeMode,resourceLine,danmakuEnabled,danmakuApiUrl,danmakuArea,danmakuSpeed,danmakuFontSize,danmakuFontSizeMin,protectPrivateLists,wallpaperUrl);

@override
String toString() {
  return 'UserSettingsState(useHistory: $useHistory, useImageResult: $useImageResult, skipAd: $skipAd, autoPlay: $autoPlay, picInPic: $picInPic, homeWaterfall: $homeWaterfall, decodeMode: $decodeMode, resourceLine: $resourceLine, danmakuEnabled: $danmakuEnabled, danmakuApiUrl: $danmakuApiUrl, danmakuArea: $danmakuArea, danmakuSpeed: $danmakuSpeed, danmakuFontSize: $danmakuFontSize, danmakuFontSizeMin: $danmakuFontSizeMin, protectPrivateLists: $protectPrivateLists, wallpaperUrl: $wallpaperUrl)';
}


}

/// @nodoc
abstract mixin class _$UserSettingsStateCopyWith<$Res> implements $UserSettingsStateCopyWith<$Res> {
  factory _$UserSettingsStateCopyWith(_UserSettingsState value, $Res Function(_UserSettingsState) _then) = __$UserSettingsStateCopyWithImpl;
@override @useResult
$Res call({
 bool useHistory, bool useImageResult, bool skipAd, bool autoPlay, bool picInPic, bool homeWaterfall, VideoDecodeMode decodeMode, String resourceLine, bool danmakuEnabled, String danmakuApiUrl, DanmakuArea danmakuArea, DanmakuSpeed danmakuSpeed, int danmakuFontSize, int danmakuFontSizeMin, bool protectPrivateLists, String wallpaperUrl
});




}
/// @nodoc
class __$UserSettingsStateCopyWithImpl<$Res>
    implements _$UserSettingsStateCopyWith<$Res> {
  __$UserSettingsStateCopyWithImpl(this._self, this._then);

  final _UserSettingsState _self;
  final $Res Function(_UserSettingsState) _then;

/// Create a copy of UserSettingsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? useHistory = null,Object? useImageResult = null,Object? skipAd = null,Object? autoPlay = null,Object? picInPic = null,Object? homeWaterfall = null,Object? decodeMode = null,Object? resourceLine = null,Object? danmakuEnabled = null,Object? danmakuApiUrl = null,Object? danmakuArea = null,Object? danmakuSpeed = null,Object? danmakuFontSize = null,Object? danmakuFontSizeMin = null,Object? protectPrivateLists = null,Object? wallpaperUrl = null,}) {
  return _then(_UserSettingsState(
useHistory: null == useHistory ? _self.useHistory : useHistory // ignore: cast_nullable_to_non_nullable
as bool,useImageResult: null == useImageResult ? _self.useImageResult : useImageResult // ignore: cast_nullable_to_non_nullable
as bool,skipAd: null == skipAd ? _self.skipAd : skipAd // ignore: cast_nullable_to_non_nullable
as bool,autoPlay: null == autoPlay ? _self.autoPlay : autoPlay // ignore: cast_nullable_to_non_nullable
as bool,picInPic: null == picInPic ? _self.picInPic : picInPic // ignore: cast_nullable_to_non_nullable
as bool,homeWaterfall: null == homeWaterfall ? _self.homeWaterfall : homeWaterfall // ignore: cast_nullable_to_non_nullable
as bool,decodeMode: null == decodeMode ? _self.decodeMode : decodeMode // ignore: cast_nullable_to_non_nullable
as VideoDecodeMode,resourceLine: null == resourceLine ? _self.resourceLine : resourceLine // ignore: cast_nullable_to_non_nullable
as String,danmakuEnabled: null == danmakuEnabled ? _self.danmakuEnabled : danmakuEnabled // ignore: cast_nullable_to_non_nullable
as bool,danmakuApiUrl: null == danmakuApiUrl ? _self.danmakuApiUrl : danmakuApiUrl // ignore: cast_nullable_to_non_nullable
as String,danmakuArea: null == danmakuArea ? _self.danmakuArea : danmakuArea // ignore: cast_nullable_to_non_nullable
as DanmakuArea,danmakuSpeed: null == danmakuSpeed ? _self.danmakuSpeed : danmakuSpeed // ignore: cast_nullable_to_non_nullable
as DanmakuSpeed,danmakuFontSize: null == danmakuFontSize ? _self.danmakuFontSize : danmakuFontSize // ignore: cast_nullable_to_non_nullable
as int,danmakuFontSizeMin: null == danmakuFontSizeMin ? _self.danmakuFontSizeMin : danmakuFontSizeMin // ignore: cast_nullable_to_non_nullable
as int,protectPrivateLists: null == protectPrivateLists ? _self.protectPrivateLists : protectPrivateLists // ignore: cast_nullable_to_non_nullable
as bool,wallpaperUrl: null == wallpaperUrl ? _self.wallpaperUrl : wallpaperUrl // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
