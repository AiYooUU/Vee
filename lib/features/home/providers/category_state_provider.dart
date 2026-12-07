import 'package:vee/core/models/category.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/spiders/spiders/cms.dart';
import 'package:vee/core/utils/spider_manager.dart';
import 'package:vee/features/home/models/category_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'category_state_provider.g.dart';

@riverpod
class CategoryStateNotifier extends _$CategoryStateNotifier {
  int _loadEpoch = 0;

  @override
  CategoryState build() {
    return const CategoryState();
  }

  /// 根据站点加载分类。
  ///
  /// `catnml` / `catPrivate` 任一写了就用配置（两者都有则拼接）。
  /// CMS 且两者都空时从 `?ac=list` 拉取（期间 [CategoryState.isLoading]）。
  Future<void> loadCategoriesBySite(Site site) async {
    final epoch = ++_loadEpoch;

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
        final configured = [...site.catnml, ...site.catPrivate];
        if (configured.isNotEmpty) {
          categories = configured;
        } else if (site.isCms) {
          state = CategoryState(
            categories: const [],
            currentSite: site,
            isLoading: true,
          );
          try {
            final spider = instance(site.spider, site);
            if (spider is Cms) {
              categories = await spider.fetchCategories();
            }
          } catch (_) {
            categories = const [Category(id: '/', name: '首页')];
          }
        }
        break;
    }

    if (epoch != _loadEpoch) return;

    if (categories.isEmpty) {
      state = CategoryState(categories: const [], currentSite: site);
      return;
    }

    state = CategoryState(
      categories: categories,
      currentSite: site,
      // 有子分类的一级只作展开标题；默认落到第一个可浏览叶子。
      selected: Category.firstBrowsable(categories) ?? categories.first,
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
