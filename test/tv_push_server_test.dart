import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vee/features/tv/push/tv_push_server.dart';

void main() {
  late TvPushServer server;
  late HttpClient client;
  final events = <TvPushEvent>[];

  setUp(() async {
    events.clear();
    server = TvPushServer(events.add);
    // 随机端口，避免和本机别的服务冲突
    await server.start(port: 0);
    client = HttpClient();
  });

  tearDown(() async {
    client.close(force: true);
    await server.stop();
  });

  Future<(int, String)> post(String body) async {
    final request = await client.postUrl(Uri.parse('${server.address}action'));
    request.headers.contentType = ContentType(
      'application',
      'x-www-form-urlencoded',
      charset: 'utf-8',
    );
    request.write(body);
    final response = await request.close();
    return (response.statusCode, await utf8.decodeStream(response));
  }

  String q(String value) => Uri.encodeQueryComponent(value);

  test('phone page offers search, line and play forms', () async {
    expect(server.address, isNotNull);
    final request = await client.getUrl(Uri.parse(server.address!));
    final html = await utf8.decodeStream(await request.close());
    expect(html, contains('推送线路到电视'));
    expect(html, contains('name="do" value="search"'));
    expect(html, contains('name="do" value="api"'));
    expect(html, contains('name="do" value="push"'));
  });

  test('line push carries name and url', () async {
    final (status, body) = await post(
      'do=api&name=${q('我的线路')}&url=${q('https://example.com/a.json')}',
    );
    expect(status, 200);
    expect(body, contains('已推送到电视'));
    expect(events.single.kind, TvPushKind.line);
    expect(events.single.name, '我的线路');
    expect(events.single.text, 'https://example.com/a.json');
  });

  test('search push carries the keyword', () async {
    final (status, _) = await post('do=search&word=${q(' 泥面人 ')}');
    expect(status, 200);
    expect(events.single.kind, TvPushKind.search);
    expect(events.single.text, '泥面人');
  });

  test('play push works over GET like TVBox', () async {
    final url = 'https://cdn.example.com/a/index.m3u8';
    final request = await client.getUrl(
      Uri.parse('${server.address}action?do=push&url=${q(url)}&name=${q('测试')}'),
    );
    final response = await request.close();
    await response.drain<void>();
    expect(response.statusCode, 200);
    expect(events.single.kind, TvPushKind.play);
    expect(events.single.text, url);
    expect(events.single.name, '测试');
  });

  test('empty or unknown pushes are rejected', () async {
    final (status, _) = await post('do=search&word=');
    expect(status, 400);
    final (unknown, _) = await post('do=nope&url=x');
    expect(unknown, 400);
    expect(events, isEmpty);
  });
}
