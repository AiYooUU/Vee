import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:vee/core/spiders/dom_selector.dart';
import 'package:vee/core/spiders/site_browser_profile.dart';
import 'package:vee/core/utils/vee.dart';

/// HeadlessInAppWebView 简易复用池（对应 C# Puppeteer 的 page pool）
///
/// 用于绕过 JS 反爬：真实 WebView 渲染后再取 DOM / 拦截媒体地址。
class HeadlessBrowserPool {
  HeadlessBrowserPool._();
  static final HeadlessBrowserPool instance = HeadlessBrowserPool._();

  static const int maxPoolSize = 3;

  final Queue<_PooledPage> _idle = Queue<_PooledPage>();
  final Queue<Completer<_PooledPage>> _waiters =
      Queue<Completer<_PooledPage>>();
  int _liveCount = 0;
  bool _disposed = false;

  /// 租用页面执行任务，结束后自动归还。
  ///
  /// [profile] 把这一站固定的 UA 和 Cookie 装回 WebView，结束时再记下来。
  Future<T> withPage<T>(
    Future<T> Function(
      InAppWebViewController controller,
      HeadlessPageSession session,
    )
    action, {
    SiteBrowserProfile? profile,
  }) async {
    final page = await _rent();
    try {
      page.session.reset();
      await _resetPage(page, profile: profile);
      final result = await action(page.controller, page.session);
      if (profile != null) {
        try {
          await profile.capture(page.controller);
          await SiteBrowserProfiles.instance.persist(profile);
        } catch (_) {}
      }
      return result;
    } finally {
      await _return(page);
    }
  }

  /// 导航到 [url]，等待 DOM 就绪（onLoadStop），超时抛错
  Future<void> navigate(
    InAppWebViewController controller,
    HeadlessPageSession session,
    String url, {
    Duration timeout = const Duration(seconds: 45),
  }) async {
    session.prepareNavigation();
    await controller.loadUrl(urlRequest: URLRequest(url: WebUri(url)));
    await session.waitForLoadStop(timeout: timeout);
  }

