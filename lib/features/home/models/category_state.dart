import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:vee/core/models/category.dart';
import 'package:vee/core/models/site.dart';

part 'category_state.freezed.dart';

@freezed
abstract class CategoryState with _$CategoryState {
  const factory CategoryState({
    @Default([]) List<Category> categories,
    Category? selected,
    Site? currentSite,

    /// CMS 在线拉分类时为 true；此期间主页显示整体等待，不露出旧封面。
    @Default(false) bool isLoading,
  }) = _CategoryState;
}
