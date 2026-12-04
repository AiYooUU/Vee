import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_chinese_keyboard/view/chinese_keyboard_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/models/hot_item.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/utils/search_smart.dart';
import 'package:vee/core/utils/search_suggest.dart';
import 'package:vee/features/app/providers/app_state_provider.dart';
import 'package:vee/features/search/models/result_state.dart';
import 'package:vee/features/search/providers/result_provider.dart';
import 'package:vee/features/search/providers/search_provider.dart';
import 'package:vee/features/tv/tv_routes.dart';
import 'package:vee/features/tv/tv_tokens.dart';
import 'package:vee/features/tv/widgets/tv_dialog.dart';
import 'package:vee/features/tv/widgets/tv_focus.dart';
import 'package:vee/features/tv/widgets/tv_keyboard.dart';
import 'package:vee/features/tv/widgets/tv_poster.dart';

/// 外壳发来的搜索请求。每次新建对象，同一个词再推一次也能触发。
class TvSearchRequest {
  TvSearchRequest(this.query);

  final String query;
}

/// 搜索：左边拼音键盘，右边热搜 / 历史 / 联想，搜索后右边换成结果。
class TvSearchPage extends ConsumerStatefulWidget {
  const TvSearchPage({super.key, required this.request, this.back});

  final ValueListenable<TvSearchRequest?> request;
  final TvBackHandler? back;

  @override
  ConsumerState<TvSearchPage> createState() => _TvSearchPageState();
}

class _TvSearchPageState extends ConsumerState<TvSearchPage> {
  final _ime = ChineseKeyboardController();
  String _query = '';
  bool _chinese = true;
  String? _searched;
  String? _siteKey;
  List<String> _rank = const [];
  List<String> _remoteSuggest = const [];
  Timer? _suggestTimer;
  int _suggestGen = 0;

  @override
  void initState() {
    super.initState();
    _ime.selectedInputLanguage.value = InputLanguage.zh;
    _ime.candidateWords.addListener(_refresh);
    _ime.pinyinShow.addListener(_refresh);
    widget.request.addListener(_onRequest);
    widget.back?.onBack = _onBack;
    unawaited(_loadRank());
    WidgetsBinding.instance.addPostFrameCallback((_) => _onRequest());
  }

