// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'brand_seed_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(BrandSeed)
final brandSeedProvider = BrandSeedProvider._();

final class BrandSeedProvider extends $NotifierProvider<BrandSeed, Color> {
  BrandSeedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'brandSeedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$brandSeedHash();

  @$internal
  @override
  BrandSeed create() => BrandSeed();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Color value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Color>(value),
    );
  }
}

String _$brandSeedHash() => r'f3460f0f48555b4f009225a8a69f99e0691dd09a';

abstract class _$BrandSeed extends $Notifier<Color> {
  Color build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Color, Color>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Color, Color>,
              Color,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
