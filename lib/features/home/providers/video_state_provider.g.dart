// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'video_state_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(VideoStateNotifier)
final videoStateProvider = VideoStateNotifierProvider._();

final class VideoStateNotifierProvider
    extends $NotifierProvider<VideoStateNotifier, VideoState> {
  VideoStateNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'videoStateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$videoStateNotifierHash();

  @$internal
  @override
  VideoStateNotifier create() => VideoStateNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VideoState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VideoState>(value),
    );
  }
}

String _$videoStateNotifierHash() =>
    r'91bf51f9e7caecbc370908023cd25499600a3b3e';

abstract class _$VideoStateNotifier extends $Notifier<VideoState> {
  VideoState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VideoState, VideoState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VideoState, VideoState>,
              VideoState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
