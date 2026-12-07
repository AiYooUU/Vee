// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'result_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(ResultNotifier)
final resultProvider = ResultNotifierProvider._();

final class ResultNotifierProvider
    extends $NotifierProvider<ResultNotifier, ResultState> {
  ResultNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'resultProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$resultNotifierHash();

  @$internal
  @override
  ResultNotifier create() => ResultNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ResultState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ResultState>(value),
    );
  }
}

String _$resultNotifierHash() => r'9d5c3253b1895cbb983c72e795272ff48b244f77';

abstract class _$ResultNotifier extends $Notifier<ResultState> {
  ResultState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ResultState, ResultState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ResultState, ResultState>,
              ResultState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
