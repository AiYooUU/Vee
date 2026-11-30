import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:vee/core/themes/app_tokens.dart';

/// Centered empty placeholder with optional Lottie + supporting copy.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.message,
    this.subtitle,
    this.lottieAsset = 'assets/lotties/no-data.json',
    this.lottieSize = 120,
    this.padding,
    this.actionLabel,
    this.onAction,
    this.showLottie = true,
  });

  final String message;
  final String? subtitle;
  final String lottieAsset;
  final double lottieSize;
  final EdgeInsetsGeometry? padding;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool showLottie;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: padding ?? const EdgeInsets.all(AppTokens.spaceXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showLottie)
              Lottie.asset(
                lottieAsset,
                height: lottieSize,
                width: lottieSize,
                fit: BoxFit.contain,
              ),
            if (showLottie) const SizedBox(height: AppTokens.spaceMd),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: scheme.onSurface.withValues(alpha: 0.55),
                fontWeight: FontWeight.w500,
              ),
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: AppTokens.spaceSm),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
            if (actionLabel != null &&
                actionLabel!.isNotEmpty &&
                onAction != null) ...[
              const SizedBox(height: AppTokens.spaceLg),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
