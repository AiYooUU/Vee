import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import 'package:vee/core/enums/loading_size.dart';
import 'package:vee/core/enums/loading_type.dart';
import 'package:vee/core/models/hot_item.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/features/app/providers/app_state_provider.dart';
import 'package:vee/features/app/providers/nav_index_provider.dart';
import 'package:vee/features/search/providers/search_provider.dart';
import 'package:vee/route.dart';
import 'package:vee/shared/ui/v_dialog.dart';
import 'package:vee/shared/ui/v_toast.dart';
import 'package:vee/shared/widgets/app_empty_state.dart';
import 'package:vee/shared/widgets/app_scaffold.dart';
import 'package:vee/shared/widgets/app_section_card.dart';
import 'package:vee/shared/widgets/shape_loading.dart';

/// 与 [AppPage] IndexedStack 中 SearchPage 下标一致
const _kSearchTabIndex = 0;

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;

  Set<String> _selectedSiteKeys = {};

  /// 上一帧路由是否在栈顶，用于判断「从其它页返回」
  bool? _wasRouteCurrent;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _clearFocus() {
    if (_searchFocusNode.hasFocus) {
      _searchFocusNode.unfocus();
    }
  }

  void _syncSelectedSites(Set<String> searchableKeys) {
    final next = _selectedSiteKeys.intersection(searchableKeys);
    final resolved = next.isEmpty && searchableKeys.isNotEmpty
        ? Set<String>.from(searchableKeys)
        : next;
    if (!_setEquals(resolved, _selectedSiteKeys)) {
      setState(() => _selectedSiteKeys = resolved);
    }
  }

  bool _setEquals(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);

  @override
  Widget build(BuildContext context) {
    final searchStateAsync = ref.watch(searchProvider);
    final tabIndex = ref.watch(navIndexProvider);
    final routeCurrent = ModalRoute.of(context)?.isCurrent ?? true;

    final appState = ref.watch(appStateProvider);
    // siteList 已按 enabled + 解锁过滤
    final siteList = appState.value?.siteList ?? [];
    final searchableSites = siteList.where((e) => e.searchable).toList();
    final searchableKeys = searchableSites.map((e) => e.key).toSet();

    // 站源列表变化时再同步勾选，禁止在 build 里直接改字段
    ref.listen(appStateProvider, (prev, next) {
      _syncSelectedSites(
        (next.value?.siteList ?? const [])
            .where((e) => e.searchable)
            .map((e) => e.key)
            .toSet(),
      );
    });
    if (_selectedSiteKeys.isEmpty && searchableKeys.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _syncSelectedSites(searchableKeys);
      });
    } else if (_selectedSiteKeys.any((k) => !searchableKeys.contains(k))) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _syncSelectedSites(searchableKeys);
      });
    }

    // 切到其它底部 Tab：收起键盘，避免藏在 IndexedStack 里仍占焦点
    // 切回搜索 Tab：清掉系统恢复的焦点，等用户主动点击再聚焦
    ref.listen<int>(navIndexProvider, (previous, next) {
      if (next != _kSearchTabIndex) {
        _clearFocus();
      } else if (previous != null && previous != _kSearchTabIndex) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _clearFocus();
        });
      }
    });

    // 被其它路由盖住 / 返回时失焦（每帧最多调度一次）
    final leftRoute = _wasRouteCurrent == true && !routeCurrent;
    final returnedRoute = _wasRouteCurrent == false && routeCurrent;
    final leftTab = tabIndex != _kSearchTabIndex;
    if (leftRoute || returnedRoute || leftTab) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _clearFocus();
      });
    }
    _wasRouteCurrent = routeCurrent;

    return AppScaffold(
      // 与 AppPage 一致：键盘不压缩内容；输入框在顶栏，避免底栏留白叠出溢出
      resizeToAvoidBottomInset: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: _searchInput(context, searchableSites),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Tooltip(
              message: '选择搜索站源',
              child: IconButton(
                icon: const Icon(Icons.filter_list),
                onPressed: () => showSiteSelectionDialog(searchableSites),
              ),
            ),
          ),
        ],
      ),
      body: searchStateAsync.when(
        data: (searchState) => _bodyView(
          context,
          searchState.hotList,
          searchState.searchHistories,
          searchableSites,
        ),
        error: (_, _) => AppEmptyState(
          message: '热门搜索暂时打不开',
          subtitle: '搜索框仍然可以用',
          actionLabel: '重试',
          onAction: () => ref.invalidate(searchProvider),
        ),
        loading: () => const ShapeLoading(
          size: LoadingSize.medium,
          type: LoadingType.square,
          text: '热搜列表获取中...',
        ),
      ),
    );
  }

  // 返回当前选中的站源列表
  List<Site> _selectedSites(List<Site> sites) {
    return sites.where((s) => _selectedSiteKeys.contains(s.key)).toList();
  }

  Widget _bodyView(
    BuildContext context,
    List<HotItem> hotList,
    List<String> searchList,
    List<Site> sites,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    // 键盘弹出时底栏已被挡住，去掉大块避让，避免 Column 被压扁溢出
    final bottomPad = keyboardOpen
        ? AppTokens.spaceMd
        : AppTokens.bottomNavClearance(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppTokens.spaceMd,
        AppTokens.spaceSm,
        AppTokens.spaceMd,
        bottomPad,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (hotList.isNotEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                SizedBox(
                  height: 20,
                  width: 20,
                  child: Lottie.asset('assets/lotties/fire.json'),
                ),
                const SizedBox(width: AppTokens.spaceXs),
                Text(
                  textAlign: TextAlign.center,
                  '热门搜索',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: scheme.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 10),
          if (hotList.isNotEmpty)
            Flexible(
              flex: searchList.isEmpty ? 1 : 3,
              child: AppSectionCard(
                // margin: const EdgeInsets.only(top: AppTokens.spaceXs),
                padding: const EdgeInsets.all(AppTokens.spaceSm),
                child: GridView.builder(
                  itemCount: hotList.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisExtent: 34 * AppTokens.uiScale(context),
                    crossAxisSpacing: AppTokens.spaceXs,
                  ),
                  itemBuilder: (context, index) {
                    final item = hotList[index].query;
                    return TextButton(
                      onPressed: () => Navigator.pushNamed(
                        context,
                        AppRoute.result,
                        arguments: {
                          'sites': _selectedSites(sites),
                          'content': hotList[index].query,
                        },
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${index + 1}. $item',
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(fontWeight: FontWeight.w400),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

          if (searchList.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppTokens.spaceSm),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '搜索历史',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        TextSpan(
                          text: '  (长按可删除)',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      final confirm = await VDialog.confirm(
                        title: '搜索历史',
                        context: context,
                        message: '确定要删除所有搜索历史吗？',
                        confirmLabel: '清空',
                        isDestructive: true,
                      );

                      if (confirm == true) {
                        ref.read(searchProvider.notifier).deleteAllSearchItem();
                        ref.invalidate(searchProvider);

                        if (context.mounted) {
                          await VToast.show(context, message: '删除成功');
                        }
                      }
                    },
                    child: Text(
                      '清空',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (searchList.isNotEmpty)
            Expanded(
              flex: 2,
              child: AppSectionCard(
                margin: const EdgeInsets.only(top: AppTokens.spaceXs),
                padding: const EdgeInsets.all(AppTokens.spaceSm),
                child: SizedBox(
                  width: double.infinity,
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: AppTokens.spaceMd,
                      runSpacing: AppTokens.spaceMd,
                      alignment: WrapAlignment.start,
                      children: searchList
                          .map(
                            (history) => _historyItem(context, history, sites),
                          )
                          .toList(),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _historyItem(BuildContext context, String item, List<Site> sites) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHigh,
      borderRadius: AppTokens.borderCapsule,
      child: InkWell(
        borderRadius: AppTokens.borderCapsule,
        onTap: () => Navigator.pushNamed(
          context,
          AppRoute.result,
          arguments: {'sites': _selectedSites(sites), 'content': item},
        ),
        onLongPress: () =>
            ref.read(searchProvider.notifier).deleteSearchItem(item),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spaceMd,
            vertical: AppTokens.spaceSm,
          ),
          child: Text(
            item,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }

  Widget _searchInput(BuildContext context, List<Site> sites) {
    return ClipRRect(
      borderRadius: AppTokens.borderCapsule,
      child: TextField(
        style: Theme.of(context).textTheme.labelMedium,
        controller: _searchController,
        focusNode: _searchFocusNode,
        autofocus: false,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          visualDensity: VisualDensity.compact,
          isCollapsed: true,
          hintText: '请输入搜索内容',
          border: InputBorder.none,
          filled: true,
          contentPadding: const EdgeInsets.only(left: AppTokens.spaceMd),
          suffix: TextButton(
            onPressed: () => _submitSearch(sites),
            child: Text("搜索", style: Theme.of(context).textTheme.labelMedium),
          ),
        ),
        // 交给 TextField 自己处理点击聚焦，不要在外层反复 unfocus/requestFocus
        onTapOutside: (_) => _clearFocus(),
        onSubmitted: (_) => _submitSearch(sites),
      ),
    );
  }

  void _submitSearch(List<Site> sites) {
    _clearFocus();
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
    final selected = _selectedSites(sites);
    if (selected.isEmpty) {
      VToast.show(context, message: '请先选择搜索站源', ok: false);
      return;
    }
    ref.read(searchProvider.notifier).addSearchItem(query);
    Navigator.pushNamed(
      context,
      AppRoute.result,
      arguments: {'sites': selected, 'content': query},
    );
  }

  Future<void> showSiteSelectionDialog(List<Site> siteList) async {
    // 使用一个临时集合来做选择，按取消不影响原始选择
    final temp = Set<String>.from(_selectedSiteKeys);

    final searchable = siteList.where((e) => e.searchable).toList();

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, innerSetState) {
            return AlertDialog(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
              title: Text(
                "设置搜索线路",
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                height: 290,
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: searchable.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return CheckboxListTile(
                        dense: true,
                        visualDensity: const VisualDensity(vertical: -3),
                        tristate: true,
                        value: temp.isEmpty
                            ? false
                            : (temp.length == searchable.length ? true : null),
                        title: Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(text: '全选'),
                              TextSpan(
                                text:
                                    '  (已选 ${temp.length}/${searchable.length})',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        onChanged: (v) {
                          innerSetState(() {
                            if (v == true) {
                              temp.addAll(searchable.map((e) => e.key));
                            } else {
                              temp.clear();
                            }
                          });
                        },
                      );
                    }

                    final site = searchable[index - 1];
                    final key = site.key;
                    return CheckboxListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -3),
                      value: temp.contains(key),
                      title: Text(
                        site.displayName,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      onChanged: (v) {
                        innerSetState(() {
                          if (v == true) {
                            temp.add(key);
                          } else {
                            temp.remove(key);
                          }
                        });
                      },
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    "取消",
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: temp.isNotEmpty
                      ? () {
                          setState(() {
                            _selectedSiteKeys = temp;
                          });
                          Navigator.of(context).pop();
                        }
                      : () => showSnackBarMessage("请至少选择一条线路~"),
                  child: Text(
                    "确认",
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// 弹出提示
  void showSnackBarMessage(String msg) {
    VToast.show(context, message: msg, ok: false);
  }
}
