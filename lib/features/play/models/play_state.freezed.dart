// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'play_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PlayState {

 Site? get siteForSave; Video? get videoForSave; Map<String, List<PlayUrl>> get playUrlsMap; List<PlayUrl> get playUrlList; PlayUrl? get currentUrl; int get currentVendorIndex; int get currentVideoIndex; bool get isPlaying; double get playbackSpeed; Duration get position; Duration get duration; Duration get buffered; Duration get historyPosition; bool get isBuffering; bool get isFullScreen;/// 视频原始宽高比（来自播放器回调）；未知时按 16:9
 double get videoAspectRatio; bool get isLoading; String get errorMessage; bool get isFastForwarding; bool get showSeekPreview; bool get showRefresh; bool get showVideoLoading; bool get isPreloading; bool get preloadComplete; double get seekPos;/// controller 对象已创建（可挂载 NativeVideoPlayer），不等于 initialize 完成
 bool get hasController;
/// Create a copy of PlayState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlayStateCopyWith<PlayState> get copyWith => _$PlayStateCopyWithImpl<PlayState>(this as PlayState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlayState&&(identical(other.siteForSave, siteForSave) || other.siteForSave == siteForSave)&&(identical(other.videoForSave, videoForSave) || other.videoForSave == videoForSave)&&const DeepCollectionEquality().equals(other.playUrlsMap, playUrlsMap)&&const DeepCollectionEquality().equals(other.playUrlList, playUrlList)&&(identical(other.currentUrl, currentUrl) || other.currentUrl == currentUrl)&&(identical(other.currentVendorIndex, currentVendorIndex) || other.currentVendorIndex == currentVendorIndex)&&(identical(other.currentVideoIndex, currentVideoIndex) || other.currentVideoIndex == currentVideoIndex)&&(identical(other.isPlaying, isPlaying) || other.isPlaying == isPlaying)&&(identical(other.playbackSpeed, playbackSpeed) || other.playbackSpeed == playbackSpeed)&&(identical(other.position, position) || other.position == position)&&(identical(other.duration, duration) || other.duration == duration)&&(identical(other.buffered, buffered) || other.buffered == buffered)&&(identical(other.historyPosition, historyPosition) || other.historyPosition == historyPosition)&&(identical(other.isBuffering, isBuffering) || other.isBuffering == isBuffering)&&(identical(other.isFullScreen, isFullScreen) || other.isFullScreen == isFullScreen)&&(identical(other.videoAspectRatio, videoAspectRatio) || other.videoAspectRatio == videoAspectRatio)&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&(identical(other.isFastForwarding, isFastForwarding) || other.isFastForwarding == isFastForwarding)&&(identical(other.showSeekPreview, showSeekPreview) || other.showSeekPreview == showSeekPreview)&&(identical(other.showRefresh, showRefresh) || other.showRefresh == showRefresh)&&(identical(other.showVideoLoading, showVideoLoading) || other.showVideoLoading == showVideoLoading)&&(identical(other.isPreloading, isPreloading) || other.isPreloading == isPreloading)&&(identical(other.preloadComplete, preloadComplete) || other.preloadComplete == preloadComplete)&&(identical(other.seekPos, seekPos) || other.seekPos == seekPos)&&(identical(other.hasController, hasController) || other.hasController == hasController));
}


@override
int get hashCode => Object.hashAll([runtimeType,siteForSave,videoForSave,const DeepCollectionEquality().hash(playUrlsMap),const DeepCollectionEquality().hash(playUrlList),currentUrl,currentVendorIndex,currentVideoIndex,isPlaying,playbackSpeed,position,duration,buffered,historyPosition,isBuffering,isFullScreen,videoAspectRatio,isLoading,errorMessage,isFastForwarding,showSeekPreview,showRefresh,showVideoLoading,isPreloading,preloadComplete,seekPos,hasController]);