  @override
  void dispose() {
    _suggestTimer?.cancel();
    _ime.candidateWords.removeListener(_refresh);
    _ime.pinyinShow.removeListener(_refresh);
    widget.request.removeListener(_onRequest);
    if (widget.back?.onBack == _onBack) widget.back?.onBack = null;
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _onRequest() {
    final query = widget.request.value?.query.trim() ?? '';
    if (query.isEmpty || !mounted) return;
    _ime.clear();
    setState(() => _query = query);
    unawaited(_search(query));
  }

  bool _onBack() {
    if (_ime.pinyin.value.isNotEmpty) {
      _ime.clear();
      return true;
    }
    if (_searched != null) {
      setState(() => _searched = null);
      return true;
    }
    return false;
  }

  Future<void> _loadRank() async {
    final items = await SearchSmart.fetchRank();
    if (mounted && items.isNotEmpty) setState(() => _rank = items);
  }

  void _setQuery(String next) {
    setState(() => _query = next);
    _scheduleSuggest();
  }

  void _scheduleSuggest() {
    _suggestTimer?.cancel();
    final text = _query.trim();
    if (text.isEmpty) {
      setState(() => _remoteSuggest = const []);
      return;
    }
    final gen = ++_suggestGen;
    _suggestTimer = Timer(const Duration(milliseconds: 300), () async {
      final items = await SearchSmart.fetchSuggest(text);
      if (!mounted || gen != _suggestGen || _query.trim().isEmpty) return;
      setState(() => _remoteSuggest = items);
    });
  }

  void _onChar(String char) {
    if (_chinese && RegExp(r'^[a-z]$').hasMatch(char)) {
      _ime.addKey(char);
      return;
    }
    _setQuery(_query + char);
  }

  void _commit(String word) {
    _ime.selected(word);
    _ime.clear();
    _setQuery(_query + word);
  }

  void _backspace() {
    if (_ime.pinyin.value.isNotEmpty) {
      _ime.removeKey();
      return;
    }
    if (_query.isEmpty) return;
    _setQuery(_query.substring(0, _query.length - 1));
  }

  void _space() {
    final words = _ime.candidateWords.value;
    if (_ime.pinyin.value.isNotEmpty) {
      if (words.isNotEmpty) {
        _commit(words.first);
      } else {
        final raw = _ime.pinyin.value;
        _ime.clear();
        _setQuery(_query + raw);
      }
      return;
    }
    // 英文：空格上屏首条首字母联想。
    if (!_chinese) {
      final strip = _candidateStrip();
      if (strip.words.isNotEmpty) {
        unawaited(_search(strip.words.first));
        return;
      }
    }
    _setQuery('$_query ');
  }

  void _toggleLanguage() {
    final pending = _ime.pinyin.value;
    _ime.clear();
    setState(() {
      if (pending.isNotEmpty) _query += pending;
      _chinese = !_chinese;
    });
    _ime.selectedInputLanguage.value = _chinese
        ? InputLanguage.zh
        : InputLanguage.en;
    // 切到英文后字母在 _query 里，补一次首字母联想。
    _scheduleSuggest();
  }

  /// 当前用于联想的文本：中文取拼音缓冲，英文取已上屏内容。
  String get _typedSuggest {
    final pending = _chinese ? _ime.pinyin.value : '';
    return (_query + pending).trim();
  }

  /// 热搜 / 历史里的首字母联想；英文模式或拼音无 IME 候选时用作待选词。
  List<String> _localSuggestWords(String typed) {
    if (typed.isEmpty) return const [];
    final state = ref.read(searchProvider).value;
    final histories = state?.searchHistories ?? const <String>[];
    final hots = state?.hotList ?? const <HotItem>[];
    return suggestSearch(
      query: typed,
      histories: histories,
      hots: [
        ...hots,
        for (final title in _rank) HotItem(query: title, hotLevel: 0),
      ],
      limit: 18,
    );
  }

  /// 键盘上方待选：优先中文 IME；否则用首字母联想（英文主路径）。
  ({List<String> words, bool fromIme}) _candidateStrip() {
    final ime = _ime.candidateWords.value;
    if (ime.isNotEmpty) return (words: ime, fromIme: true);
    final typed = _typedSuggest;
    if (typed.isEmpty) return (words: const [], fromIme: false);
    final local = _localSuggestWords(typed);
    final seen = <String>{...local};
    final words = [
      ...local,
      for (final word in _remoteSuggest)
        if (seen.add(word)) word,
    ].take(24).toList();
    return (words: words, fromIme: false);
  }

  List<Site> _allSearchable() {
    final sites = ref.read(appStateProvider).value?.siteList ?? const <Site>[];
    final searchable = sites.where((site) => site.searchable).toList();
    return searchable.isEmpty ? sites : searchable;
  }

  List<Site> _targetSites() {
    final all = _allSearchable();
    final key = _siteKey;
    if (key == null) return all;
    final picked = all.where((site) => site.key == key).toList();
    return picked.isEmpty ? all : picked;
  }

  Future<void> _pickSites() async {
    final all = _allSearchable();
    const allKey = '\u0000all';
    final picked = await showTvChoice<String>(
      context: context,
      title: '搜索站源',
      current: _siteKey ?? allKey,
      options: [
        TvChoice(value: allKey, label: '全部站源', subtitle: '${all.length} 个'),
        for (final site in all)
          TvChoice(value: site.key, label: site.displayName),
      ],
    );
    if (picked == null) return;
    setState(() => _siteKey = picked == allKey ? null : picked);
  }

  Future<void> _search([String? text]) async {
    var query = (text ?? _query).trim();
    if (query.isEmpty && _ime.pinyin.value.isNotEmpty) {
      final words = _ime.candidateWords.value;
      query = words.isNotEmpty ? words.first : _ime.pinyin.value;
    }
    if (query.isEmpty) return;
    _ime.clear();
    _suggestTimer?.cancel();
    setState(() {
      _query = query;
      _searched = query;
    });
    ref.read(searchProvider.notifier).addSearchItem(query);
    await ref
        .read(resultProvider.notifier)
        .onInitialization(_targetSites(), query);
  }

  @override
  Widget build(BuildContext context) {
    // 提前 watch，避免点联想时仅 read + await 被 autoDispose 拆掉搜索。
    ref.watch(resultProvider);
    final side = context.tvs(36);
    return Padding(
      padding: EdgeInsets.fromLTRB(side, context.tvs(8), side, context.tvs(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: context.tvs(380), child: _inputColumn()),
          SizedBox(width: context.tvs(28)),
          Expanded(child: _searched == null ? _suggestions() : _results()),
        ],
      ),
    );
  }

