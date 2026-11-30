import 'package:vee/core/models/category.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/features/home/models/category_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'category_state_provider.g.dart';

@riverpod
class CategoryStateNotifier extends _$CategoryStateNotifier {
  @override
  CategoryState build() {
    return const CategoryState();
  }

  /// 根据站点加载分类
  /// [site] 站点
  void loadCategoriesBySite(Site site) {
    List<Category> categories = [];

    switch (site.key) {
      case 'douban':
        categories.add(const Category(id: "hot_gaia", name: "热门电影"));
        categories.add(const Category(id: "tv_hot", name: "热播剧集"));
        categories.add(const Category(id: "show_hot", name: "热播综艺"));
        categories.add(const Category(id: "tv", name: "电视筛选"));
        categories.add(const Category(id: "movie", name: "电影筛选"));
        categories.add(const Category(id: "rank_list_movie", name: "电影榜单"));
        categories.add(const Category(id: "rank_list_tv", name: "电视剧榜单"));
        break;
      default:
        if (site.catnml.isNotEmpty) {
          categories.addAll(site.catnml);
        }
        if (site.catPrivate.isNotEmpty) {
          categories.addAll(site.catPrivate);
        }
        break;
    }
    if (categories.isEmpty) {
      state = CategoryState(categories: const [], currentSite: site);
      return;
    }

    final selectedCategory = categories.first;

    state = CategoryState(
      categories: categories,
      currentSite: site,
      selected: selectedCategory,
    );
  }

  /// 切换视频分类
  /// [newCategory] 视频分类
  void changeCategory(Category newCategory) {
    final currentState = state;
    if (currentState.currentSite == null) return;

    state = currentState.copyWith(selected: newCategory);
  }
}