@override
String toString() {
  return 'PlayState(siteForSave: $siteForSave, videoForSave: $videoForSave, playUrlsMap: $playUrlsMap, playUrlList: $playUrlList, currentUrl: $currentUrl, currentVendorIndex: $currentVendorIndex, currentVideoIndex: $currentVideoIndex, isPlaying: $isPlaying, playbackSpeed: $playbackSpeed, position: $position, duration: $duration, buffered: $buffered, historyPosition: $historyPosition, isBuffering: $isBuffering, isFullScreen: $isFullScreen, videoAspectRatio: $videoAspectRatio, isLoading: $isLoading, errorMessage: $errorMessage, isFastForwarding: $isFastForwarding, showSeekPreview: $showSeekPreview, showRefresh: $showRefresh, showVideoLoading: $showVideoLoading, isPreloading: $isPreloading, preloadComplete: $preloadComplete, seekPos: $seekPos, hasController: $hasController)';
}


}

/// @nodoc
abstract mixin class $PlayStateCopyWith<$Res>  {
  factory $PlayStateCopyWith(PlayState value, $Res Function(PlayState) _then) = _$PlayStateCopyWithImpl;
@useResult
$Res call({
 Site? siteForSave, Video? videoForSave, Map<String, List<PlayUrl>> playUrlsMap, List<PlayUrl> playUrlList, PlayUrl? currentUrl, int currentVendorIndex, int currentVideoIndex, bool isPlaying, double playbackSpeed, Duration position, Duration duration, Duration buffered, Duration historyPosition, bool isBuffering, bool isFullScreen, double videoAspectRatio, bool isLoading, String errorMessage, bool isFastForwarding, bool showSeekPreview, bool showRefresh, bool showVideoLoading, bool isPreloading, bool preloadComplete, double seekPos, bool hasController
});


$SiteCopyWith<$Res>? get siteForSave;

}
/// @nodoc
class _$PlayStateCopyWithImpl<$Res>
    implements $PlayStateCopyWith<$Res> {
  _$PlayStateCopyWithImpl(this._self, this._then);

  final PlayState _self;
  final $Res Function(PlayState) _then;

/// Create a copy of PlayState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? siteForSave = freezed,Object? videoForSave = freezed,Object? playUrlsMap = null,Object? playUrlList = null,Object? currentUrl = freezed,Object? currentVendorIndex = null,Object? currentVideoIndex = null,Object? isPlaying = null,Object? playbackSpeed = null,Object? position = null,Object? duration = null,Object? buffered = null,Object? historyPosition = null,Object? isBuffering = null,Object? isFullScreen = null,Object? videoAspectRatio = null,Object? isLoading = null,Object? errorMessage = null,Object? isFastForwarding = null,Object? showSeekPreview = null,Object? showRefresh = null,Object? showVideoLoading = null,Object? isPreloading = null,Object? preloadComplete = null,Object? seekPos = null,Object? hasController = null,}) {
  return _then(_self.copyWith(
siteForSave: freezed == siteForSave ? _self.siteForSave : siteForSave // ignore: cast_nullable_to_non_nullable
as Site?,videoForSave: freezed == videoForSave ? _self.videoForSave : videoForSave // ignore: cast_nullable_to_non_nullable
as Video?,playUrlsMap: null == playUrlsMap ? _self.playUrlsMap : playUrlsMap // ignore: cast_nullable_to_non_nullable
as Map<String, List<PlayUrl>>,playUrlList: null == playUrlList ? _self.playUrlList : playUrlList // ignore: cast_nullable_to_non_nullable
as List<PlayUrl>,currentUrl: freezed == currentUrl ? _self.currentUrl : currentUrl // ignore: cast_nullable_to_non_nullable
as PlayUrl?,currentVendorIndex: null == currentVendorIndex ? _self.currentVendorIndex : currentVendorIndex // ignore: cast_nullable_to_non_nullable
as int,currentVideoIndex: null == currentVideoIndex ? _self.currentVideoIndex : currentVideoIndex // ignore: cast_nullable_to_non_nullable
as int,isPlaying: null == isPlaying ? _self.isPlaying : isPlaying // ignore: cast_nullable_to_non_nullable
as bool,playbackSpeed: null == playbackSpeed ? _self.playbackSpeed : playbackSpeed // ignore: cast_nullable_to_non_nullable
as double,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as Duration,duration: null == duration ? _self.duration : duration // ignore: cast_nullable_to_non_nullable
as Duration,buffered: null == buffered ? _self.buffered : buffered // ignore: cast_nullable_to_non_nullable
as Duration,historyPosition: null == historyPosition ? _self.historyPosition : historyPosition // ignore: cast_nullable_to_non_nullable
as Duration,isBuffering: null == isBuffering ? _self.isBuffering : isBuffering // ignore: cast_nullable_to_non_nullable
as bool,isFullScreen: null == isFullScreen ? _self.isFullScreen : isFullScreen // ignore: cast_nullable_to_non_nullable
as bool,videoAspectRatio: null == videoAspectRatio ? _self.videoAspectRatio : videoAspectRatio // ignore: cast_nullable_to_non_nullable
as double,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,errorMessage: null == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String,isFastForwarding: null == isFastForwarding ? _self.isFastForwarding : isFastForwarding // ignore: cast_nullable_to_non_nullable
as bool,showSeekPreview: null == showSeekPreview ? _self.showSeekPreview : showSeekPreview // ignore: cast_nullable_to_non_nullable
as bool,showRefresh: null == showRefresh ? _self.showRefresh : showRefresh // ignore: cast_nullable_to_non_nullable
as bool,showVideoLoading: null == showVideoLoading ? _self.showVideoLoading : showVideoLoading // ignore: cast_nullable_to_non_nullable
as bool,isPreloading: null == isPreloading ? _self.isPreloading : isPreloading // ignore: cast_nullable_to_non_nullable
as bool,preloadComplete: null == preloadComplete ? _self.preloadComplete : preloadComplete // ignore: cast_nullable_to_non_nullable
as bool,seekPos: null == seekPos ? _self.seekPos : seekPos // ignore: cast_nullable_to_non_nullable
as double,hasController: null == hasController ? _self.hasController : hasController // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of PlayState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SiteCopyWith<$Res>? get siteForSave {
    if (_self.siteForSave == null) {
    return null;
  }

  return $SiteCopyWith<$Res>(_self.siteForSave!, (value) {
    return _then(_self.copyWith(siteForSave: value));
  });
}
}


/// Adds pattern-matching-related methods to [PlayState].
extension PlayStatePatterns on PlayState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlayState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlayState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlayState value)  $default,){
final _that = this;
switch (_that) {
case _PlayState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlayState value)?  $default,){
final _that = this;
switch (_that) {
case _PlayState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Site? siteForSave,  Video? videoForSave,  Map<String, List<PlayUrl>> playUrlsMap,  List<PlayUrl> playUrlList,  PlayUrl? currentUrl,  int currentVendorIndex,  int currentVideoIndex,  bool isPlaying,  double playbackSpeed,  Duration position,  Duration duration,  Duration buffered,  Duration historyPosition,  bool isBuffering,  bool isFullScreen,  double videoAspectRatio,  bool isLoading,  String errorMessage,  bool isFastForwarding,  bool showSeekPreview,  bool showRefresh,  bool showVideoLoading,  bool isPreloading,  bool preloadComplete,  double seekPos,  bool hasController)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlayState() when $default != null:
return $default(_that.siteForSave,_that.videoForSave,_that.playUrlsMap,_that.playUrlList,_that.currentUrl,_that.currentVendorIndex,_that.currentVideoIndex,_that.isPlaying,_that.playbackSpeed,_that.position,_that.duration,_that.buffered,_that.historyPosition,_that.isBuffering,_that.isFullScreen,_that.videoAspectRatio,_that.isLoading,_that.errorMessage,_that.isFastForwarding,_that.showSeekPreview,_that.showRefresh,_that.showVideoLoading,_that.isPreloading,_that.preloadComplete,_that.seekPos,_that.hasController);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Site? siteForSave,  Video? videoForSave,  Map<String, List<PlayUrl>> playUrlsMap,  List<PlayUrl> playUrlList,  PlayUrl? currentUrl,  int currentVendorIndex,  int currentVideoIndex,  bool isPlaying,  double playbackSpeed,  Duration position,  Duration duration,  Duration buffered,  Duration historyPosition,  bool isBuffering,  bool isFullScreen,  double videoAspectRatio,  bool isLoading,  String errorMessage,  bool isFastForwarding,  bool showSeekPreview,  bool showRefresh,  bool showVideoLoading,  bool isPreloading,  bool preloadComplete,  double seekPos,  bool hasController)  $default,) {final _that = this;
switch (_that) {
case _PlayState():
return $default(_that.siteForSave,_that.videoForSave,_that.playUrlsMap,_that.playUrlList,_that.currentUrl,_that.currentVendorIndex,_that.currentVideoIndex,_that.isPlaying,_that.playbackSpeed,_that.position,_that.duration,_that.buffered,_that.historyPosition,_that.isBuffering,_that.isFullScreen,_that.videoAspectRatio,_that.isLoading,_that.errorMessage,_that.isFastForwarding,_that.showSeekPreview,_that.showRefresh,_that.showVideoLoading,_that.isPreloading,_that.preloadComplete,_that.seekPos,_that.hasController);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Site? siteForSave,  Video? videoForSave,  Map<String, List<PlayUrl>> playUrlsMap,  List<PlayUrl> playUrlList,  PlayUrl? currentUrl,  int currentVendorIndex,  int currentVideoIndex,  bool isPlaying,  double playbackSpeed,  Duration position,  Duration duration,  Duration buffered,  Duration historyPosition,  bool isBuffering,  bool isFullScreen,  double videoAspectRatio,  bool isLoading,  String errorMessage,  bool isFastForwarding,  bool showSeekPreview,  bool showRefresh,  bool showVideoLoading,  bool isPreloading,  bool preloadComplete,  double seekPos,  bool hasController)?  $default,) {final _that = this;
switch (_that) {
case _PlayState() when $default != null:
return $default(_that.siteForSave,_that.videoForSave,_that.playUrlsMap,_that.playUrlList,_that.currentUrl,_that.currentVendorIndex,_that.currentVideoIndex,_that.isPlaying,_that.playbackSpeed,_that.position,_that.duration,_that.buffered,_that.historyPosition,_that.isBuffering,_that.isFullScreen,_that.videoAspectRatio,_that.isLoading,_that.errorMessage,_that.isFastForwarding,_that.showSeekPreview,_that.showRefresh,_that.showVideoLoading,_that.isPreloading,_that.preloadComplete,_that.seekPos,_that.hasController);case _:
  return null;

}
}

}

