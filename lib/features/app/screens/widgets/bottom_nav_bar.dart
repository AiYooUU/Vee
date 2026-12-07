import 'package:flutter/material.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/themes/vee_colors.dart';
import 'package:vee/features/app/models/tab_icon_data.dart';
import 'package:vee/shared/ui/v_glass_bar.dart';
import 'package:vee/shared/ui/v_svg_icon.dart';

class BottomNavBar extends StatefulWidget {
  final int? currentIndex;
  final List<TabIconData>? tabIconsList;
  final Function(int index)? changeIndex;
  const BottomNavBar({
    super.key,
    this.currentIndex,
    this.changeIndex,
    this.tabIconsList,
  });

  @override
  State<BottomNavBar> createState() => _BottomNavBarState();
}

class _BottomNavBarState extends State<BottomNavBar> {
  @override
  Widget build(BuildContext context) {
    final tabs = widget.tabIconsList;
    if (tabs == null || tabs.isEmpty) return const SizedBox.shrink();

    if (widget.currentIndex != null) {
      for (final tab in tabs) {
        tab.isSelected = tab.index == widget.currentIndex;
      }
    }

    // 与首页分类条同一套半透明毛玻璃 tint，壁纸下更透、风格统一。
    final glassTint = Theme.of(context).brightness == Brightness.dark
        ? const Color(0x662C2C3A)
        : const Color(0x99FFFFFF);

    return VGlassBar(
      height: AppTokens.bottomNavBarHeight,
      blur: AppTokens.blurMd,
      tint: glassTint,
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++)
            Expanded(
              child: TabIcons(
                tabIconData: tabs[i],
                onSelect: () => widget.changeIndex?.call(i),
              ),
            ),
        ],
      ),
    );
  }
}

class TabIcons extends StatefulWidget {
  const TabIcons({super.key, this.tabIconData, this.onSelect});

  final TabIconData? tabIconData;
  final VoidCallback? onSelect;

  @override
  State<TabIcons> createState() => _TabIconsState();
}

class _TabIconsState extends State<TabIcons> with TickerProviderStateMixin {
  AnimationController? _controller;
  CurvedAnimation? _curve;
  Animation<double>? _scale;

  @override
  void initState() {
    super.initState();
    final data = widget.tabIconData;
    if (data == null) return;
    data.animationController?.dispose();
    _controller = AnimationController(
      vsync: this,
      duration: AppTokens.durationFast,
    )..addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _controller?.reverse();
      }
    });
    data.animationController = _controller;
    _curve = CurvedAnimation(
      parent: _controller!,
      curve: AppTokens.curveStandard,
    );
    _scale = Tween<double>(begin: 1, end: 1.08).animate(_curve!);
  }

  @override
  void dispose() {
    _curve?.dispose();
    _controller?.dispose();
    if (widget.tabIconData?.animationController == _controller) {
      widget.tabIconData?.animationController = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.tabIconData;
    if (data == null) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final vee = VeeColors.of(context);
    final selected = data.isSelected;
    final color = selected
        ? scheme.primary
        : scheme.onSurface.withValues(alpha: 0.55);
    Widget item = AnimatedContainer(
      duration: AppTokens.durationFast,
      curve: AppTokens.curveStandard,
      padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 4),
      decoration: BoxDecoration(
        color: selected ? vee.capsuleSelected : Colors.transparent,
        borderRadius: AppTokens.borderCapsule,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          VSvgIcon(data.svgAsset, size: 20, color: color),
          const SizedBox(height: 1),
          Text(
            data.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              height: 1.05,
            ),
          ),
        ],
      ),
    );
    final scale = _scale;
    if (scale != null) {
      item = ScaleTransition(
        alignment: Alignment.center,
        scale: scale,
        child: item,
      );
    }

    return Semantics(
      button: true,
      selected: selected,
      label: data.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          splashColor: Colors.transparent,
          focusColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          onTap: () {
            if (selected) return;
            widget.onSelect?.call();
            _controller?.forward(from: 0);
          },
          child: Center(child: item),
        ),
      ),
    );
  }
}
