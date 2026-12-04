// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'category_state_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(CategoryStateNotifier)
final categoryStateProvider = CategoryStateNotifierProvider._();

final class CategoryStateNotifierProvider
    extends $NotifierProvider<CategoryStateNotifier, CategoryState> {
  CategoryStateNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'categoryStateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$categoryStateNotifierHash();

  @$internal
  @override
  CategoryStateNotifier create() => CategoryStateNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CategoryState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CategoryState>(value),
    );
  }
}

String _$categoryStateNotifierHash() =>
    r'238e12cdaa74d533c77fbffecf25579076863aea';

abstract class _$CategoryStateNotifier extends $Notifier<CategoryState> {
  CategoryState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CategoryState, CategoryState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CategoryState, CategoryState>,
              CategoryState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
