import 'package:freezed_annotation/freezed_annotation.dart';

part 'category.freezed.dart';
part 'category.g.dart';

@freezed
abstract class Category with _$Category {
  const Category._();

  const factory Category({
    required String id, // 站源ID
    required String name, // 站源名称
    /// 第 1 页地址，支持 `{base}` `{id}`。空则用站源 `categoryUrl` / `homeUrl`。
    @Default('') String url,

    /// 第 2 页及以后，支持 `{base}` `{id}` `{page}` `{-page}` `{/page}`。
    @Default('') String pageUrl,

    /// 子分类（CMS `type_pid != 0`）；非空时顶栏显示三角并可展开。
    @Default(<Category>[]) List<Category> children,
  }) = _Category;

  /// 线路 JSON 里分类 id 经常是数字，不能 `as String`。
  factory Category.fromJson(Map<String, dynamic> json) => Category(
        id: '${json['id'] ?? ''}',
        name: '${json['name'] ?? ''}',
        url: json['url']?.toString() ?? '',
        pageUrl: json['pageUrl']?.toString() ?? '',
        children: _readChildren(json['children']),
      );

  bool get hasChildren => children.isNotEmpty;

  /// 自身或任一子分类匹配 [other]（按 id）。
  bool containsCategory(Category? other) {
    if (other == null) return false;
    if (id == other.id) return true;
    return children.any((c) => c.id == other.id);
  }

  /// 若 [selected] 是本分类的子项，返回该子项，否则 null。
  Category? selectedChild(Category? selected) {
    if (selected == null || !hasChildren) return null;
    for (final child in children) {
      if (child.id == selected.id) return child;
    }
    return null;
  }

  /// 可点选拉片的叶子：有子项的一级只作分组标题（手机三角展开 / TV 展平条）。
  static List<Category> browseLeaves(List<Category> roots) {
    final out = <Category>[];
    for (final root in roots) {
      if (root.hasChildren) {
        out.addAll(root.children);
      } else {
        out.add(root);
      }
    }
    return out;
  }

  /// 默认选中：优先第一个叶子，避免落在「仅作标题」的一级分类上。
  static Category? firstBrowsable(List<Category> roots) {
    final leaves = browseLeaves(roots);
    return leaves.isEmpty ? null : leaves.first;
  }
}

List<Category> _readChildren(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final e in raw)
      if (e is Map)
        Category.fromJson(Map<String, dynamic>.from(e)),
  ];
}

@freezed
abstract class Categories with _$Categories {
  const factory Categories({@Default([]) List<Category> categories}) =
      _Categories;

  factory Categories.fromJson(Map<String, dynamic> json) =>
      _$CategoriesFromJson(json);
}