/// @nodoc


class _PlayState implements PlayState {
  const _PlayState({this.siteForSave, this.videoForSave, final  Map<String, List<PlayUrl>> playUrlsMap = const {}, final  List<PlayUrl> playUrlList = const [], this.currentUrl, this.currentVendorIndex = 0, this.currentVideoIndex = 0, this.isPlaying = false, this.playbackSpeed = 1.0, this.position = Duration.zero, this.duration = Duration.zero, this.buffered = Duration.zero, this.historyPosition = Duration.zero, this.isBuffering = false, this.isFullScreen = false, this.videoAspectRatio = 16 / 9, this.isLoading = false, this.errorMessage = '', this.isFastForwarding = false, this.showSeekPreview = false, this.showRefresh = false, this.showVideoLoading = false, this.isPreloading = false, this.preloadComplete = false, this.seekPos = -1.0, this.hasController = false}): _playUrlsMap = playUrlsMap,_playUrlList = playUrlList;
  

@override final  Site? siteForSave;
@override final  Video? videoForSave;
 final  Map<String, List<PlayUrl>> _playUrlsMap;
@override@JsonKey() Map<String, List<PlayUrl>> get playUrlsMap {
  if (_playUrlsMap is EqualUnmodifiableMapView) return _playUrlsMap;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_playUrlsMap);
}

 final  List<PlayUrl> _playUrlList;
