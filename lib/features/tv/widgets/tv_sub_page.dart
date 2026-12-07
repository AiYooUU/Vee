import 'package:flutter/material.dart';
import 'package:vee/features/tv/tv_tokens.dart';

/// 设置里推进去的二级页：大标题、说明，下面是内容。返回键退出。
class TvSubPage extends StatelessWidget {
  const TvSubPage({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;

  /// 标题右侧的按钮，比如「添加线路」。
  final Widget? action;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TvTokens.background,
      body: Padding(
        padding: EdgeInsets.fromLTRB(
          context.tvs(120),
          context.tvs(32),
          context.tvs(120),
          context.tvs(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: TvTokens.textPrimary,
                        ),
                      ),
                      if (subtitle != null) ...[
                        SizedBox(height: context.tvs(4)),
                        Text(
                          subtitle!,
                          style: const TextStyle(color: TvTokens.textTertiary),
                        ),
                      ],
                    ],
                  ),
                ),
                ?action,
              ],
            ),
            SizedBox(height: context.tvs(18)),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
