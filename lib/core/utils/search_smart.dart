import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:vee/core/utils/http.dart';

/// 360 热播榜 + 腾讯/爱奇艺搜索联想（对齐 TV 端 Java 实现）。
class SearchSmart {
  SearchSmart._();

  static const _rankUrl = 'https://api.web.360kan.com/v1/rank?cat=1';
  static const _rankReferer = 'https://www.360kan.com/rank/general';
  static const _tencentSuggest =
      'https://tv.aiseet.atianqi.com/i-tvbin/qtv_video/search/get_search_smart_box';
  static const _iqiyiSuggest = 'https://suggest.video.iqiyi.com/';

  static Future<List<String>> fetchRank() async {
    try {
      final res = await Http().get(
        path: _rankUrl,
        options: Options(
          headers: {'Referer': _rankReferer},
          responseType: ResponseType.plain,
        ),
      );
      return _parseRank('${res.data}');
    } catch (_) {
      return const [];
    }
  }

  static Future<List<String>> fetchSuggest(String text) async {
    final key = text.trim();
    if (key.isEmpty) return const [];
    final encoded = Uri.encodeQueryComponent(key);

    final tencent = Http().get(
      path: '$_tencentSuggest?format=json&page_num=0&page_size=10&key=$encoded',
      options: Options(responseType: ResponseType.plain),
    );
    final iqiyi = Http().get(
      path: '$_iqiyiSuggest?if=mobile&key=$encoded',
      options: Options(responseType: ResponseType.plain),
    );

    final out = <String>[];
    final seen = <String>{};

    void addAll(List<String> items) {
      for (final item in items) {
        final t = item.trim();
        if (t.isEmpty || t == key) continue;
        if (seen.add(t)) out.add(t);
      }
    }

    try {
      final res = await tencent;
      addAll(_parseTencentSuggest('${res.data}'));
    } catch (_) {}
    try {
      final res = await iqiyi;
      addAll(_parseIqiyiSuggest('${res.data}'));
    } catch (_) {}
    return out;
  }

  static List<String> _parseRank(String body) {
    final json = _decodeJson(body);
    if (json == null) return const [];
    final movies = _digList(json, const [
      ['data', 'movies'],
      ['data', 'list'],
      ['data'],
      ['list'],
    ]);
    return _titlesFromList(movies, const ['title', 'name', 'query']);
  }

  static List<String> _parseTencentSuggest(String body) {
    final json = _decodeJson(body);
    if (json == null) return const [];
    final list = _digList(json, const [
      ['data', 'itemlist'],
      ['data', 'vecGroup'],
      ['data', 'smartbox'],
      ['data', 'list'],
      ['itemlist'],
      ['data'],
    ]);
    return _titlesFromList(list, const [
      'title',
      'name',
      'word',
      'q',
      'query',
      'item',
    ]);
  }

  static List<String> _parseIqiyiSuggest(String body) {
    final json = _decodeJson(body);
    if (json == null) return const [];
    final list = _digList(json, const [
      ['data'],
      ['list'],
      ['queryList'],
    ]);
    return _titlesFromList(list, const ['name', 'word', 'q', 'query', 'title']);
  }

  static dynamic _decodeJson(String body) {
    var text = body.trim();
    if (text.isEmpty) return null;
    final start = text.indexOf('{');
    final startArr = text.indexOf('[');
    if (start < 0 && startArr < 0) return null;
    if (startArr >= 0 && (start < 0 || startArr < start)) {
      text = text.substring(startArr);
    } else if (start >= 0) {
      text = text.substring(start);
    }
    try {
      return jsonDecode(text);
    } catch (_) {
      return null;
    }
  }

  static List<dynamic> _digList(dynamic json, List<List<String>> paths) {
    for (final path in paths) {
      dynamic cur = json;
      var ok = true;
      for (final key in path) {
        if (cur is Map && cur.containsKey(key)) {
          cur = cur[key];
        } else {
          ok = false;
          break;
        }
      }
      if (!ok) continue;
      if (cur is List) return cur;
      if (cur is Map) {
        for (final nested in const ['movies', 'list', 'itemVec', 'itemlist']) {
          final v = cur[nested];
          if (v is List) return v;
        }
      }
    }
    if (json is List) return json;
    return const [];
  }

  static List<String> _titlesFromList(
    List<dynamic> list,
    List<String> keys,
  ) {
    final out = <String>[];
    final seen = <String>{};

    void add(String? raw) {
      final t = (raw ?? '').trim();
      if (t.isEmpty || t.length > 40) return;
      if (seen.add(t)) out.add(t);
    }

    void walk(dynamic node) {
      if (node is Map) {
        for (final key in keys) {
          final v = node[key];
          if (v is String) {
            add(v);
            return;
          }
          if (v is Map) {
            walk(v);
            return;
          }
        }
        for (final v in node.values) {
          if (v is Map || v is List) walk(v);
        }
      } else if (node is List) {
        for (final e in node) {
          walk(e);
        }
      } else if (node is String) {
        add(node);
      }
    }

    walk(list);
    return out;
  }
}