@override@JsonKey() List<PlayUrl> get playUrlList {
  if (_playUrlList is EqualUnmodifiableListView) return _playUrlList;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_playUrlList);
}

@override final  PlayUrl? currentUrl;
@override@JsonKey() final  int currentVendorIndex;
@override@JsonKey() final  int currentVideoIndex;
@override@JsonKey() final  bool isPlaying;
@override@JsonKey() final  double playbackSpeed;
@override@JsonKey() final  Duration position;
@override@JsonKey() final  Duration duration;
@override@JsonKey() final  Duration buffered;
@override@JsonKey() final  Duration historyPosition;
@override@JsonKey() final  bool isBuffering;
@override@JsonKey() final  bool isFullScreen;
/// 视频原始宽高比（来自播放器回调）；未知时按 16:9
@override@JsonKey() final  double videoAspectRatio;
@override@JsonKey() final  bool isLoading;
@override@JsonKey() final  String errorMessage;
@override@JsonKey() final  bool isFastForwarding;
@override@JsonKey() final  bool showSeekPreview;
@override@JsonKey() final  bool showRefresh;
@override@JsonKey() final  bool showVideoLoading;
@override@JsonKey() final  bool isPreloading;
@override@JsonKey() final  bool preloadComplete;
@override@JsonKey() final  double seekPos;
/// controller 对象已创建（可挂载 NativeVideoPlayer），不等于 initialize 完成
@override@JsonKey() final  bool hasController;

