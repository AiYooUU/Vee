import 'dart:convert';
import 'dart:io';

enum TvPushKind {
  search('搜索'),
  line('线路'),
  play('播放');

  const TvPushKind(this.label);

  final String label;
}

/// 手机推过来的一条内容。[text] 是搜索词或地址，[name] 是线路名 / 片名，可以为空。
class TvPushEvent {
  TvPushEvent({required this.kind, required this.text, this.name = ''})
    : time = DateTime.now();

  final TvPushKind kind;
  final String text;
  final String name;
  final DateTime time;
}

/// 局域网推送。手机扫二维码打开本机页面，可推搜索词、线路地址、播放链接。
/// 接口对齐 TVBox：`/action?do=search&word=`、`do=api&url=&name=`、`do=push&url=`。
class TvPushServer {
  TvPushServer(this.onEvent);

  /// 默认端口和 TVBox 一致，被占用时随机端口。
  static const preferredPort = 9978;

  final void Function(TvPushEvent event) onEvent;

  HttpServer? _server;
  String? address;

  bool get running => _server != null;

  Future<void> start({int port = preferredPort}) async {
    await stop();
    HttpServer server;
    try {
      server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    } on SocketException {
      server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    }
    _server = server;
    server.listen(_handle, onError: (_) {});
    final ip = await _lanIpv4();
    if (!identical(_server, server)) return;
    address = ip == null ? null : 'http://$ip:${server.port}/';
  }

  Future<void> stop() async {
    final server = _server;
    _server = null;
    address = null;
    if (server != null) {
      await server.close(force: true);
    }
  }

  Future<void> _handle(HttpRequest request) async {
    try {
      if (request.uri.path != '/action') {
        await _html(request, HttpStatus.ok, _formHtml);
        return;
      }
      final params = request.method == 'POST'
          ? Uri.splitQueryString(await utf8.decoder.bind(request).join())
          : request.uri.queryParameters;
      final event = parse(params);
      if (event == null) {
        await _html(request, HttpStatus.badRequest, _doneHtml('内容为空', '请返回重新填写。'));
        return;
      }
      onEvent(event);
      await _html(request, HttpStatus.ok, _doneHtml('已推送到电视', _hint(event.kind)));
    } catch (_) {
      try {
        request.response.statusCode = HttpStatus.badRequest;
        await request.response.close();
      } catch (_) {}
    }
  }

  /// 表单参数转事件；内容为空返回 null。
  static TvPushEvent? parse(Map<String, String> params) {
    final name = (params['name'] ?? '').trim();
    switch (params['do']) {
      case 'search':
        final word = (params['word'] ?? '').trim();
        if (word.isEmpty) return null;
        return TvPushEvent(kind: TvPushKind.search, text: word);
      case 'api':
        final url = (params['url'] ?? '').trim();
        if (url.isEmpty) return null;
        return TvPushEvent(kind: TvPushKind.line, text: url, name: name);
      case 'push':
        final url = (params['url'] ?? '').trim();
        if (url.isEmpty) return null;
        return TvPushEvent(kind: TvPushKind.play, text: url, name: name);
    }
    return null;
  }

  static String _hint(TvPushKind kind) => switch (kind) {
    TvPushKind.search => '电视会打开搜索并开始查找。',
    TvPushKind.line => '请在电视上核对线路名称和地址，然后按确认。',
    TvPushKind.play => '电视会直接开始播放。',
  };

  Future<void> _html(HttpRequest request, int status, String body) async {
    request.response
      ..statusCode = status
      ..headers.set(HttpHeaders.contentTypeHeader, 'text/html; charset=utf-8')
      ..write(body);
    await request.response.close();
  }

  static Future<String?> _lanIpv4() async {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLinkLocal: false,
    );
    String? fallback;
    for (final interface in interfaces) {
      final name = interface.name.toLowerCase();
      if (name.contains('virtual') ||
          name.contains('vmware') ||
          name.contains('docker') ||
          name.contains('vbox') ||
          name.contains('bluetooth')) {
        continue;
      }
      for (final addr in interface.addresses) {
        if (addr.isLoopback) continue;
        final ip = addr.address;
        // 模拟器网卡，手机扫不到。真机局域网地址优先。
        if (ip.startsWith('10.0.2.')) {
          fallback ??= ip;
          continue;
        }
        return ip;
      }
    }
    return fallback;
  }
}

const _style = '''
<style>
body{font-family:-apple-system,BlinkMacSystemFont,sans-serif;background:#0b0b10;color:#fff;margin:0;padding:24px}
h2{margin:0 0 6px}
h3{margin:0 0 4px;font-size:17px}
p{color:#aaa;line-height:1.5;margin:0 0 12px}
section{background:#16161d;border:1px solid #26262f;border-radius:16px;padding:16px;margin:16px 0}
input,button{width:100%;box-sizing:border-box;font-size:16px;padding:13px;margin:6px 0;border-radius:12px;border:0}
input{background:#22222b;color:#fff}
button{background:#d02020;color:#fff;font-weight:700}
a{color:#ff6b6b}
</style>
''';

const _formHtml =
    '''
<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>推送到电视</title>
$_style
</head>
<body>
<h2>推送到电视</h2>
<p>手机和电视需在同一网络。</p>
<section>
<h3>搜索</h3>
<form method="post" action="/action">
<input type="hidden" name="do" value="search">
<input name="word" placeholder="片名" autocomplete="off" required>
<button type="submit">在电视上搜索</button>
</form>
</section>
<section>
<h3>推送线路到电视</h3>
<p>填写订阅地址后推送，回到电视按确认保存。</p>
<form method="post" action="/action">
<input type="hidden" name="do" value="api">
<input name="name" placeholder="线路名称，可以留空" autocomplete="off">
<input name="url" placeholder="https://example.com/sites.json" inputmode="url" autocomplete="off" required>
<button type="submit">推送线路</button>
</form>
</section>
<section>
<h3>播放链接</h3>
<p>m3u8 / mp4 等直链，多集可写成「第1集\$地址#第2集\$地址」。</p>
<form method="post" action="/action">
<input type="hidden" name="do" value="push">
<input name="name" placeholder="片名，可以留空" autocomplete="off">
<input name="url" placeholder="https://example.com/index.m3u8" inputmode="url" autocomplete="off" required>
<button type="submit">在电视上播放</button>
</form>
</section>
</body>
</html>
''';

String _doneHtml(String title, String hint) =>
    '''
<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>$title</title>
$_style
</head>
<body>
<h2>$title</h2>
<p>$hint</p>
<p><a href="/">继续推送</a></p>
</body>
</html>
''';
