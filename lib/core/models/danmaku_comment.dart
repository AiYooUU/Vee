import 'package:flutter/material.dart';

/// 一条弹幕。兼容弹弹play JSON（4 字段 p）和 Bilibili XML（8 字段 p）。
class DanmakuComment {
  const DanmakuComment({
    required this.time,
    required this.text,
    required this.color,
    this.mode = 1,
  });

  /// 出现时间（秒）
  final double time;

  final String text;

  final Color color;

  /// 1=滚动, 4=底部, 5=顶部
  final int mode;

  bool get isScroll => mode != 4 && mode != 5;

  static DanmakuComment? tryParse({required String p, required String text}) {
    final content = text.trim();
    if (content.isEmpty) return null;
    final parts = p.split(',');
    if (parts.isEmpty) return null;

    final time = double.tryParse(parts.first.trim()) ?? 0;
    var mode = 1;
    var colorValue = 0xFFFFFF;
    if (parts.length >= 2) {
      mode = int.tryParse(parts[1].trim()) ?? 1;
    }
    if (parts.length >= 4) {
      final third = int.tryParse(parts[2].trim());
      final fourth = int.tryParse(parts[3].trim());
      // Bilibili: time,type,fontSize,color  —— fontSize 通常 18/25
      // 弹弹play: time,mode,color,userId   —— color 通常很大
      if (third != null && third <= 40 && fourth != null) {
        colorValue = fourth;
      } else if (third != null) {
        colorValue = third;
      }
    } else if (parts.length >= 3) {
      colorValue = int.tryParse(parts[2].trim()) ?? 0xFFFFFF;
    }

    return DanmakuComment(
      time: time < 0 ? 0 : time,
      text: content,
      color: Color(0xFF000000 | (colorValue & 0xFFFFFF)),
      mode: mode,
    );
  }
}