  /// 导航到 [url]，[selector] 一出现就返回，不等整页 onLoadStop。
  /// 广告/统计脚本多的站 onLoadStop 很慢，冷启动 WebView 时常直接超时。
  ///
  /// 必须等本次导航 [HeadlessPageSession.loadStarted]，并校验当前 URL 已离开
  /// 上一页；否则池化 WebView 上残留的分类 DOM（同选择器）会被当成新页解析——
  /// 搜索就会一直返回刚浏览过的分类列表。
  Future<bool> navigateUntil(
    InAppWebViewController controller,
    HeadlessPageSession session,
    String url,
    String selector, {
    Duration timeout = const Duration(seconds: 30),
  }) async {
    Object? navError;
    unawaited(
      navigate(
        controller,
        session,
        url,
        timeout: timeout,
      ).then((_) {}, onError: (Object e) => navError = e),
    );
    final target = Uri.tryParse(url);
    final originJs = (target?.origin ?? '')
        .replaceAll(r'\', r'\\')
        .replaceAll("'", r"\'");
    final pathJs = (target?.path ?? '')
        .replaceAll(r'\', r'\\')
        .replaceAll("'", r"\'");
    final searchJs = (target?.query ?? '')
        .replaceAll(r'\', r'\\')
        .replaceAll("'", r"\'");
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (navError != null) return false;
      // 上一页分类卡片还在 DOM 里时绝不能提前返回
      if (!session.loadStarted) continue;
      try {
        final raw = await controller.evaluateJavascript(
          source:
              '''
(() => {
  const href = location.href || '';
  if (!href || href === 'about:blank') return false;
  let cur;
  try { cur = new URL(href); } catch (e) { return false; }
  const origin = '$originJs';
  const path = '$pathJs';
  const search = '$searchJs';
  if (origin && cur.origin !== origin) return false;
  const norm = (p) => (p || '/').replace(/\\/+\$/, '') || '/';
  const cp = norm(cur.pathname);
  const tp = norm(path);
  const onTarget = (() => {
    if (cp === tp || cp.startsWith(tp + '/') ||
        (tp !== '/' && tp.startsWith(cp + '/'))) return true;
    if (search) {
      const q = String(search).replace(/^\\?/, '');
      if (q && (cur.search || '').includes(q)) return true;
    }
    // /search/KW 被重定向到带 KW 的其它 path/query 时仍算命中
    const parts = tp.split('/').filter(Boolean);
    const leaf = parts.length ? parts[parts.length - 1] : '';
    if (leaf && leaf !== 'search' && href.indexOf(leaf) >= 0) return true;
    return false;
  })();
  if (!onTarget) return false;
  return ${DomSelector.jsExists(selector)};
})()
''',
        );
        if (raw == true || raw == 'true' || raw == 1 || raw == '1') {
          return true;
        }
      } catch (_) {}
    }
    return false;
  }

  /// 轮询等待 CSS 或 XPath 选择器出现
  Future<bool> waitForSelector(
    InAppWebViewController controller,
    String selector, {
    Duration timeout = const Duration(seconds: 20),
    Duration interval = const Duration(milliseconds: 250),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      final raw = await controller.evaluateJavascript(
        source: DomSelector.jsExists(selector),
      );
      if (raw == true || raw == 'true' || raw == 1 || raw == '1') {
        return true;
      }
      await Future<void>.delayed(interval);
    }
    return false;
  }

  Future<_PooledPage> _rent() async {
    if (_disposed) {
      throw StateError('HeadlessBrowserPool has been disposed');
    }

    if (_idle.isNotEmpty) {
      return _idle.removeFirst();
    }

    if (_liveCount < maxPoolSize) {
      _liveCount++;
      try {
        return await _createPage();
      } catch (e) {
        _liveCount--;
        rethrow;
      }
    }

    final waiter = Completer<_PooledPage>();
    _waiters.add(waiter);
    return waiter.future;
  }

  Future<void> _return(_PooledPage page) async {
    if (_disposed || !page.headless.isRunning()) {
      await _destroy(page);
      return;
    }
    await _unloadPage(page);

    if (_waiters.isNotEmpty) {
      _waiters.removeFirst().complete(page);
      return;
    }

    if (_idle.length < maxPoolSize) {
      _idle.add(page);
      return;
    }

    await _destroy(page);
  }

  Future<_PooledPage> _createPage() async {
    final session = HeadlessPageSession();
    final ua = Vee.getRandomUA();

    final headless = HeadlessInAppWebView(
      initialSettings: InAppWebViewSettings(
        javaScriptEnabled: true,
        javaScriptCanOpenWindowsAutomatically: false,
        mediaPlaybackRequiresUserGesture: false,
        allowsInlineMediaPlayback: true,
        useShouldInterceptRequest: true,
        useOnLoadResource: true,
        transparentBackground: true,
        userAgent: ua,
        blockNetworkImage: true,
        supportZoom: false,
        disableHorizontalScroll: true,
        disableVerticalScroll: true,
      ),
      initialUserScripts: UnmodifiableListView<UserScript>([
        UserScript(
          source: '''
            Object.defineProperty(navigator, 'webdriver', { get: () => undefined });
            window.chrome = window.chrome || { runtime: {} };
          ''',
          injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
        ),
      ]),
      onWebViewCreated: (controller) {
        session.bindController(controller);
      },
      onLoadStart: (controller, url) {
        if (url?.toString() == 'about:blank') return;
        session.markLoadStart();
      },
      onLoadStop: (controller, url) {
        // 归还时的 about:blank 晚到会误把下一次导航标成完成
        if (url?.toString() == 'about:blank') return;
        session.markLoadStop();
      },
      onReceivedError: (controller, request, error) {
        // 主文档硬失败才打断；子资源 / 被拦截资源忽略，交给 waitForSelector 兜底
        if ((request.isForMainFrame ?? false) &&
            (error.type == WebResourceErrorType.HOST_LOOKUP ||
                error.type == WebResourceErrorType.CANNOT_CONNECT_TO_HOST ||
                error.type == WebResourceErrorType.TIMEOUT ||
                error.type == WebResourceErrorType.UNSUPPORTED_SCHEME)) {
          session.markLoadError(error.description);
        }
      },
      onLoadResource: (controller, resource) {
        final u = resource.url.toString();
        if (_isMediaUrl(u)) {
          session.captureMediaUrl(u);
        }
      },
      shouldInterceptRequest: (controller, request) async {
        final raw = request.url.toString();
        final u = raw.toLowerCase();
        if (session.logMedia && _isMediaUrl(raw)) {
          debugPrint('[stream] request $raw');
        }
        if (u.endsWith('.jpg') ||
            u.endsWith('.jpeg') ||
            u.endsWith('.png') ||
            u.endsWith('.gif') ||
            u.endsWith('.webp') ||
            u.endsWith('.svg') ||
            u.endsWith('.ico') ||
            u.endsWith('.woff') ||
            u.endsWith('.woff2') ||
            u.endsWith('.ttf')) {
          return WebResourceResponse(
            contentType: 'text/plain',
            data: Uint8List(0),
            statusCode: 200,
            reasonPhrase: 'OK',
          );
        }
        return null;
      },
      onJsAlert: (controller, jsAlertRequest) async {
        return JsAlertResponse(
          handledByClient: true,
          action: JsAlertResponseAction.CONFIRM,
        );
      },
      onJsConfirm: (controller, jsConfirmRequest) async {
        return JsConfirmResponse(
          handledByClient: true,
          action: JsConfirmResponseAction.CANCEL,
        );
      },
      onJsPrompt: (controller, jsPromptRequest) async {
        return JsPromptResponse(
          handledByClient: true,
          action: JsPromptResponseAction.CANCEL,
        );
      },
    );

    await headless.run();
    await headless.setSize(const Size(1280, 720));

    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (session.controller == null && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    final controller = session.controller;
    if (controller == null) {
      await headless.dispose();
      throw StateError('HeadlessInAppWebView controller not ready');
    }

    return _PooledPage(
      headless: headless,
      controller: controller,
      session: session,
    );
  }

  Future<void> _resetPage(
    _PooledPage page, {
    SiteBrowserProfile? profile,
  }) async {
    try {
      await CookieManager.instance().deleteAllCookies();
    } catch (_) {}
    try {
      await page.controller.evaluateJavascript(
        source: 'try{localStorage.clear();sessionStorage.clear();}catch(e){}',
      );
    } catch (_) {}
    final userAgent = profile?.userAgent ?? Vee.getRandomUA();
    try {
      await page.controller.setSettings(
        settings: InAppWebViewSettings(userAgent: userAgent),
      );
    } catch (_) {}
    if (profile != null) {
      await profile.restoreCookies();
    }
  }

  /// 归还前卸掉页面：SPA 播放器在后台会继续拉流、占用硬解码器，
  /// 与 App 内 ExoPlayer 抢带宽和解码器（4K HEVC 尤其明显）。
  /// 必须等到 about:blank 真正替换 DOM，避免下一租户读到上一页分类列表。
  Future<void> _unloadPage(_PooledPage page) async {
    try {
      await page.controller.evaluateJavascript(
        source: '''
try {
  document.querySelectorAll('video,audio').forEach((m) => {
    try { m.pause(); m.removeAttribute('src'); m.load(); } catch (e) {}
  });
  document.querySelectorAll('iframe').forEach((f) => f.remove());
} catch (e) {}
''',
      );
    } catch (_) {}
    try {
      await page.controller.stopLoading();
      await page.controller.loadUrl(
        urlRequest: URLRequest(url: WebUri('about:blank')),
      );
      final deadline = DateTime.now().add(const Duration(seconds: 2));
      while (DateTime.now().isBefore(deadline)) {
        try {
          final href = await page.controller.getUrl();
          if (href == null || href.toString() == 'about:blank') break;
        } catch (_) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    } catch (_) {}
  }

  Future<void> _destroy(_PooledPage page) async {
    _liveCount = (_liveCount - 1).clamp(0, maxPoolSize);
    try {
      if (page.headless.isRunning()) {
        await page.headless.dispose();
      }
    } catch (_) {}
  }

  /// 应用退出时清理
  Future<void> disposeAll() async {
    _disposed = true;
    while (_waiters.isNotEmpty) {
      _waiters.removeFirst().completeError(
        StateError('HeadlessBrowserPool disposed'),
      );
    }
    while (_idle.isNotEmpty) {
      await _destroy(_idle.removeFirst());
    }
  }

  static bool _isMediaUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('.m3u8') ||
        lower.contains('.mp4') ||
        lower.contains('.flv') ||
        lower.contains('.m4a') ||
        lower.contains('/media/') ||
        lower.contains('application/vnd.apple.mpegurl') ||
        lower.contains('mime_type=video') ||
        // 剧踪解析后的抖音 CDN：path 无后缀，靠域名识别
        lower.contains('douyinvod.com') ||
        lower.contains('bytevcloud.com');
  }
}

class _PooledPage {
  _PooledPage({
    required this.headless,
    required this.controller,
    required this.session,
  });

  final HeadlessInAppWebView headless;
  final InAppWebViewController controller;
  final HeadlessPageSession session;
}

/// 单次页面会话：加载完成信号 + 媒体 URL 捕获
class HeadlessPageSession {
  InAppWebViewController? controller;
  Completer<void>? _loadStop;
  String? _loadError;

  /// 本次导航是否已开始：上一页（[HeadlessBrowserPool.navigateUntil] 没等完的）
  /// onLoadStop 晚到时不能算成本次完成。
  bool _loadStarted = false;
  final List<String> capturedMediaUrls = [];

  /// 本次 [prepareNavigation] 之后是否已收到 onLoadStart（非 about:blank）。
  bool get loadStarted => _loadStarted;

  /// 播放解析时打开，把命中的媒体请求打到日志。
  bool logMedia = false;

  void bindController(InAppWebViewController c) {
    controller = c;
  }

  void reset() {
    capturedMediaUrls.clear();
    _loadError = null;
    _loadStop = null;
    _loadStarted = false;
    logMedia = false;
  }

  void prepareNavigation() {
    _loadError = null;
    _loadStarted = false;
    _loadStop = Completer<void>();
  }

  void markLoadStart() {
    _loadStarted = true;
  }

  void markLoadStop() {
    if (!_loadStarted) return;
    final c = _loadStop;
    if (c != null && !c.isCompleted) {
      c.complete();
    }
  }

  void markLoadError(String message) {
    _loadError = message;
    final c = _loadStop;
    if (c != null && !c.isCompleted) {
      c.completeError(StateError(message));
    }
  }

  void captureMediaUrl(String url) {
    if (capturedMediaUrls.contains(url)) return;
    capturedMediaUrls.add(url);
    if (logMedia) debugPrint('[stream] loaded $url');
  }

  Future<void> waitForLoadStop({
    Duration timeout = const Duration(seconds: 45),
  }) async {
    final c = _loadStop;
    if (c == null) return;
    try {
      await c.future.timeout(timeout);
    } on TimeoutException {
      throw TimeoutException('Navigation timeout after $timeout');
    }
    if (_loadError != null) {
      throw StateError(_loadError!);
    }
  }

  String? get preferredMediaUrl {
    if (capturedMediaUrls.isEmpty) return null;
    for (final u in capturedMediaUrls) {
      if (u.toLowerCase().contains('.m3u8')) return u;
    }
    return capturedMediaUrls.first;
  }
}
