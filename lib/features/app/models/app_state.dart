import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:vee/core/models/site.dart';

part 'app_state.freezed.dart';

@freezed
abstract class AppState with _$AppState {
  const factory AppState({
    @Default([]) List<Site> siteList,
    String? snackBarMessage,
    @Default(3) int imageSize,
  }) = _AppState;
}