/// Create a copy of PlayState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlayStateCopyWith<_PlayState> get copyWith => __$PlayStateCopyWithImpl<_PlayState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlayState&&(identical(other.siteForSave, siteForSave) || other.siteForSave == siteForSave)&&(identical(other.videoForSave, videoForSave) || other.videoForSave == videoForSave)&&const DeepCollectionEquality().equals(other._playUrlsMap, _playUrlsMap)&&const DeepCollectionEquality().equals(other._playUrlList, _playUrlList)&&(identical(other.currentUrl, currentUrl) || other.currentUrl == currentUrl)&&(identical(other.currentVendorIndex, currentVendorIndex) || other.currentVendorIndex == currentVendorIndex)&&(identical(other.currentVideoIndex, currentVideoIndex) || other.currentVideoIndex == currentVideoIndex)&&(identical(other.isPlaying, isPlaying) || other.isPlaying == isPlaying)&&(identical(other.playbackSpeed, playbackSpeed) || other.playbackSpeed == playbackSpeed)&&(identical(other.position, position) || other.position == position)&&(identical(other.duration, duration) || other.duration == duration)&&(identical(other.buffered, buffered) || other.buffered == buffered)&&(identical(other.historyPosition, historyPosition) || other.historyPosition == historyPosition)&&(identical(other.isBuffering, isBuffering) || other.isBuffering == isBuffering)&&(identical(other.isFullScreen, isFullScreen) || other.isFullScreen == isFullScreen)&&(identical(other.videoAspectRatio, videoAspectRatio) || other.videoAspectRatio == videoAspectRatio)&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&(identical(other.isFastForwarding, isFastForwarding) || other.isFastForwarding == isFastForwarding)&&(identical(other.showSeekPreview, showSeekPreview) || other.showSeekPreview == showSeekPreview)&&(identical(other.showRefresh, showRefresh) || other.showRefresh == showRefresh)&&(identical(other.showVideoLoading, showVideoLoading) || other.showVideoLoading == showVideoLoading)&&(identical(other.isPreloading, isPreloading) || other.isPreloading == isPreloading)&&(identical(other.preloadComplete, preloadComplete) || other.preloadComplete == preloadComplete)&&(identical(other.seekPos, seekPos) || other.seekPos == seekPos)&&(identical(other.hasController, hasController) || other.hasController == hasController));
}


