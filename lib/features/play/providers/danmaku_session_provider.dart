import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/models/danmaku_comment.dart';
import 'package:vee/core/models/danmaku_source.dart';
import 'package:vee/core/utils/danmaku_api.dart';

class DanmakuSessionState {
  const DanmakuSessionState({
    this.fetchKey = '',
    this.loading = false,
    this.sources = const [],
    this.selectedIndex = 0,
    this.showTip = false,
    this.tipText = '',
  });

  final String fetchKey;
  final bool loading;
  final List<DanmakuSource> sources;
  final int selectedIndex;
  final bool showTip;
  final String tipText;

  List<DanmakuComment> get comments {
    if (sources.isEmpty) return const [];
    final i = selectedIndex.clamp(0, sources.length - 1);
    return sources[i].comments;
  }

  DanmakuSource? get selected {
    if (sources.isEmpty) return null;
    return sources[selectedIndex.clamp(0, sources.length - 1)];
  }

  DanmakuSessionState copyWith({
    String? fetchKey,
    bool? loading,
    List<DanmakuSource>? sources,
    int? selectedIndex,
    bool? showTip,
    String? tipText,
  }) {
    return DanmakuSessionState(
      fetchKey: fetchKey ?? this.fetchKey,
      loading: loading ?? this.loading,
      sources: sources ?? this.sources,
      selectedIndex: selectedIndex ?? this.selectedIndex,
      showTip: showTip ?? this.showTip,
      tipText: tipText ?? this.tipText,
    );
  }
}

class DanmakuSession extends Notifier<DanmakuSessionState> {
  CancelToken? _cancel;
  Timer? _tipTimer;
  final Set<String> _tipShownKeys = {};
  int _gen = 0;

  @override
  DanmakuSessionState build() {
    ref.onDispose(() {
      _cancel?.cancel();
      _tipTimer?.cancel();
    });
    return const DanmakuSessionState();
  }

  Future<void> ensureLoaded({
    required bool enabled,
    required String apiUrl,
    required String title,
    required String episode,
  }) async {
    if (!enabled || title.trim().isEmpty) {
      _cancel?.cancel();
      _tipTimer?.cancel();
      if (state.fetchKey.isNotEmpty || state.showTip || state.sources.isNotEmpty) {
        state = const DanmakuSessionState();
      }
      return;
    }

    final key =
        '${DanmakuApi.normalizeBase(apiUrl)}|${title.trim()}|${episode.trim()}';
    if (key == state.fetchKey) return;

    _cancel?.cancel();
    _cancel = CancelToken();
    final gen = ++_gen;
    state = DanmakuSessionState(fetchKey: key, loading: true);

    try {
      final sources = await DanmakuApi.fetchSources(
        apiBase: apiUrl,
        title: title,
        episode: episode,
        cancelToken: _cancel,
      );
      if (gen != _gen) return;
      _applySources(key, title, episode, sources);
    } on DioException catch (e) {
      if (gen != _gen) return;
      if (CancelToken.isCancel(e)) return;
      _applySources(key, title, episode, const []);
    } catch (_) {
      if (gen != _gen) return;
      _applySources(key, title, episode, const []);
    }
  }

  void selectSource(int index) {
    if (index < 0 || index >= state.sources.length) return;
    if (index == state.selectedIndex) return;
    state = state.copyWith(selectedIndex: index);
  }

  void _applySources(
    String key,
    String title,
    String episode,
    List<DanmakuSource> sources,
  ) {
    final count = sources.isEmpty ? 0 : sources.first.count;
    final titlePart = title.trim();
    final epPart = episode.trim();
    final tip = count <= 0
        ? '未获取到弹幕信息'
        : [
            if (titlePart.isNotEmpty) titlePart,
            if (epPart.isNotEmpty) epPart,
            '弹幕已获取 $count条',
          ].join(' ');

    final showTip = _tipShownKeys.add(key);
    _tipTimer?.cancel();
    state = DanmakuSessionState(
      fetchKey: key,
      sources: sources,
      selectedIndex: 0,
      showTip: showTip,
      tipText: tip,
    );
    if (showTip) {
      _tipTimer = Timer(const Duration(milliseconds: 2800), () {
        if (state.fetchKey != key) return;
        state = state.copyWith(showTip: false);
      });
    }
  }
}

final danmakuSessionProvider =
    NotifierProvider<DanmakuSession, DanmakuSessionState>(DanmakuSession.new);
