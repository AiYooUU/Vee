import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:vee/core/models/category.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';

part 'video_state.freezed.dart';

@freezed
abstract class VideoState with _$VideoState {
  const factory VideoState({
    @Default(true) bool isLoading,
    @Default(true) bool canLoadMore,
    @Default([]) List<Video> videos,
    String? error,
    Site? currentSite,
    Category? currentCategory,
    @Default(2) int currentPage,
  }) = _VideoState;
}
