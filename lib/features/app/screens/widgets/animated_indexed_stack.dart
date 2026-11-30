import 'package:flutter/material.dart';

/// 带过渡动画的 [IndexedStack]：保留子页面状态，切换时淡入淡出并轻滑。
class AnimatedIndexedStack extends StatefulWidget {
  const AnimatedIndexedStack({
    super.key,
    required this.index,
    required this.children,
    this.duration = const Duration(milliseconds: 280),
    this.curve = Curves.easeOutCubic,
    this.slideOffset = 0.06,
  });

  final int index;
  final List<Widget> children;
  final Duration duration;
  final Curve curve;

  /// 相对宽度的滑入距离（0.06 ≈ 轻微位移，不会太夸张）
  final double slideOffset;

  @override
  State<AnimatedIndexedStack> createState() => _AnimatedIndexedStackState();
}

class _AnimatedIndexedStackState extends State<AnimatedIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _animation;
  late int _fromIndex;
  late int _toIndex;

  @override
  void initState() {
    super.initState();
    _fromIndex = widget.index;
    _toIndex = widget.index;
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _animation = CurvedAnimation(parent: _controller, curve: widget.curve);
    _controller.value = 1.0;
  }

  @override
  void didUpdateWidget(covariant AnimatedIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      _fromIndex = oldWidget.index;
      _toIndex = widget.index;
      _controller.duration = widget.duration;
      _animation = CurvedAnimation(parent: _controller, curve: widget.curve);
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final goingRight = _toIndex >= _fromIndex;

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Stack(
          fit: StackFit.expand,
          children: [
            for (var i = 0; i < widget.children.length; i++)
              _buildChild(i, goingRight),
          ],
        );
      },
    );
  }

  Widget _buildChild(int i, bool goingRight) {
    final isTo = i == _toIndex;
    final isFrom = i == _fromIndex && _fromIndex != _toIndex;
    final active = isTo || isFrom;

    double opacity = 0;
    double dx = 0;

    if (isTo) {
      opacity = _animation.value;
      dx = (goingRight ? 1 : -1) * widget.slideOffset * (1 - _animation.value);
    } else if (isFrom) {
      opacity = 1 - _animation.value;
      dx = (goingRight ? -1 : 1) * widget.slideOffset * _animation.value;
    }

    return IgnorePointer(
      ignoring: !isTo || _controller.isAnimating && _animation.value < 0.95,
      child: TickerMode(
        enabled: active,
        child: Offstage(
          offstage: !active && i != _toIndex,
          child: Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: FractionalTranslation(
              translation: Offset(dx, 0),
              child: widget.children[i],
            ),
          ),
        ),
      ),
    );
  }
}
