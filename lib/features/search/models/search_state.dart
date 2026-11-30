import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:vee/core/models/hot_item.dart';

part 'search_state.freezed.dart';

@freezed
abstract class SearchState with _$SearchState {
  const factory SearchState({
    @Default([]) List<String> searchHistories,
    @Default([]) List<HotItem> hotList,
  }) = _SearchState;
}
