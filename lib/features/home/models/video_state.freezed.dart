// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'video_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$VideoState {

 bool get isLoading; bool get canLoadMore; List<Video> get videos; String? get error; Site? get currentSite; Category? get currentCategory; int get currentPage;
/// Create a copy of VideoState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VideoStateCopyWith<VideoState> get copyWith => _$VideoStateCopyWithImpl<VideoState>(this as VideoState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VideoState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.canLoadMore, canLoadMore) || other.canLoadMore == canLoadMore)&&const DeepCollectionEquality().equals(other.videos, videos)&&(identical(other.error, error) || other.error == error)&&(identical(other.currentSite, currentSite) || other.currentSite == currentSite)&&(identical(other.currentCategory, currentCategory) || other.currentCategory == currentCategory)&&(identical(other.currentPage, currentPage) || other.currentPage == currentPage));
}


@override
int get hashCode => Object.hash(runtimeType,isLoading,canLoadMore,const DeepCollectionEquality().hash(videos),error,currentSite,currentCategory,currentPage);

@override
String toString() {
  return 'VideoState(isLoading: $isLoading, canLoadMore: $canLoadMore, videos: $videos, error: $error, currentSite: $currentSite, currentCategory: $currentCategory, currentPage: $currentPage)';
}


}

/// @nodoc
abstract mixin class $VideoStateCopyWith<$Res>  {
  factory $VideoStateCopyWith(VideoState value, $Res Function(VideoState) _then) = _$VideoStateCopyWithImpl;
@useResult
$Res call({
 bool isLoading, bool canLoadMore, List<Video> videos, String? error, Site? currentSite, Category? currentCategory, int currentPage
});


$SiteCopyWith<$Res>? get currentSite;$CategoryCopyWith<$Res>? get currentCategory;

}
/// @nodoc
class _$VideoStateCopyWithImpl<$Res>
    implements $VideoStateCopyWith<$Res> {
  _$VideoStateCopyWithImpl(this._self, this._then);

  final VideoState _self;
  final $Res Function(VideoState) _then;

/// Create a copy of VideoState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLoading = null,Object? canLoadMore = null,Object? videos = null,Object? error = freezed,Object? currentSite = freezed,Object? currentCategory = freezed,Object? currentPage = null,}) {
  return _then(_self.copyWith(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,canLoadMore: null == canLoadMore ? _self.canLoadMore : canLoadMore // ignore: cast_nullable_to_non_nullable
as bool,videos: null == videos ? _self.videos : videos // ignore: cast_nullable_to_non_nullable
as List<Video>,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,currentSite: freezed == currentSite ? _self.currentSite : currentSite // ignore: cast_nullable_to_non_nullable
as Site?,currentCategory: freezed == currentCategory ? _self.currentCategory : currentCategory // ignore: cast_nullable_to_non_nullable
as Category?,currentPage: null == currentPage ? _self.currentPage : currentPage // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of VideoState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SiteCopyWith<$Res>? get currentSite {
    if (_self.currentSite == null) {
    return null;
  }

  return $SiteCopyWith<$Res>(_self.currentSite!, (value) {
    return _then(_self.copyWith(currentSite: value));
  });
}/// Create a copy of VideoState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CategoryCopyWith<$Res>? get currentCategory {
    if (_self.currentCategory == null) {
    return null;
  }

  return $CategoryCopyWith<$Res>(_self.currentCategory!, (value) {
    return _then(_self.copyWith(currentCategory: value));
  });
}
}


/// Adds pattern-matching-related methods to [VideoState].
extension VideoStatePatterns on VideoState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VideoState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VideoState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VideoState value)  $default,){
final _that = this;
switch (_that) {
case _VideoState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VideoState value)?  $default,){
final _that = this;
switch (_that) {
case _VideoState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLoading,  bool canLoadMore,  List<Video> videos,  String? error,  Site? currentSite,  Category? currentCategory,  int currentPage)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VideoState() when $default != null:
return $default(_that.isLoading,_that.canLoadMore,_that.videos,_that.error,_that.currentSite,_that.currentCategory,_that.currentPage);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLoading,  bool canLoadMore,  List<Video> videos,  String? error,  Site? currentSite,  Category? currentCategory,  int currentPage)  $default,) {final _that = this;
switch (_that) {
case _VideoState():
return $default(_that.isLoading,_that.canLoadMore,_that.videos,_that.error,_that.currentSite,_that.currentCategory,_that.currentPage);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLoading,  bool canLoadMore,  List<Video> videos,  String? error,  Site? currentSite,  Category? currentCategory,  int currentPage)?  $default,) {final _that = this;
switch (_that) {
case _VideoState() when $default != null:
return $default(_that.isLoading,_that.canLoadMore,_that.videos,_that.error,_that.currentSite,_that.currentCategory,_that.currentPage);case _:
  return null;

}
}

}

