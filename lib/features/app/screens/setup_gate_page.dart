import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vee/core/config/app_config.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/route.dart';
import 'package:vee/shared/ui/v_toast.dart';
import 'package:vee/shared/widgets/app_scaffold.dart';

/// 在添加线路之前显示全屏引导页
/// 在添加线路之前不显示底部导航
class SetupGatePage extends StatelessWidget {
  const SetupGatePage({super.key});

  Future<void> _openGuide(BuildContext context) async {
    final raw = AppConfig.guideUrl.trim();
    if (raw.isEmpty) return;
    final uri = Uri.tryParse(raw);
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
      if (!context.mounted) return;
      await VToast.show(context, message: '教程地址无效', ok: false);
      return;
    }
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      await VToast.show(context, message: '无法打开教程页面', ok: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hasGuide = AppConfig.guideUrl.trim().isNotEmpty;

    return AppScaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                  minWidth: constraints.maxWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.spaceXl,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: AppTokens.spaceXl),
                      Column(
                        children: [
                          Icon(
                            Icons.movie_filter_outlined,
                            size: 56,
                            color: scheme.primary,
                          ),
                          const SizedBox(height: AppTokens.spaceLg),
                          Text(
                            'Vee',
                            style: textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: AppTokens.spaceMd),
                          Text(
                            '添加资源线路之后即可浏览、搜索和播放。',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                              height: 1,
                            ),
                          ),
                          const SizedBox(height: AppTokens.spaceLg),
                          FilledButton.icon(
                            onPressed: () => Navigator.pushNamed(
                              context,
                              AppRoute.resourceLine,
                            ),
                            icon: const Icon(Icons.add_link_rounded),
                            label: const Text('添加资源线路'),
                          ),
                          if (hasGuide) ...[
                            const SizedBox(height: AppTokens.spaceMd),
                            TextButton.icon(
                              onPressed: () => _openGuide(context),
                              icon: const Icon(Icons.menu_book_outlined),
                              label: const Text('设置教程'),
                            ),
                          ],
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(
                          top: AppTokens.spaceXl,
                          bottom: AppTokens.spaceLg,
                        ),
                        child: Column(
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: AppTokens.borderCard,
                                boxShadow: AppTokens.softShadowSm(scheme),
                              ),
                              child: ClipRRect(
                                borderRadius: AppTokens.borderCard,
                                child: Image.asset(
                                  'assets/images/naimo.jpg',
                                  width: 148,
                                  height: 148,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppTokens.spaceMd),
                            Text(
                              '关注公众号获取长期维护的线路',
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