@override
int get hashCode => Object.hashAll([runtimeType,siteForSave,videoForSave,const DeepCollectionEquality().hash(_playUrlsMap),const DeepCollectionEquality().hash(_playUrlList),currentUrl,currentVendorIndex,currentVideoIndex,isPlaying,playbackSpeed,position,duration,buffered,historyPosition,isBuffering,isFullScreen,videoAspectRatio,isLoading,errorMessage,isFastForwarding,showSeekPreview,showRefresh,showVideoLoading,isPreloading,preloadComplete,seekPos,hasController]);

@override
String toString() {
  return 'PlayState(siteForSave: $siteForSave, videoForSave: $videoForSave, playUrlsMap: $playUrlsMap, playUrlList: $playUrlList, currentUrl: $currentUrl, currentVendorIndex: $currentVendorIndex, currentVideoIndex: $currentVideoIndex, isPlaying: $isPlaying, playbackSpeed: $playbackSpeed, position: $position, duration: $duration, buffered: $buffered, historyPosition: $historyPosition, isBuffering: $isBuffering, isFullScreen: $isFullScreen, videoAspectRatio: $videoAspectRatio, isLoading: $isLoading, errorMessage: $errorMessage, isFastForwarding: $isFastForwarding, showSeekPreview: $showSeekPreview, showRefresh: $showRefresh, showVideoLoading: $showVideoLoading, isPreloading: $isPreloading, preloadComplete: $preloadComplete, seekPos: $seekPos, hasController: $hasController)';
}


}

