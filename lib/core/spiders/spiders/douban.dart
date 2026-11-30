import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:vee/core/config/app_config.dart';
import 'package:vee/core/models/category.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/spiders/spider.dart';
import 'package:vee/core/utils/http.dart';

class Douban implements ISpider {
  // api key
  final String apiKey = '?apikey=${AppConfig.doubanApiKey}';

  // Dio实例
  final _dio = Dio();

  /// 初始化请求头
  Map<String, Object> _initHeader() {
    return {
      "Host": "frodo.douban.com",
      "Connection": "Keep-Alive",
      "Referer":
          "https://servicewechat.com/wx2f9b06c1de1ccfca/84/page-frame.html",
      "User-Agent":
          "Mozilla/5.0 (Windows NT 6.1; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/53.0.2785.143 Safari/537.36 MicroMessenger/7.0.9.501 NetType/WIFI MiniProgramEnv/Windows WindowsWechat",
    };
  }

  /// 初始化Dio
  /// 设置请求方式
  /// 请求base地址
  /// 请求超时时间，接受超时时间，发送超时时间
  void initDio() {
    _dio.options = BaseOptions(
      method: "GET",
      baseUrl: "https://frodo.douban.com/api/v2",
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: _initHeader(),
    );
    _dio.httpClientAdapter = Http().createAdapter();
  }

  @override
  Future<List<Video>> getVideosByCategory({
    Category? category,
    String? page,
    SpiderCancelToken? cancel,
  }) async {
    String requestUrl = '';
    String itemKey = '';

    int start = 0;
    if (page != null && page.isNotEmpty) {
      start = (int.parse(page) - 1) * 20;
    }

    switch (category?.id) {
      case "hot_gaia":
        requestUrl = "/movie/hot_gaia$apiKey&start=$start&count=20";
        itemKey = "items";
        break;
      case "tv_hot":
        requestUrl =
            "/subject_collection/tv_hot/items$apiKey&start=$start&count=20";
        itemKey = "subject_collection_items";
        break;
      case "show_hot":
        requestUrl =
            "/subject_collection/show_hot/items$apiKey&start=$start&count=20";
        itemKey = "subject_collection_items";
        break;
      case "tv":
        requestUrl = "/tv/recommend$apiKey&start=$start&count=20";
        itemKey = "items";
        break;
      case "rank_list_movie":
        requestUrl =
            "/subject_collection/movie_real_time_hotest/items$apiKey&start=$start&count=20";
        itemKey = "subject_collection_items";
        break;
      case "rank_list_tv":
        requestUrl =
            "/subject_collection/tv_real_time_hotest/items$apiKey&start=$start&count=20";
        itemKey = "subject_collection_items";
        break;
      default:
        requestUrl = "/movie/recommend$apiKey&start=$start&count=20";
        itemKey = "items";
        break;
    }

    if (AppConfig.doubanApiKey.isEmpty) return [];

    initDio();

    final response = await _dio.get(requestUrl);
    if (response.data is String) {
      return Videos.fromJsonWithKey(jsonDecode(response.data), itemKey).list;
    } else {
      return Videos.fromJsonWithKey(response.data, itemKey).list;
    }
  }

  @override
  Future<List<Video>> searchVideosByContent(String? content) async {
    return [];
  }

  @override
  Future<SearchSlice> searchPage(
    String? content, {
    int page = 1,
    String? pageUrl,
    SpiderCancelToken? cancel,
  }) async {
    if (page > 1) return SearchSlice.empty;
    return SearchSlice(videos: await searchVideosByContent(content));
  }

  @override
  Future<String> extractPlayUrlFromDetailPage(
    String url, {
    SpiderCancelToken? cancel,
  }) async => '';

  @override
  Future<String> getPlayableUrlFromPage(
    String url, {
    SpiderCancelToken? cancel,
  }) async => '';
}
