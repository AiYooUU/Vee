import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/enums/loading_size.dart';
import 'package:vee/core/enums/loading_type.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/features/search/providers/result_provider.dart';
import 'package:vee/features/search/screens/widgets/image_ui.dart';
import 'package:vee/features/search/screens/widgets/text_ui.dart';
import 'package:vee/shared/widgets/app_empty_state.dart';
import 'package:vee/shared/widgets/app_scaffold.dart';
import 'package:vee/shared/widgets/shape_loading.dart';

class ResultPage extends ConsumerStatefulWidget {
  final List<Site> sites;
  final String content;

  const ResultPage({super.key, required this.sites, required this.content});

  @override
  ConsumerState<ResultPage> createState() => _ResultPage();
}

class _ResultPage extends ConsumerState<ResultPage> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    Future.microtask(_init);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    if (!mounted) return;
    final notifier = ref.read(resultProvider.notifier);
    await notifier.onInitialization(widget.sites, widget.content);
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    if (position.pixels >= position.maxScrollExtent - 320) {
      ref.read(resultProvider.notifier).loadMore();
    }
  }

  void _loadMoreIfShort() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final position = _scroll.position;
      if (position.maxScrollExtent <= 48 ||
          position.pixels >= position.maxScrollExtent - 320) {
        ref.read(resultProvider.notifier).loadMore();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final resultSate = ref.watch(resultProvider);
    final scheme = Theme.of(context).colorScheme;
    ref.listen(resultProvider, (previous, next) {
      final finished =
          previous?.isLoading == true &&
          !next.isLoading &&
          next.resultList.isNotEmpty;
      if (finished) _loadMoreIfShort();
    });

    return AppScaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: Text(
          widget.content,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppTokens.spaceMd),
            child: IconButton(
              tooltip: resultSate.isImageMode ? '切换为列表' : '切换为海报',
              onPressed: () =>
                  ref.read(resultProvider.notifier).toggleDisplayMode(),
              icon: Icon(
                resultSate.isImageMode ? Icons.view_headline : Icons.widgets,
              ),
            ),
          ),
        ],
      ),
      body: resultSate.isLoading && resultSate.resultList.isEmpty
          ? const ShapeLoading(
              size: LoadingSize.medium,
              type: LoadingType.file,
              text: '努力搜索中...',
            )
          : resultSate.resultList.isEmpty
          ? AppEmptyState(
              message: '未找到相应资源',
              subtitle: '换个关键词，或回到搜索页调整站源',
              actionLabel: '返回修改',
              onAction: () => Navigator.of(context).pop(),
            )
          : Column(
              children: [
                if (resultSate.isLoading)
                  const LinearProgressIndicator(minHeight: 2),
                Expanded(
                  child: ListView.separated(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(
                      AppTokens.spaceMd,
                      AppTokens.spaceSm,
                      AppTokens.spaceMd,
                      AppTokens.spaceXl,
                    ),
                    itemCount:
                        resultSate.resultList.length +
                        (resultSate.isLoading ? 1 : 0),
                    separatorBuilder: (_, index) {
                      final beforeLoader =
                          resultSate.isLoading &&
                          index >= resultSate.resultList.length - 1;
                      if (beforeLoader) {
                        return const SizedBox(height: AppTokens.spaceSm);
                      }
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppTokens.spaceXs,
                        ),
                        child: Divider(
                          height: 1,
                          thickness: 1,
                          color: scheme.outline.withValues(alpha: 0.25),
                        ),
                      );
                    },
                    itemBuilder: (context, index) {
                      if (index >= resultSate.resultList.length) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: AppTokens.spaceSm,
                          ),
                          child: Center(
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        );
                      }
                      return resultSate.isImageMode
                          ? ImageUI(item: resultSate.resultList[index])
                          : TextUI(item: resultSate.resultList[index]);
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
