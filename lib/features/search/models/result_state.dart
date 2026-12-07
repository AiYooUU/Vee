import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';

part 'result_state.freezed.dart';

@freezed
abstract class ResultState with _$ResultState {
  const factory ResultState({
    @Default([]) List<SearchItem> resultList,
    @Default(false) bool isImageMode,
    @Default(false) bool isLoading,
  }) = _ResultState;
}

class SearchItem {
  final Site site;
  final Video video;

  const SearchItem({required this.site, required this.video});
}
