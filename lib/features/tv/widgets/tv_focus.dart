import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vee/features/tv/tv_tokens.dart';

/// 遥控器菜单键。焦点所在控件有 [TvFocusable.onLongPress] 时当作长按。
class TvMenuIntent extends Intent {
  const TvMenuIntent();
}

/// 频道 + / - 、PageUp / PageDown。播放器用来切上一集 / 下一集。
class TvChannelIntent extends Intent {
  const TvChannelIntent(this.next);

  final bool next;
}

/// 遥控器可聚焦控件。方向键移动焦点，确认键触发 [onPressed]，按住确认键或按菜单键
/// 触发 [onLongPress]。聚焦时按 [scale] 放大，红框和光晕叠在内容上，不占布局。
class TvFocusable extends StatefulWidget {
  const TvFocusable({
    super.key,
    required this.child,
    this.onPressed,
    this.onLongPress,
    this.autofocus = false,
    this.borderRadius,
    this.focusNode,
    this.enabled = true,
    this.onFocusChange,
    this.scale = 1.0,
    this.focusColor = TvTokens.accent,
    this.glow = true,
    this.scrollAlignment = 0.5,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final bool autofocus;
  final BorderRadius? borderRadius;
  final FocusNode? focusNode;
  final bool enabled;
  final ValueChanged<bool>? onFocusChange;
  final double scale;
  final Color focusColor;
  final bool glow;

  /// 聚焦时滚到可见区域的位置；null 表示不自动滚动。
  final double? scrollAlignment;

  @override
  State<TvFocusable> createState() => _TvFocusableState();
}

class _TvFocusableState extends State<TvFocusable> {
  static const _longPress = Duration(milliseconds: 550);

  bool _focused = false;
  Timer? _holdTimer;
  bool _holdFired = false;

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  void _onFocus(bool focused) {
    if (_focused != focused) setState(() => _focused = focused);
    if (!focused) _holdTimer?.cancel();
    widget.onFocusChange?.call(focused);
    final alignment = widget.scrollAlignment;
    if (!focused || alignment == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || Scrollable.maybeOf(context) == null) return;
      Scrollable.ensureVisible(
        context,
        alignment: alignment,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
      );
    });
  }