/// @nodoc
abstract mixin class _$PlayStateCopyWith<$Res> implements $PlayStateCopyWith<$Res> {
  factory _$PlayStateCopyWith(_PlayState value, $Res Function(_PlayState) _then) = __$PlayStateCopyWithImpl;
@override @useResult
$Res call({
 Site? siteForSave, Video? videoForSave, Map<String, List<PlayUrl>> playUrlsMap, List<PlayUrl> playUrlList, PlayUrl? currentUrl, int currentVendorIndex, int currentVideoIndex, bool isPlaying, double playbackSpeed, Duration position, Duration duration, Duration buffered, Duration historyPosition, bool isBuffering, bool isFullScreen, double videoAspectRatio, bool isLoading, String errorMessage, bool isFastForwarding, bool showSeekPreview, bool showRefresh, bool showVideoLoading, bool isPreloading, bool preloadComplete, double seekPos, bool hasController
});


@override $SiteCopyWith<$Res>? get siteForSave;

}
/// @nodoc
class __$PlayStateCopyWithImpl<$Res>
    implements _$PlayStateCopyWith<$Res> {
  __$PlayStateCopyWithImpl(this._self, this._then);

  final _PlayState _self;
  final $Res Function(_PlayState) _then;

/// Create a copy of PlayState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? siteForSave = freezed,Object? videoForSave = freezed,Object? playUrlsMap = null,Object? playUrlList = null,Object? currentUrl = freezed,Object? currentVendorIndex = null,Object? currentVideoIndex = null,Object? isPlaying = null,Object? playbackSpeed = null,Object? position = null,Object? duration = null,Object? buffered = null,Object? historyPosition = null,Object? isBuffering = null,Object? isFullScreen = null,Object? videoAspectRatio = null,Object? isLoading = null,Object? errorMessage = null,Object? isFastForwarding = null,Object? showSeekPreview = null,Object? showRefresh = null,Object? showVideoLoading = null,Object? isPreloading = null,Object? preloadComplete = null,Object? seekPos = null,Object? hasController = null,}) {
  return _then(_PlayState(
siteForSave: freezed == siteForSave ? _self.siteForSave : siteForSave // ignore: cast_nullable_to_non_nullable
as Site?,videoForSave: freezed == videoForSave ? _self.videoForSave : videoForSave // ignore: cast_nullable_to_non_nullable
as Video?,playUrlsMap: null == playUrlsMap ? _self._playUrlsMap : playUrlsMap // ignore: cast_nullable_to_non_nullable
as Map<String, List<PlayUrl>>,playUrlList: null == playUrlList ? _self._playUrlList : playUrlList // ignore: cast_nullable_to_non_nullable
as List<PlayUrl>,currentUrl: freezed == currentUrl ? _self.currentUrl : currentUrl // ignore: cast_nullable_to_non_nullable
as PlayUrl?,currentVendorIndex: null == currentVendorIndex ? _self.currentVendorIndex : currentVendorIndex // ignore: cast_nullable_to_non_nullable
as int,currentVideoIndex: null == currentVideoIndex ? _self.currentVideoIndex : currentVideoIndex // ignore: cast_nullable_to_non_nullable
as int,isPlaying: null == isPlaying ? _self.isPlaying : isPlaying // ignore: cast_nullable_to_non_nullable
as bool,playbackSpeed: null == playbackSpeed ? _self.playbackSpeed : playbackSpeed // ignore: cast_nullable_to_non_nullable
as double,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as Duration,duration: null == duration ? _self.duration : duration // ignore: cast_nullable_to_non_nullable
as Duration,buffered: null == buffered ? _self.buffered : buffered // ignore: cast_nullable_to_non_nullable
as Duration,historyPosition: null == historyPosition ? _self.historyPosition : historyPosition // ignore: cast_nullable_to_non_nullable
as Duration,isBuffering: null == isBuffering ? _self.isBuffering : isBuffering // ignore: cast_nullable_to_non_nullable
as bool,isFullScreen: null == isFullScreen ? _self.isFullScreen : isFullScreen // ignore: cast_nullable_to_non_nullable
as bool,videoAspectRatio: null == videoAspectRatio ? _self.videoAspectRatio : videoAspectRatio // ignore: cast_nullable_to_non_nullable
as double,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,errorMessage: null == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String,isFastForwarding: null == isFastForwarding ? _self.isFastForwarding : isFastForwarding // ignore: cast_nullable_to_non_nullable
as bool,showSeekPreview: null == showSeekPreview ? _self.showSeekPreview : showSeekPreview // ignore: cast_nullable_to_non_nullable
as bool,showRefresh: null == showRefresh ? _self.showRefresh : showRefresh // ignore: cast_nullable_to_non_nullable
as bool,showVideoLoading: null == showVideoLoading ? _self.showVideoLoading : showVideoLoading // ignore: cast_nullable_to_non_nullable
as bool,isPreloading: null == isPreloading ? _self.isPreloading : isPreloading // ignore: cast_nullable_to_non_nullable
as bool,preloadComplete: null == preloadComplete ? _self.preloadComplete : preloadComplete // ignore: cast_nullable_to_non_nullable
as bool,seekPos: null == seekPos ? _self.seekPos : seekPos // ignore: cast_nullable_to_non_nullable
as double,hasController: null == hasController ? _self.hasController : hasController // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of PlayState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SiteCopyWith<$Res>? get siteForSave {
    if (_self.siteForSave == null) {
    return null;
  }

  return $SiteCopyWith<$Res>(_self.siteForSave!, (value) {
    return _then(_self.copyWith(siteForSave: value));
  });
}
}

// dart format on
