import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:vee/core/enums/loading_size.dart';
import 'package:vee/core/enums/loading_type.dart';

class ShapeLoading extends StatelessWidget {
  final LoadingSize size;
  final LoadingType type;
  final String? text;

  /// 为 null 时用主题 surface；播放器等场景可传 [Colors.black] / [Colors.transparent]
  final Color? backgroundColor;

  const ShapeLoading({
    super.key,
    required this.size,
    this.text,
    required this.type,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    int height;
    int width;
    String lottiePath = '';

    String content = text ?? '';

    switch (size) {
      case LoadingSize.small:
        height = 50;
        width = 50;
        break;
      case LoadingSize.medium:
        height = 100;
        width = 100;
        break;
      case LoadingSize.large:
        height = 150;
        width = 150;
        break;
    }

    switch (type) {
      case LoadingType.square:
        lottiePath = 'assets/lotties/loading-square.json';
        break;

      case LoadingType.point:
        lottiePath = 'assets/lotties/loading-point.json';
        break;

      case LoadingType.file:
        lottiePath = 'assets/lotties/loading-search.json';
        break;
    }

    return Container(
      color: backgroundColor ?? Theme.of(context).colorScheme.surface,
      child: Center(
        child: SizedBox(
          height: height.toDouble(),
          width: width.toDouble(),
          child: content.isEmpty
              ? Lottie.asset(lottiePath)
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(child: Lottie.asset(lottiePath)),
                    const SizedBox(height: 10),
                    Text(
                      content,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
