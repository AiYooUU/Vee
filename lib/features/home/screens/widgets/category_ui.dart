import 'package:flutter/material.dart';
import 'package:vee/core/models/category.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/themes/vee_colors.dart';

/// Horizontal category chips with a sliding selection pill (no InkWell flash).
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

    final selectionChanged = oldWidget.selected != widget.selected;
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
    return widget.categories.indexWhere((c) => c == widget.selected);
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
                    label: widget.categories[i].name,
                    selected: i == _selectedIndex,
                    baseStyle: baseStyle,
                    onTap: () {
                      final category = widget.categories[i];
                      if (category == widget.selected) return;
                      widget.onChanged(category);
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

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.baseStyle,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final TextStyle baseStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.spaceMd,
          vertical: AppTokens.spaceXs,
        ),
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          style: baseStyle.copyWith(
            color: selected ? scheme.primaryFixedDim : scheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
          child: Text(label),
        ),
      ),
    );
  }
}
