import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/utils/cloud_sync.dart';
import 'package:vee/core/utils/db.dart';
import 'package:vee/features/favorite/providers/favorite_provider.dart';
import 'package:vee/features/history/providers/history_provider.dart';

class CloudSyncState {
  const CloudSyncState({this.lastSyncAt, this.syncing = false, this.error});

  final DateTime? lastSyncAt;
  final bool syncing;
  final String? error;

  CloudSyncState copyWith({
    DateTime? lastSyncAt,
    bool? syncing,
    String? error,
    bool clearError = false,
  }) {
    return CloudSyncState(
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      syncing: syncing ?? this.syncing,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class SyncAttempt {
  const SyncAttempt._({required this.ok, required this.skipped, this.message});

  const SyncAttempt.ok() : this._(ok: true, skipped: false);

  const SyncAttempt.skipped() : this._(ok: true, skipped: true);

  const SyncAttempt.fail(String message)
    : this._(ok: false, skipped: false, message: message);

  final bool ok;
  final bool skipped;
  final String? message;
}

class CloudSyncNotifier extends Notifier<CloudSyncState>
    with WidgetsBindingObserver {
  bool _running = false;
  bool _bound = false;

  @override
  CloudSyncState build() {
    ref.keepAlive();
    if (!_bound) {
      _bound = true;
      WidgetsBinding.instance.addObserver(this);
      ref.onDispose(() => WidgetsBinding.instance.removeObserver(this));
      unawaited(Future.microtask(() => sync(manual: false)));
    }
    return CloudSyncState(lastSyncAt: _readLastSync());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(sync(manual: false));
    }
  }

  /// 手动同步随时执行。自动同步每个自然日成功一次后，当天不再重复。
  Future<SyncAttempt> sync({required bool manual}) async {
    if (!CloudSyncService.isAvailable) return const SyncAttempt.skipped();
    if (!manual && !_isDue(state.lastSyncAt)) {
      return const SyncAttempt.skipped();
    }
    if (_running) return const SyncAttempt.skipped();

    _running = true;
    state = state.copyWith(syncing: true, clearError: true);
    try {
      final changed = await CloudSyncService().run();
      if (!ref.mounted) return const SyncAttempt.ok();
      state = CloudSyncState(lastSyncAt: _readLastSync());
      if (changed) {
        ref.invalidate(historyProvider);
        ref.invalidate(favoriteProvider);
      }
      return const SyncAttempt.ok();
    } catch (error) {
      final message = error is CloudSyncException ? error.message : '同步失败';
      if (ref.mounted) {
        state = state.copyWith(syncing: false, error: message);
      }
      return SyncAttempt.fail(message);
    } finally {
      _running = false;
    }
  }

  DateTime? _readLastSync() {
    final millis = DB().get<int>(CacheKeys.lastSyncAt);
    if (millis == null || millis <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }

  bool _isDue(DateTime? last) {
    if (last == null) return true;
    final now = DateTime.now();
    return last.year != now.year ||
        last.month != now.month ||
        last.day != now.day;
  }
}

final cloudSyncProvider = NotifierProvider<CloudSyncNotifier, CloudSyncState>(
  CloudSyncNotifier.new,
);
