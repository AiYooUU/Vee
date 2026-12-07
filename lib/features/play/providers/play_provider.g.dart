// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'play_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 播放页 Notifier —— 生命周期对齐 StatefulWidget 写法：
/// 1. [createController] 同步创建 controller，通知 UI 挂载 NativeVideoPlayer
/// 2. 等一帧后 [initializeController]（platform view 就绪）
/// 3. [onInitialization] 使用预取/缓存的播放列表并 [playVideo]

@ProviderFor(PlayNotifier)
final playProvider = PlayNotifierProvider._();

/// 播放页 Notifier —— 生命周期对齐 StatefulWidget 写法：
/// 1. [createController] 同步创建 controller，通知 UI 挂载 NativeVideoPlayer
/// 2. 等一帧后 [initializeController]（platform view 就绪）
/// 3. [onInitialization] 使用预取/缓存的播放列表并 [playVideo]
final class PlayNotifierProvider
    extends $NotifierProvider<PlayNotifier, PlayState> {
  /// 播放页 Notifier —— 生命周期对齐 StatefulWidget 写法：
  /// 1. [createController] 同步创建 controller，通知 UI 挂载 NativeVideoPlayer
  /// 2. 等一帧后 [initializeController]（platform view 就绪）
  /// 3. [onInitialization] 使用预取/缓存的播放列表并 [playVideo]
  PlayNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playNotifierHash();

  @$internal
  @override
  PlayNotifier create() => PlayNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlayState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlayState>(value),
    );
  }
}

String _$playNotifierHash() => r'65b8763fb00af379ab310e76d07ef855b85ae73e';

/// 播放页 Notifier —— 生命周期对齐 StatefulWidget 写法：
/// 1. [createController] 同步创建 controller，通知 UI 挂载 NativeVideoPlayer
/// 2. 等一帧后 [initializeController]（platform view 就绪）
/// 3. [onInitialization] 使用预取/缓存的播放列表并 [playVideo]

abstract class _$PlayNotifier extends $Notifier<PlayState> {
  PlayState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PlayState, PlayState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PlayState, PlayState>,
              PlayState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
