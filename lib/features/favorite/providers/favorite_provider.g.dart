// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'favorite_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(FavoriteNotifier)
final favoriteProvider = FavoriteNotifierProvider._();

final class FavoriteNotifierProvider
    extends $AsyncNotifierProvider<FavoriteNotifier, FavoriteState> {
  FavoriteNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'favoriteProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$favoriteNotifierHash();

  @$internal
  @override
  FavoriteNotifier create() => FavoriteNotifier();
}

String _$favoriteNotifierHash() => r'76bd230196b651c4f1157a6a0af3038b87acf0fc';

abstract class _$FavoriteNotifier extends $AsyncNotifier<FavoriteState> {
  FutureOr<FavoriteState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<FavoriteState>, FavoriteState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<FavoriteState>, FavoriteState>,
              AsyncValue<FavoriteState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
