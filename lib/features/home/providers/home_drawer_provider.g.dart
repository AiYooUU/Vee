// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_drawer_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 首页站源抽屉是否打开（用于把悬浮底栏让到下层）

@ProviderFor(HomeDrawerOpen)
final homeDrawerOpenProvider = HomeDrawerOpenProvider._();

/// 首页站源抽屉是否打开（用于把悬浮底栏让到下层）
final class HomeDrawerOpenProvider
    extends $NotifierProvider<HomeDrawerOpen, bool> {
  /// 首页站源抽屉是否打开（用于把悬浮底栏让到下层）
  HomeDrawerOpenProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeDrawerOpenProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeDrawerOpenHash();

  @$internal
  @override
  HomeDrawerOpen create() => HomeDrawerOpen();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$homeDrawerOpenHash() => r'08cff9bd8c59b0c5861f193f9c98b392293e7fbc';

/// 首页站源抽屉是否打开（用于把悬浮底栏让到下层）

abstract class _$HomeDrawerOpen extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
