import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:vee/core/models/site.dart';

part 'app_state.freezed.dart';

@freezed
abstract class AppState with _$AppState {
  const factory AppState({
    @Default([]) List<Site> siteList,
    String? snackBarMessage,
    @Default(3) int imageSize,

    /// 当前线路 JSON 的 wallpaper；用户自定义壁纸优先于它。
    @Default('') String catalogWallpaperUrl,
  }) = _AppState;
}
