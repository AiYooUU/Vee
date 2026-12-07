import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';

class Http {
  static final Http _instance = Http._internal();
  factory Http() => _instance;
  Http._internal();

  final Dio _dio = Dio();
  // 默认超时时间(10s)
  final _defaultTimeout = const Duration(seconds: 10);

  // 是否已经初始化
  var _inited = false;

  ///
  Future<void> initDio({
    String baseUrl = '',
    String? method = 'GET',
    Duration? connectTimeout,
    Duration? receiveTimeout,
    Duration? sendTimeout,
    ResponseType? responseType = ResponseType.json,
    String? contentType,
    Map<String, Object?>? headers,
  }) async {
    // 初始化基础配置
    _dio.options = buildBaseOptions(
      method: method,
      baseUrl: baseUrl,
      connectTimeout: connectTimeout ?? _defaultTimeout,
      receiveTimeout: receiveTimeout ?? _defaultTimeout,
      sendTimeout: sendTimeout ?? _defaultTimeout,
      responseType: responseType,
      contentType: contentType,
      headers: headers,
    );
    _dio.httpClientAdapter = createAdapter();

    _inited = true;
  }

  /// 带统一证书策略的 Dio，供下载、封面等旁路请求使用（系统 DNS）。
  Dio createDio({BaseOptions? options}) {
    final dio = Dio(
      options ??
          BaseOptions(
            connectTimeout: _defaultTimeout,
            receiveTimeout: _defaultTimeout,
            sendTimeout: _defaultTimeout,
          ),
    );
    dio.httpClientAdapter = createAdapter();
    return dio;
  }

  HttpClient createHttpClient() {
    final client = HttpClient();
    client.badCertificateCallback = (cert, host, port) => true;
    return client;
  }

  /// 共享 adapter，供其它 Dio 实例挂载。
  HttpClientAdapter createAdapter() {
    return IOHttpClientAdapter(createHttpClient: createHttpClient);
  }

  ///
  Future<Response> get({
    required String path,
    Map<String, dynamic>? param,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    if (!_inited) {
      throw Exception("you should call initDio() first!");
    }
    return await _dio.get(
      path,
      queryParameters: param,
      options:
          options ??
          Options(
            method: 'GET',
            receiveTimeout: _defaultTimeout,
            sendTimeout: _defaultTimeout,
          ),
      cancelToken: cancelToken,
      onReceiveProgress: onReceiveProgress,
    );
  }

  /// GET请求(getUri)
  /// [path] 请求路径
  /// [param] 请求参数
  /// [options] 请求设置
  /// [cancelToken] 请求取消token
  /// [onReceiveProgress] 请求进度回调
  Future<Response> getUri({
    required Uri uri,
    Object? param,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    if (!_inited) {
      throw Exception("you should call initDio() first!");
    }
    return await _dio.getUri(
      uri,
      data: param,
      options:
          options ??
          Options(
            method: 'GET',
            receiveTimeout: _defaultTimeout,
            sendTimeout: _defaultTimeout,
          ),
      cancelToken: cancelToken,
      onReceiveProgress: onReceiveProgress,
    );
  }

  Future<Response> post({
    required String path,
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    if (!_inited) {
      throw Exception("you should call initDio() first!");
    }
    return await _dio.post(
      path,
      data: data,
      queryParameters: queryParameters,
      cancelToken: cancelToken,
      options:
          options ??
          Options(
            method: 'POST',
            receiveTimeout: _defaultTimeout,
            sendTimeout: _defaultTimeout,
          ),
      onSendProgress: onSendProgress,
      onReceiveProgress: onReceiveProgress,
    );
  }

  Future<Response> download({
    required String urlPath,
    required String savePath,
    ProgressCallback? onReceiveProgress,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool deleteOnError = true,
    FileAccessMode fileAccessMode = FileAccessMode.write,
    String lengthHeader = Headers.contentLengthHeader,
    Object? data,
    Options? options,
  }) async {
    if (!_inited) {
      throw Exception("you should call initDio() first!");
    }
    return await _dio.download(
      urlPath,
      savePath,
      onReceiveProgress: onReceiveProgress,
      queryParameters: queryParameters,
      cancelToken: cancelToken,
      deleteOnError: deleteOnError = true,
      fileAccessMode: fileAccessMode = FileAccessMode.write,
      lengthHeader: lengthHeader = Headers.contentLengthHeader,
      data: data,
      options: options,
    );
  }

  Future<Response> downloadUri(
    Uri uri,
    dynamic savePath, {
    ProgressCallback? onReceiveProgress,
    CancelToken? cancelToken,
    bool deleteOnError = true,
    FileAccessMode fileAccessMode = FileAccessMode.write,
    String lengthHeader = Headers.contentLengthHeader,
    Object? data,
    Options? options,
  }) async {
    if (!_inited) {
      throw Exception("you should call initDio() first!");
    }
    return _dio.download(
      uri.toString(),
      savePath,
      onReceiveProgress: onReceiveProgress,
      lengthHeader: lengthHeader,
      deleteOnError: deleteOnError,
      cancelToken: cancelToken,
      data: data,
      fileAccessMode: fileAccessMode,
      options: options,
    );
  }

  /// 构建dio请求基础配置
  BaseOptions buildBaseOptions({
    required String baseUrl,
    String? method = 'GET',
    Duration? connectTimeout,
    Duration? receiveTimeout,
    Duration? sendTimeout,
    ResponseType? responseType = ResponseType.json,
    String? contentType,
    Map<String, Object?>? headers,
  }) {
    return BaseOptions(
      method: method,
      baseUrl: baseUrl,
      connectTimeout: connectTimeout ?? _defaultTimeout,
      receiveTimeout: receiveTimeout ?? _defaultTimeout,
      sendTimeout: sendTimeout ?? _defaultTimeout,
      responseType: responseType,
      contentType: contentType,
      headers: headers,
    );
  }

  /// 切换base请求地址
  void changeBaseUrl(String baseUrl) {
    _dio.options.baseUrl = baseUrl;
  }

  /// 设置请求头
  void setHeaders(Map<String, Object?> headers) {
    _dio.options.headers = headers;
  }

  /// 清除请求头
  void clearHeaders() {
    _dio.options.headers.clear();
  }
}
