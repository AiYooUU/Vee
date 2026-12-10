# Vee patches on better_native_video_player 1.10.0

Vendored from pub.dev 1.10.0 (MIT). Only `lib/`, `android/`, `ios/`,
`pubspec.yaml`, `LICENSE`, `CHANGELOG.md` and `analysis_options.yaml` are kept.
Every change carries the search marker `PATCH(Vee)`.

## Why it is still vendored

Upstream has no always-on gesture layer. The app's seek / brightness / volume
gestures and the danmaku layer must keep receiving pointers while the control
overlay is hidden, and must follow the player into the Dart fullscreen route.
`overlayBuilder` cannot do this: it sits in an `IgnorePointer` while hidden.

## Patches

1. `lib/src/models/overlay_gesture_bridge.dart` (new),
   `lib/src/native_video_player_widget.dart`,
   `lib/src/controllers/native_video_player_controller.dart`
   - `NativeVideoPlayer.gestureBuilder`: a layer above the video and below the
     controls, always hit-testable. The controller keeps it so the Dart
     fullscreen host builds the same layer.
   - With a gesture layer, taps on the empty overlay area go to that layer.
   - The inline overlay is not built while Dart fullscreen is open (no control
     bar flash under the route during rotation).
   - While Dart fullscreen is open, the inline Android surface drops its
     eager gesture claim (transparent hit test) without disposing the view.
     Disposing it detaches the shared ExoPlayer and the fullscreen page goes
     black; leaving the eager claim lets a mid-fullscreen reload sit above
     the fullscreen route and swallow Flutter gestures.
   - Overlay auto-hide is 6 s instead of 3 s.
   - The fullscreen host shows the controls once its platform view is live.

2. `lib/src/fullscreen/fullscreen_video_player.dart`
   - Removes only the left/right safe-area insets.
   - Swipe-down-to-close is off when a gesture layer exists (it owns vertical
     drags).

3. `lib/src/fullscreen/fullscreen_manager.dart`
   - `lockToLandscape: false` keeps the current orientations instead of
     unlocking all four (the app locks by aspect ratio).
   - No fade on the fullscreen route without a hero flight.

4. Android
   - `VideoPlayerMethodHandler.stringMapOf`: header maps from the channel are
     copied into `Map<String, String>` (load, DRM, precache, preloader).
   - `isHlsUrl` also accepts `/media/` paths.
   - `VideoPlayerView`: the content view is centered in its container.

5. iOS
   - `VideoPlayerMethodHandler+Load.swift`: `/media/` paths count as HLS.

## Dropped from the 1.5.2 patch set (fixed upstream)

- Native control bar flashing when entering fullscreen (1.7.4: a new
  `PlayerView` without native controls starts with the controller hidden).
- READY after a paused seek not leaving buffering (1.7.3 / 1.7.4).
- Null-aware map entries and `await` in the subtitle loader (1.6.2).
- `LoggingHttpDataSource` stream logging was a debug aid and is not carried.

## Upgrading

Re-copy the files listed above from the new version, re-apply the patches,
and search for `PATCH(Vee)` to check nothing was lost.