  Widget _inputColumn() {
    final pinyin = _chinese ? _ime.pinyinShow.value : '';
    final strip = _candidateStrip();
    final candidates = strip.words;
    final siteLabel = _siteKey == null
        ? '全部站源'
        : _allSearchable()
                  .where((site) => site.key == _siteKey)
                  .firstOrNull
                  ?.displayName ??
              '全部站源';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(
              context.tvs(TvTokens.radiusButton),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.tvs(14),
              vertical: context.tvs(10),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.search_rounded,
                  color: TvTokens.textTertiary,
                  size: context.tvs(20),
                ),
                SizedBox(width: context.tvs(8)),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: _query.isEmpty && pinyin.isEmpty
                              ? '输入片名或拼音首字母'
                              : _query,
                          style: TextStyle(
                            color: _query.isEmpty && pinyin.isEmpty
                                ? TvTokens.textTertiary
                                : TvTokens.textPrimary,
                          ),
                        ),
                        if (pinyin.isNotEmpty)
                          TextSpan(
                            text: pinyin,
                            style: const TextStyle(
                              color: TvTokens.accent,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  siteLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    color: TvTokens.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: context.tvs(8)),
        SizedBox(
          height: context.tvs(36),
          child: candidates.isEmpty
              ? Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _chinese
                        ? '中文模式：输入拼音，空格上屏首选'
                        : '英文模式：输入字母看首字母联想，空格搜首选',
                    style: const TextStyle(
                      fontSize: 12,
                      color: TvTokens.textTertiary,
                    ),
                  ),
                )
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: candidates.length > 24 ? 24 : candidates.length,
                  separatorBuilder: (_, _) => SizedBox(width: context.tvs(6)),
                  itemBuilder: (_, index) => TvChip(
                    label: candidates[index],
                    dense: true,
                    selected: index == 0,
                    onPressed: () {
                      final word = candidates[index];
                      if (strip.fromIme) {
                        _commit(word);
                      } else {
                        unawaited(_search(word));
                      }
                    },
                  ),
                ),
        ),
        SizedBox(height: context.tvs(8)),
        Expanded(
          child: TvSearchKeyboard(
            autofocusFirstKey: true,
            chineseMode: _chinese,
            onToggleLanguage: _toggleLanguage,
            onSettings: _pickSites,
            onChar: _onChar,
            onBackspace: _backspace,
            onClear: () {
              _ime.clear();
              _setQuery('');
            },
            onSpace: _space,
            onSearch: _search,
          ),
        ),
      ],
    );
  }

  Widget _suggestions() {
    final state = ref.watch(searchProvider).value;
    final histories = state?.searchHistories ?? const <String>[];
    final hots = state?.hotList ?? const <HotItem>[];
    final typed = _typedSuggest;

    if (typed.isNotEmpty) {
      final local = _localSuggestWords(typed);
      final seen = <String>{};
      final words = [
        for (final word in [...local, ..._remoteSuggest])
          if (seen.add(word)) word,
      ].take(18).toList();
      return _wordSection(title: '猜你想搜', words: words, empty: '没有联想结果，按搜索直接查找');
    }

    final hotWords = [
      ..._rank,
      for (final item in hots)
        if (!_rank.contains(item.query)) item.query,
    ].take(20).toList();
    return ListView(
      clipBehavior: Clip.none,
      padding: EdgeInsets.all(context.tvs(4)),
      children: [
        if (histories.isNotEmpty) ...[
          TvSectionTitle(
            '搜索历史',
            trailing: Align(
              alignment: Alignment.centerRight,
              child: TvChip(
                label: '清空',
                dense: true,
                icon: Icons.delete_outline_rounded,
                onPressed: () =>
                    ref.read(searchProvider.notifier).deleteAllSearchItem(),
              ),
            ),
          ),
          SizedBox(height: context.tvs(10)),
          _wordWrap(histories.take(16).toList()),
          SizedBox(height: context.tvs(22)),
        ],
        const TvSectionTitle('热门搜索'),
        SizedBox(height: context.tvs(10)),
        if (hotWords.isEmpty)
          const Text('加载中…', style: TextStyle(color: TvTokens.textTertiary))
        else
          _wordWrap(hotWords, ranked: true),
      ],
    );
  }

  Widget _wordSection({
    required String title,
    required List<String> words,
    required String empty,
  }) {
    return ListView(
      clipBehavior: Clip.none,
      padding: EdgeInsets.all(context.tvs(4)),
      children: [
        TvSectionTitle(title),
        SizedBox(height: context.tvs(10)),
        if (words.isEmpty)
          Text(empty, style: const TextStyle(color: TvTokens.textTertiary))
        else
          _wordWrap(words),
      ],
    );
  }

  Widget _wordWrap(List<String> words, {bool ranked = false}) {
    return Wrap(
      spacing: context.tvs(10),
      runSpacing: context.tvs(10),
      children: [
        for (var i = 0; i < words.length; i++)
          TvChip(
            label: ranked ? '${i + 1}  ${words[i]}' : words[i],
            dense: true,
            selected: ranked && i < 3,
            onPressed: () => _search(words[i]),
          ),
      ],
    );
  }

  Widget _results() {
    final results = ref.watch(resultProvider);
    final list = results.resultList;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TvSectionTitle(
          '「$_searched」',
          trailing: Row(
            children: [
              Text(
                results.isLoading
                    ? '搜索中… 已找到 ${list.length} 个'
                    : '共 ${list.length} 个结果',
                style: const TextStyle(
                  fontSize: 12,
                  color: TvTokens.textTertiary,
                ),
              ),
              const Spacer(),
              TvChip(
                label: results.isImageMode ? '海报' : '列表',
                icon: results.isImageMode
                    ? Icons.grid_view_rounded
                    : Icons.view_list_rounded,
                dense: true,
                onPressed: () =>
                    ref.read(resultProvider.notifier).toggleDisplayMode(),
              ),
            ],
          ),
        ),
        SizedBox(height: context.tvs(8)),
        Expanded(
          child: list.isEmpty
              ? Center(
                  child: Text(
                    results.isLoading ? '正在搜索…' : '没有找到结果，换个关键词试试',
                    style: const TextStyle(color: TvTokens.textTertiary),
                  ),
                )
              : results.isImageMode
              ? TvPosterGrid(
                  padding: EdgeInsets.fromLTRB(
                    context.tvs(4),
                    context.tvs(8),
                    context.tvs(4),
                    context.tvs(24),
                  ),
                  itemCount: list.length,
                  onNearEnd: () => ref.read(resultProvider.notifier).loadMore(),
                  itemBuilder: (context, index) => _poster(list[index]),
                )
              : NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    final m = notification.metrics;
                    if (m.pixels > m.maxScrollExtent - context.tvs(300)) {
                      ref.read(resultProvider.notifier).loadMore();
                    }
                    return false;
                  },
                  child: ListView.separated(
                    clipBehavior: Clip.none,
                    padding: EdgeInsets.all(context.tvs(4)),
                    itemCount: list.length,
                    separatorBuilder: (_, _) =>
                        SizedBox(height: context.tvs(8)),
                    itemBuilder: (context, index) {
                      final item = list[index];
                      return TvListTile(
                        title: item.video.vodName ?? '未知',
                        subtitle: tvMetaLine([
                          item.site.displayName,
                          item.video.vodYear,
                          item.video.typeName,
                          item.video.vodRemarks,
                        ]),
                        trailing: Text(item.video.displayScore ?? ''),
                        onPressed: () =>
                            openTvDetail(context, item.site, item.video),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _poster(SearchItem item) {
    return TvPoster(
      title: item.video.vodName ?? '未知',
      subtitle: item.video.vodRemarks,
      badge: item.site.displayName,
      score: item.video.displayScore,
      imageUrl: item.video.vodPic,
      cachePath: item.video.vodPicCache,
      onPressed: () => openTvDetail(context, item.site, item.video),
    );
  }
}
