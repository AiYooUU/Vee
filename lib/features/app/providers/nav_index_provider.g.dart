// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'nav_index_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(NavIndexNotifier)
final navIndexProvider = NavIndexNotifierProvider._();

final class NavIndexNotifierProvider
    extends $NotifierProvider<NavIndexNotifier, int> {
  NavIndexNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'navIndexProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$navIndexNotifierHash();

  @$internal
  @override
  NavIndexNotifier create() => NavIndexNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$navIndexNotifierHash() => r'ab230c486c29d5dfdbce5bb264e0a108f78341c7';

abstract class _$NavIndexNotifier extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
