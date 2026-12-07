import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vee/core/utils/encrypted_cover.dart';
import 'package:vee/core/utils/upstream_fetch.dart';

void main() {
  test('only connection failures qualify for the server proxy', () {
    DioException failure(DioExceptionType type) => DioException(
      requestOptions: RequestOptions(path: 'https://example.test'),
      type: type,
    );

    expect(
      UpstreamFetch.isReachabilityFailure(
        failure(DioExceptionType.connectionError),
      ),
      isTrue,
    );
    expect(
      UpstreamFetch.isReachabilityFailure(
        failure(DioExceptionType.connectionTimeout),
      ),
      isTrue,
    );
    expect(
      UpstreamFetch.isReachabilityFailure(
        failure(DioExceptionType.badResponse),
      ),
      isFalse,
    );
    expect(
      UpstreamFetch.isReachabilityFailure(failure(DioExceptionType.cancel)),
      isFalse,
    );
    expect(
      UpstreamFetch.isReachabilityFailure(
        failure(DioExceptionType.badCertificate),
      ),
      isTrue,
    );
  });

  test('a failed direct response is retried through the proxy', () {
    expect(
      UpstreamFetch.needsProxyRetry(
        allowProxy: true,
        viaProxy: false,
        statusCode: 403,
        hasBody: true,
      ),
      isTrue,
    );
    expect(
      UpstreamFetch.needsProxyRetry(
        allowProxy: true,
        viaProxy: false,
        statusCode: null,
        hasBody: false,
      ),
      isTrue,
    );
    expect(
      UpstreamFetch.needsProxyRetry(
        allowProxy: true,
        viaProxy: true,
        statusCode: 403,
        hasBody: true,
      ),
      isFalse,
    );
    expect(
      UpstreamFetch.needsProxyRetry(
        allowProxy: true,
        viaProxy: false,
        statusCode: 200,
        hasBody: true,
      ),
      isFalse,
    );
  });

  test('cover referer stays in the fragment and off the request url', () {
    const marked =
        'https://cdn.example/a.jpg#nm-ref:https%3A%2F%2Fsite.example%2F';
    expect(plainCoverRequestUrl(marked), 'https://cdn.example/a.jpg');
    expect(coverReferer(marked), 'https://site.example/');
  });

  test('a non-http address is not fetched or proxied', () async {
    expect(await UpstreamFetch.get('file:///tmp/a', allowProxy: true), isNull);
    expect(await UpstreamFetch.get('not a url', allowProxy: true), isNull);
  });
}
