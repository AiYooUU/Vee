import 'package:flutter/material.dart';

/// Two-column waterfall (masonry) grid: each column stacks with fixed spacing,
/// so uneven item heights do not leave large row gaps.
class MasonryGrid extends StatelessWidget {
  const MasonryGrid({
    super.key,
    required this.children,
    this.crossAxisCount = 2,
    this.mainAxisSpacing = 12,
    this.crossAxisSpacing = 12,
  }) : assert(crossAxisCount >= 1);

  final List<Widget> children;
  final int crossAxisCount;
  final double mainAxisSpacing;
  final double crossAxisSpacing;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();

    final columns = List.generate(crossAxisCount, (_) => <Widget>[]);
    for (var i = 0; i < children.length; i++) {
      columns[i % crossAxisCount].add(children[i]);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var c = 0; c < crossAxisCount; c++) ...[
          if (c > 0) SizedBox(width: crossAxisSpacing),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < columns[c].length; i++) ...[
                  if (i > 0) SizedBox(height: mainAxisSpacing),
                  columns[c][i],
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
