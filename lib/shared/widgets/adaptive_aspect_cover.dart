import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:vee/core/utils/encrypted_cover.dart';

/// Cover that sizes by real image aspect ratio.
/// Falls back to [fallbackAspect] (~1.7) until dimensions resolve, then animates.
class AdaptiveAspectCover extends StatefulWidget {
  const AdaptiveAspectCover({
    super.key,
    this.cachePath,
    this.imageUrl,
    this.httpHeaders,
    this.fallbackAspect = 1.85,
    this.overlay,
    this.fit = BoxFit.cover,
  });

  final String? cachePath;
  final String? imageUrl;
  final Map<String, String>? httpHeaders;
  final double fallbackAspect;
  final Widget? overlay;
  final BoxFit fit;

  @override
  State<AdaptiveAspectCover> createState() => _AdaptiveAspectCoverState();
}

class _AdaptiveAspectCoverState extends State<AdaptiveAspectCover> {
  late double _aspect;
  ImageStream? _stream;
  ImageStreamListener? _listener;

  @override
  void initState() {
    super.initState();
    _aspect = widget.fallbackAspect;
    unawaited(_resolveAspect());
  }

  @override
  void didUpdateWidget(covariant AdaptiveAspectCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cachePath != widget.cachePath ||
        oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.fallbackAspect != widget.fallbackAspect) {
      _detach();
      _aspect = widget.fallbackAspect;
      unawaited(_resolveAspect());
    }
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  void _detach() {
    if (_stream != null && _listener != null) {
      _stream!.removeListener(_listener!);
    }
    _stream = null;
    _listener = null;
  }

  Future<void> _resolveAspect() async {
    final cache = widget.cachePath ?? '';
    if (cache.isNotEmpty) {
      try {
        final bytes = await File(cache).readAsBytes();
        if (!mounted) return;
        final codec = await ui.instantiateImageCodec(bytes);
        final frame = await codec.getNextFrame();
        final image = frame.image;
        final ratio = image.width / image.height;
        image.dispose();
        if (!mounted || ratio <= 0) return;
        setState(() => _aspect = ratio.clamp(0.5, 3.0));
        return;
      } catch (_) {
        // fall through
      }
    }

    final url = widget.imageUrl ?? '';
    if (url.isEmpty) return;

    final provider = CachedNetworkImageProvider(
      url,
      headers: widget.httpHeaders,
      cacheManager: coverCacheManager(url),
    );
    final stream = provider.resolve(const ImageConfiguration());
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        final ratio = info.image.width / info.image.height;
        if (!mounted || ratio <= 0) return;
        setState(() => _aspect = ratio.clamp(0.5, 3.0));
        stream.removeListener(listener);
        if (identical(_listener, listener)) {
          _listener = null;
          _stream = null;
        }
      },
      onError: (_, _) {
        stream.removeListener(listener);
        if (identical(_listener, listener)) {
          _listener = null;
          _stream = null;
        }
      },
    );
    _stream = stream;
    _listener = listener;
    stream.addListener(listener);
  }

  Widget _image() {
    final cache = widget.cachePath ?? '';
    if (cache.isNotEmpty) {
      return Image.file(
        File(cache),
        fit: widget.fit,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) =>
            Image.asset('assets/images/404.png', fit: widget.fit),
      );
    }
    final url = widget.imageUrl ?? '';
    if (url.isEmpty) {
      return Image.asset('assets/images/404.png', fit: widget.fit);
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: widget.fit,
      width: double.infinity,
      height: double.infinity,
      httpHeaders: widget.httpHeaders,
      cacheManager: coverCacheManager(url),
      errorWidget: (_, _, _) =>
          Image.asset('assets/images/404.png', fit: widget.fit),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedAspectRatio(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      aspectRatio: _aspect,
      child: Stack(
        fit: StackFit.expand,
        children: [_image(), if (widget.overlay != null) widget.overlay!],
      ),
    );
  }
}

/// Lightweight animated aspect ratio for smooth ratio updates after decode.
class AnimatedAspectRatio extends ImplicitlyAnimatedWidget {
  const AnimatedAspectRatio({
    super.key,
    required this.aspectRatio,
    required this.child,
    required super.duration,
    super.curve,
  });

  final double aspectRatio;
  final Widget child;

  @override
  ImplicitlyAnimatedWidgetState<AnimatedAspectRatio> createState() =>
      _AnimatedAspectRatioState();
}

class _AnimatedAspectRatioState
    extends AnimatedWidgetBaseState<AnimatedAspectRatio> {
  Tween<double>? _aspect;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _aspect =
        visitor(
              _aspect,
              widget.aspectRatio,
              (value) => Tween<double>(begin: value as double),
            )
            as Tween<double>?;
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: _aspect?.evaluate(animation) ?? widget.aspectRatio,
      child: widget.child,
    );
  }
}
