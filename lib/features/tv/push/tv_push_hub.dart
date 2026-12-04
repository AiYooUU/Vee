import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/features/tv/push/tv_push_server.dart';

/// 电视端常驻的推送服务。应用启动就监听，推送页、门禁页、首页共用一个端口。
///
/// 线路推送先交给最近打开的线路编辑页（[claimLines]），没有编辑页时才广播到
/// [events]，由外壳弹确认。
class TvPushHub {
  TvPushHub() {
    _server = TvPushServer(_dispatch);
  }

  static const _maxRecent = 20;

  late final TvPushServer _server;
  final _events = StreamController<TvPushEvent>.broadcast();
  final _lineClaims = <void Function(TvPushEvent)>[];

  final address = ValueNotifier<String?>(null);
  final starting = ValueNotifier<bool>(false);
  final recent = ValueNotifier<List<TvPushEvent>>(const []);

  Stream<TvPushEvent> get events => _events.stream;

  Future<void> start() async {
    if (_server.running || starting.value) return;
    starting.value = true;
    try {
      await _server.start();
      address.value = _server.address;
    } catch (_) {
      address.value = null;
    } finally {
      starting.value = false;
    }
  }

  /// 网络变了（换 Wi-Fi）后重新取地址。
  Future<void> restart() async {
    await _server.stop();
    address.value = null;
    await start();
  }

  /// 线路编辑页打开期间独占线路推送；返回的回调在页面销毁时调用。
  VoidCallback claimLines(void Function(TvPushEvent event) handler) {
    _lineClaims.add(handler);
    return () => _lineClaims.remove(handler);
  }

  void _dispatch(TvPushEvent event) {
    recent.value = [event, ...recent.value].take(_maxRecent).toList();
    if (event.kind == TvPushKind.line && _lineClaims.isNotEmpty) {
      _lineClaims.last(event);
      return;
    }
    _events.add(event);
  }

  Future<void> dispose() async {
    await _server.stop();
    await _events.close();
    address.dispose();
    starting.dispose();
    recent.dispose();
  }
}

final tvPushHubProvider = Provider<TvPushHub>((ref) {
  final hub = TvPushHub();
  ref.onDispose(() => unawaited(hub.dispose()));
  return hub;
});