/// @nodoc


class _VideoState implements VideoState {
  const _VideoState({this.isLoading = true, this.canLoadMore = true, final  List<Video> videos = const [], this.error, this.currentSite, this.currentCategory, this.currentPage = 2}): _videos = videos;
  

@override@JsonKey() final  bool isLoading;
@override@JsonKey() final  bool canLoadMore;
 final  List<Video> _videos;
@override@JsonKey() List<Video> get videos {
  if (_videos is EqualUnmodifiableListView) return _videos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_videos);
}

@override final  String? error;
@override final  Site? currentSite;
@override final  Category? currentCategory;
@override@JsonKey() final  int currentPage;

/// Create a copy of VideoState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VideoStateCopyWith<_VideoState> get copyWith => __$VideoStateCopyWithImpl<_VideoState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _VideoState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.canLoadMore, canLoadMore) || other.canLoadMore == canLoadMore)&&const DeepCollectionEquality().equals(other._videos, _videos)&&(identical(other.error, error) || other.error == error)&&(identical(other.currentSite, currentSite) || other.currentSite == currentSite)&&(identical(other.currentCategory, currentCategory) || other.currentCategory == currentCategory)&&(identical(other.currentPage, currentPage) || other.currentPage == currentPage));
}


@override
int get hashCode => Object.hash(runtimeType,isLoading,canLoadMore,const DeepCollectionEquality().hash(_videos),error,currentSite,currentCategory,currentPage);

@override
String toString() {
  return 'VideoState(isLoading: $isLoading, canLoadMore: $canLoadMore, videos: $videos, error: $error, currentSite: $currentSite, currentCategory: $currentCategory, currentPage: $currentPage)';
}


}

/// @nodoc
abstract mixin class _$VideoStateCopyWith<$Res> implements $VideoStateCopyWith<$Res> {
  factory _$VideoStateCopyWith(_VideoState value, $Res Function(_VideoState) _then) = __$VideoStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLoading, bool canLoadMore, List<Video> videos, String? error, Site? currentSite, Category? currentCategory, int currentPage
});


@override $SiteCopyWith<$Res>? get currentSite;@override $CategoryCopyWith<$Res>? get currentCategory;

}
/// @nodoc
class __$VideoStateCopyWithImpl<$Res>
    implements _$VideoStateCopyWith<$Res> {
  __$VideoStateCopyWithImpl(this._self, this._then);

  final _VideoState _self;
  final $Res Function(_VideoState) _then;

/// Create a copy of VideoState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLoading = null,Object? canLoadMore = null,Object? videos = null,Object? error = freezed,Object? currentSite = freezed,Object? currentCategory = freezed,Object? currentPage = null,}) {
  return _then(_VideoState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,canLoadMore: null == canLoadMore ? _self.canLoadMore : canLoadMore // ignore: cast_nullable_to_non_nullable
as bool,videos: null == videos ? _self._videos : videos // ignore: cast_nullable_to_non_nullable
as List<Video>,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,currentSite: freezed == currentSite ? _self.currentSite : currentSite // ignore: cast_nullable_to_non_nullable
as Site?,currentCategory: freezed == currentCategory ? _self.currentCategory : currentCategory // ignore: cast_nullable_to_non_nullable
as Category?,currentPage: null == currentPage ? _self.currentPage : currentPage // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of VideoState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SiteCopyWith<$Res>? get currentSite {
    if (_self.currentSite == null) {
    return null;
  }

  return $SiteCopyWith<$Res>(_self.currentSite!, (value) {
    return _then(_self.copyWith(currentSite: value));
  });
}/// Create a copy of VideoState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CategoryCopyWith<$Res>? get currentCategory {
    if (_self.currentCategory == null) {
    return null;
  }

  return $CategoryCopyWith<$Res>(_self.currentCategory!, (value) {
    return _then(_self.copyWith(currentCategory: value));
  });
}
}

// dart format on
