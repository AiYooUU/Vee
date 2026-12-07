import 'package:flutter/widgets.dart';

/// Bridge from [NativeVideoPlayer] to an app-provided gesture builder.
///
/// PATCH(Vee): lets the app own seek / brightness / volume gestures
/// while the plugin still owns overlay show/hide timing (incl. fullscreen).
class OverlayGestureBridge {
  const OverlayGestureBridge({
    required this.toggleOverlay,
    required this.bumpHideTimer,
    required this.isOverlayVisible,
  });

  /// Show or hide the custom control overlay.
  final VoidCallback toggleOverlay;

  /// Restart the auto-hide timer while the overlay is visible.
  final VoidCallback bumpHideTimer;

  /// Whether the control overlay is currently visible.
  final bool Function() isOverlayVisible;
}
