import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/constants/const.dart';
import 'package:vee/core/models/hot_item.dart';
import 'package:vee/core/utils/db.dart';
import 'package:vee/core/utils/http.dart';
import 'package:vee/features/search/models/search_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'search_provider.g.dart';

@riverpod
class SearchNotifier extends _$SearchNotifier {
  @override
  Future<SearchState> build() async {
    // 获取搜索历史
    final searchHistories =
        DB().get<List<String>>(CacheKeys.searchHistories) ?? [];

    // 获取热搜列表
    final hotList = await _getHotList();

    return SearchState(searchHistories: searchHistories, hotList: hotList);
  }

  /// 获取热搜列表
  Future<List<HotItem>> _getHotList() async {
    try {
      final response = await Http().get(path: Const.hotTencent);
      return HotItems.fromJson(response.data).list;
    } catch (_) {
      return [];
    }
  }

  /// 追加搜索项目
  /// [item]
  void addSearchItem(String item) {
    final currentState = state.value;
    if (currentState == null) return;

    final updatedHistories = List<String>.from(currentState.searchHistories);
    if (!updatedHistories.contains(item)) {
      updatedHistories.insert(0, item);

      state = AsyncData(
        currentState.copyWith(searchHistories: updatedHistories),
      );
      DB().save(CacheKeys.searchHistories, updatedHistories);
    }
  }

  /// 删除搜索项目
  /// [item]
  void deleteSearchItem(String item) {
    final currentState = state.value;
    if (currentState == null) return;

    final updatedHistories = List<String>.from(currentState.searchHistories)
      ..remove(item);

    state = AsyncData(currentState.copyWith(searchHistories: updatedHistories));

    DB().save(CacheKeys.searchHistories, updatedHistories);
  }

  /// 清除所有历史记录
  void deleteAllSearchItem() {
    final currentState = state.value;
    if (currentState == null) return;

    state = AsyncData(currentState.copyWith(searchHistories: []));

    DB().remove(CacheKeys.searchHistories);
  }
}