  static bool _isSelect(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.select ||
      key == LogicalKeyboardKey.enter ||
      key == LogicalKeyboardKey.numpadEnter ||
      key == LogicalKeyboardKey.gameButtonA;

  /// 有长按时自己接管确认键：按下计时，松开前没到时长算点击。
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (widget.onLongPress == null || !widget.enabled) {
      return KeyEventResult.ignored;
    }
    if (!_isSelect(event.logicalKey)) return KeyEventResult.ignored;
    if (event is KeyDownEvent) {
      _holdFired = false;
      _holdTimer?.cancel();
      _holdTimer = Timer(_longPress, () {
        _holdFired = true;
        widget.onLongPress?.call();
      });
      return KeyEventResult.handled;
    }
    if (event is KeyRepeatEvent) return KeyEventResult.handled;
    if (event is KeyUpEvent) {
      final pending = _holdTimer?.isActive ?? false;
      _holdTimer?.cancel();
      if (pending && !_holdFired) widget.onPressed?.call();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final radius =
        widget.borderRadius ??
        BorderRadius.circular(context.tvs(TvTokens.radiusPoster));
    final enabled = widget.enabled;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: FocusableActionDetector(
        enabled: enabled,
        autofocus: widget.autofocus,
        focusNode: widget.focusNode,
        mouseCursor: widget.onPressed == null
            ? MouseCursor.defer
            : SystemMouseCursors.click,
        onFocusChange: _onFocus,
        actions: {
          if (widget.onPressed != null)
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                widget.onPressed!();
                return null;
              },
            ),
          if (widget.onLongPress != null)
            TvMenuIntent: CallbackAction<TvMenuIntent>(
              onInvoke: (_) {
                widget.onLongPress!();
                return null;
              },
            ),
        },
        child: GestureDetector(
          onTap: enabled ? widget.onPressed : null,
          onLongPress: enabled ? widget.onLongPress : null,
          child: AnimatedScale(
            scale: _focused ? widget.scale : 1,
            duration: TvTokens.focusDuration,
            curve: Curves.easeOutCubic,
            child: AnimatedContainer(
              duration: TvTokens.focusDuration,
              decoration: BoxDecoration(
                borderRadius: radius,
                boxShadow: _focused && widget.glow
                    ? [
                        BoxShadow(
                          color: widget.focusColor.withValues(alpha: 0.45),
                          blurRadius: context.tvs(16),
                        ),
                      ]
                    : null,
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: _focused ? widget.focusColor : Colors.transparent,
                  width: TvTokens.focusBorder,
                ),
              ),
              child: ClipRRect(borderRadius: radius, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}

/// 设置、线路、站源这类列表行。聚焦时整行提亮加红框，不放大。
class TvListTile extends StatelessWidget {
  const TvListTile({
    super.key,
    required this.title,
    this.leading,
    this.trailing,
    this.subtitle,
    this.onPressed,
    this.onLongPress,
    this.autofocus = false,
  });

  final String title;
  final Widget? leading;
  final Widget? trailing;
  final String? subtitle;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return TvFocusable(
      autofocus: autofocus,
      onPressed: onPressed,
      onLongPress: onLongPress,
      glow: false,
      borderRadius: BorderRadius.circular(context.tvs(TvTokens.radiusButton)),
      child: _TvTileBody(
        title: title,
        leading: leading,
        trailing: trailing,
        subtitle: subtitle,
      ),
    );
  }
}

class _TvTileBody extends StatelessWidget {
  const _TvTileBody({
    required this.title,
    this.leading,
    this.trailing,
    this.subtitle,
  });

  final String title;
  final Widget? leading;
  final Widget? trailing;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.white.withValues(alpha: 0.06),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: context.tvs(16),
          vertical: context.tvs(10),
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              IconTheme.merge(
                data: IconThemeData(size: context.tvs(22)),
                child: leading!,
              ),
              SizedBox(width: context.tvs(14)),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: TvTokens.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: TvTokens.textTertiary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              SizedBox(width: context.tvs(12)),
              IconTheme.merge(
                data: IconThemeData(
                  size: context.tvs(20),
                  color: TvTokens.textSecondary,
                ),
                child: DefaultTextStyle.merge(
                  style: const TextStyle(
                    color: TvTokens.textSecondary,
                    fontSize: 13,
                  ),
                  child: trailing!,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 遥控器方向键、确认键、菜单键、频道键。返回键留给路由。
/// 确认键不响应按住重复，避免按久了连续触发。
Map<ShortcutActivator, Intent> get tvShortcuts => {
  const SingleActivator(LogicalKeyboardKey.arrowUp):
      const DirectionalFocusIntent(TraversalDirection.up),
  const SingleActivator(LogicalKeyboardKey.arrowDown):
      const DirectionalFocusIntent(TraversalDirection.down),
  const SingleActivator(LogicalKeyboardKey.arrowLeft):
      const DirectionalFocusIntent(TraversalDirection.left),
  const SingleActivator(LogicalKeyboardKey.arrowRight):
      const DirectionalFocusIntent(TraversalDirection.right),
  const SingleActivator(LogicalKeyboardKey.select, includeRepeats: false):
      const ActivateIntent(),
  const SingleActivator(LogicalKeyboardKey.enter, includeRepeats: false):
      const ActivateIntent(),
  const SingleActivator(LogicalKeyboardKey.numpadEnter, includeRepeats: false):
      const ActivateIntent(),
  const SingleActivator(LogicalKeyboardKey.space, includeRepeats: false):
      const ActivateIntent(),
  const SingleActivator(LogicalKeyboardKey.gameButtonA, includeRepeats: false):
      const ActivateIntent(),
  const SingleActivator(
    LogicalKeyboardKey.gameButtonSelect,
    includeRepeats: false,
  ): const ActivateIntent(),
  const SingleActivator(LogicalKeyboardKey.contextMenu, includeRepeats: false):
      const TvMenuIntent(),
  const SingleActivator(LogicalKeyboardKey.channelUp, includeRepeats: false):
      const TvChannelIntent(false),
  const SingleActivator(LogicalKeyboardKey.channelDown, includeRepeats: false):
      const TvChannelIntent(true),
  const SingleActivator(LogicalKeyboardKey.pageUp, includeRepeats: false):
      const TvChannelIntent(false),
  const SingleActivator(LogicalKeyboardKey.pageDown, includeRepeats: false):
      const TvChannelIntent(true),
};

/// 外壳把返回键先交给当前页面，页面处理了（关结果、退出多选）就返回 true。
class TvBackHandler {
  bool Function()? onBack;

  bool handle() => onBack?.call() ?? false;
}

class TvFocusBootstrap extends StatefulWidget {
  const TvFocusBootstrap({super.key, required this.child});

  final Widget child;

  @override
  State<TvFocusBootstrap> createState() => _TvFocusBootstrapState();
}

class _TvFocusBootstrapState extends State<TvFocusBootstrap> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureFocus());
  }

  void _ensureFocus() {
    if (!mounted) return;
    final scope = FocusScope.of(context);
    if (scope.focusedChild == null) {
      scope.nextFocus();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// 页面标题行：左侧红色竖条 + 标题，右侧可放说明。
class TvSectionTitle extends StatelessWidget {
  const TvSectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: context.tvs(3),
          height: context.tvs(14),
          decoration: BoxDecoration(
            color: TvTokens.accent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        SizedBox(width: context.tvs(8)),
        Text(
          text,
          style: const TextStyle(
            color: TvTokens.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (trailing != null) ...[
          SizedBox(width: context.tvs(16)),
          Expanded(child: trailing!),
        ],
      ],
    );
  }
}

/// 胶囊按钮 / 标签，详情页和弹窗共用。
class TvChip extends StatelessWidget {
  const TvChip({
    super.key,
    required this.label,
    required this.onPressed,
    this.selected = false,
    this.autofocus = false,
    this.focusNode,
    this.onFocusChange,
    this.icon,
    this.filled = false,
    this.dense = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool selected;
  final bool autofocus;
  final FocusNode? focusNode;
  final ValueChanged<bool>? onFocusChange;
  final IconData? icon;

  /// 红底主按钮（播放）。
  final bool filled;
  final bool dense;

  /// 填满父级宽度并居中文字（选集网格）。
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(
      context.tvs(dense ? 8 : TvTokens.radiusButton),
    );
    final background = filled
        ? TvTokens.accent
        : selected
        ? Colors.white.withValues(alpha: 0.18)
        : Colors.white.withValues(alpha: 0.08);
    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, color: Colors.white, size: context.tvs(dense ? 16 : 20)),
          SizedBox(width: context.tvs(6)),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected || filled
                  ? TvTokens.textPrimary
                  : TvTokens.textSecondary,
              fontSize: dense ? 13 : 15,
              fontWeight: selected || filled ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ],
    );
    return TvFocusable(
      autofocus: autofocus,
      focusNode: focusNode,
      onFocusChange: onFocusChange,
      onPressed: onPressed,
      enabled: onPressed != null,
      glow: filled,
      focusColor: filled ? Colors.white : TvTokens.accent,
      borderRadius: radius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: radius,
          border: selected && !filled
              ? Border.all(color: TvTokens.accent, width: 1.5)
              : null,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.tvs(dense ? 12 : 18),
            vertical: context.tvs(dense ? 6 : 9),
          ),
          child: content,
        ),
      ),
    );
  }
}
