import 'package:flutter/material.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:vee/core/models/category.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/themes/vee_colors.dart';

/// Horizontal category chips with a sliding selection pill (no InkWell flash).
///
/// CMS 一级分类若带 [Category.children]，芯片旁显示三角，点击弹出子分类菜单。
class CategoryBar extends StatefulWidget {
  const CategoryBar({
    super.key,
    required this.categories,
    required this.selected,
    required this.onChanged,
    this.scrollController,
  });

  final List<Category> categories;
  final Category? selected;
  final ValueChanged<Category> onChanged;
  final ScrollController? scrollController;

  @override
  State<CategoryBar> createState() => _CategoryBarState();
}

class _CategoryBarState extends State<CategoryBar> {
  final GlobalKey _viewportKey = GlobalKey();
  late List<GlobalKey> _itemKeys;

  double _indicatorLeft = 0;
  double _indicatorWidth = 0;
  bool _indicatorReady = false;
  bool _animateIndicator = false;

  @override
  void initState() {
    super.initState();
    _itemKeys = List.generate(widget.categories.length, (_) => GlobalKey());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncIndicator(animate: false);
    });
  }

  @override
  void didUpdateWidget(covariant CategoryBar oldWidget) {
    super.didUpdateWidget(oldWidget);

    final lengthChanged =
        oldWidget.categories.length != widget.categories.length;
    if (lengthChanged) {
      _itemKeys = List.generate(widget.categories.length, (_) => GlobalKey());
      _indicatorReady = false;
    }

    final selectionChanged =
        oldWidget.selected?.id != widget.selected?.id;
    final listIdentityChanged =
        !identical(oldWidget.categories, widget.categories) || lengthChanged;

    if (selectionChanged || listIdentityChanged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _syncIndicator(animate: selectionChanged && !lengthChanged);
      });
    }
  }

  int get _selectedIndex {
    if (widget.selected == null) return -1;
    return widget.categories.indexWhere(
      (c) => c.containsCategory(widget.selected),
    );
  }

  void _syncIndicator({required bool animate}) {
    final index = _selectedIndex;
    if (index < 0 || index >= _itemKeys.length) return;

    final itemContext = _itemKeys[index].currentContext;
    final viewportContext = _viewportKey.currentContext;
    if (itemContext == null || viewportContext == null) return;

    final itemBox = itemContext.findRenderObject() as RenderBox?;
    final viewportBox = viewportContext.findRenderObject() as RenderBox?;
    if (itemBox == null ||
        viewportBox == null ||
        !itemBox.hasSize ||
        !viewportBox.hasSize) {
      return;
    }

    final offset = itemBox.localToGlobal(Offset.zero, ancestor: viewportBox);
    setState(() {
      _animateIndicator = animate;
      _indicatorLeft = offset.dx;
      _indicatorWidth = itemBox.size.width;
      _indicatorReady = true;
    });

    // Keep selected chip roughly in view when switching far left/right.
    Scrollable.ensureVisible(
      itemContext,
      alignment: 0.45,
      duration: animate ? const Duration(milliseconds: 260) : Duration.zero,
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _openChildrenMenu(
    BuildContext chipContext,
    Category parent,
  ) async {
    final box = chipContext.findRenderObject() as RenderBox?;
    final overlay =
        Overlay.maybeOf(chipContext)?.context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null || !box.hasSize) return;

    final topLeft = box.localToGlobal(Offset.zero, ancestor: overlay);
    final bottomRight = box.localToGlobal(
      box.size.bottomRight(Offset.zero),
      ancestor: overlay,
    );
    final position = RelativeRect.fromRect(
      Rect.fromPoints(topLeft, bottomRight),
      Offset.zero & overlay.size,
    );

    final selectedId = widget.selected?.id;
    final picked = await showMenu<Category>(
      context: context,
      position: position,
      items: [
        for (final child in parent.children)
          PopupMenuItem<Category>(
            value: child,
            child: Text(
              child.name,
              style: TextStyle(
                fontWeight: child.id == selectedId
                    ? FontWeight.w600
                    : FontWeight.w400,
                color: child.id == selectedId
                    ? Theme.of(context).colorScheme.primary
                    : null,
              ),
            ),
          ),
      ],
    );
    if (picked == null || !mounted) return;
    if (picked.id == widget.selected?.id) return;
    widget.onChanged(picked);
  }

  void _onChipTap(BuildContext chipContext, Category category) {
    if (category.hasChildren) {
      _openChildrenMenu(chipContext, category);
      return;
    }
    if (category.id == widget.selected?.id) return;
    widget.onChanged(category);
  }

  String _chipLabel(Category category) {
    final child = category.selectedChild(widget.selected);
    return child?.name ?? category.name;
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle =
        Theme.of(context).textTheme.labelLarge ?? const TextStyle();

    return SingleChildScrollView(
      controller: widget.scrollController,
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: KeyedSubtree(
        key: _viewportKey,
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            if (_indicatorReady)
              AnimatedPositioned(
                duration: _animateIndicator
                    ? AppTokens.durationNormal
                    : Duration.zero,
                curve: AppTokens.curveStandard,
                left: _indicatorLeft,
                top: 0,
                bottom: 0,
                width: _indicatorWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: VeeColors.of(context).capsuleSelected,
                    borderRadius: AppTokens.borderCapsule,
                  ),
                ),
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < widget.categories.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppTokens.spaceXs),
                  _CategoryChip(
                    key: _itemKeys[i],
                    label: _chipLabel(widget.categories[i]),
                    expandable: widget.categories[i].hasChildren,
                    selected: i == _selectedIndex,
                    baseStyle: baseStyle,
                    onTap: () {
                      final chipContext = _itemKeys[i].currentContext;
                      if (chipContext == null) return;
                      _onChipTap(chipContext, widget.categories[i]);
                    },
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 在线拉分类时的顶栏占位，避免空白胶囊条。
class CategoryBarSkeleton extends StatelessWidget {
  const CategoryBarSkeleton({super.key});

  static const _widths = <double>[52, 64, 48, 72, 56, 60];

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceDim;
    // 与 CategoryBar 一样横向可溢出；窄屏上固定宽度 Row 会撑破毛玻璃条。
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      child: Row(
        children: [
          for (var i = 0; i < _widths.length; i++) ...[
            if (i > 0) const SizedBox(width: AppTokens.spaceXs),
            ClipRRect(
              borderRadius: AppTokens.borderCapsule,
              child: Shimmer(
                child: Container(
                  width: _widths[i],
                  height: 22,
                  color: color,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.baseStyle,
    required this.onTap,
    this.expandable = false,
  });

  final String label;
  final bool selected;
  final bool expandable;
  final TextStyle baseStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primaryFixedDim : scheme.onSurfaceVariant;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.only(
          left: AppTokens.spaceMd,
          right: expandable ? AppTokens.spaceSm : AppTokens.spaceMd,
          top: AppTokens.spaceXs,
          bottom: AppTokens.spaceXs,
        ),
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          style: baseStyle.copyWith(
            color: color,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label),
              if (expandable) ...[
                const SizedBox(width: 2),
                Icon(
                  Icons.arrow_drop_down_rounded,
                  size: 18,
                  color: color,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
