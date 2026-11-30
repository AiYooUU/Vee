import 'package:flutter/material.dart';

/// Brand seed colors. Neutrals stay near-black; primary follows the seed.
abstract final class VeeBrand {
  /// Default: electric violet.
  static const Color defaultSeed = Color(0xFF7C5CFF);

  static const List<({String name, Color color})> presets = [
    (name: '电光紫', color: Color(0xFF7C5CFF)),
    (name: '玫红', color: Color(0xFFFF2D55)),
    (name: '珊瑚', color: Color(0xFFFF6B4A)),
    (name: '琥珀', color: Color(0xFFFFB020)),
    (name: '青绿', color: Color(0xFF2EE6A6)),
    (name: '天蓝', color: Color(0xFF3B82F6)),
    (name: '品红', color: Color(0xFFE879F9)),
    (name: '青绿蓝', color: Color(0xFF22D3EE)),
  ];

  static Color seedFromArgb(int? argb) {
    if (argb == null) return defaultSeed;
    return Color(argb);
  }

  static bool isPreset(Color color) =>
      presets.any((p) => p.color.toARGB32() == color.toARGB32());
}
