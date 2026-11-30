import 'package:freezed_annotation/freezed_annotation.dart';

part 'category.freezed.dart';
part 'category.g.dart';

@freezed
abstract class Category with _$Category {
  const factory Category({
    required String id, // 站源ID
    required String name, // 站源名称
    /// 第 1 页地址，支持 `{base}` `{id}`。空则用站源 `categoryUrl` / `homeUrl`。
    @Default('') String url,

    /// 第 2 页及以后，支持 `{base}` `{id}` `{page}` `{-page}` `{/page}`。
    @Default('') String pageUrl,
  }) = _Category;

  /// 线路 JSON 里分类 id 经常是数字，不能 `as String`。
  factory Category.fromJson(Map<String, dynamic> json) => Category(
        id: '${json['id'] ?? ''}',
        name: '${json['name'] ?? ''}',
        url: json['url']?.toString() ?? '',
        pageUrl: json['pageUrl']?.toString() ?? '',
      );
}

@freezed
abstract class Categories with _$Categories {
  const factory Categories({@Default([]) List<Category> categories}) =
      _Categories;

  factory Categories.fromJson(Map<String, dynamic> json) =>
      _$CategoriesFromJson(json);
}
