import 'package:flutter/material.dart';

class TabIconData {
  /// Single monochrome SVG; tinted at runtime for idle / selected.
  String svgAsset;
  String label;
  bool isSelected;
  int index;

  AnimationController? animationController;

  TabIconData({
    required this.svgAsset,
    required this.label,
    this.isSelected = false,
    this.index = 0,
    this.animationController,
  });

  static List<TabIconData> tabIconsList = <TabIconData>[
    TabIconData(
      svgAsset: 'assets/icons/search.svg',
      label: '搜索',
      index: 0,
      isSelected: false,
    ),
    TabIconData(
      svgAsset: 'assets/icons/home.svg',
      label: '首页',
      index: 1,
      isSelected: true,
    ),
    TabIconData(
      svgAsset: 'assets/icons/user.svg',
      label: '我的',
      index: 2,
      isSelected: false,
    ),
  ];
}
