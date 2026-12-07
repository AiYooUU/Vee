import 'package:flutter/material.dart';
import 'package:vee/core/themes/app_tokens.dart';

/// Section header (title + optional trailing action) above [child].
class VSection extends StatelessWidget {
  const VSection({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.trailingLabel,
    this.onTrailingTap,
    this.padding = const EdgeInsets.symmetric(horizontal: AppTokens.spaceLg),
  });

  final String title;
  final String? subtitle;
  final String? trailingLabel;
  final VoidCallback? onTrailingTap;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Text(
                    //   title,
                    //   style: textTheme.titleMedium?.copyWith(
                    //     fontWeight: FontWeight.w600,
                    //   ),
                    // ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: AppTokens.spaceXs),
                      Text(
                        subtitle!,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailingLabel != null && onTrailingTap != null)
                TextButton(
                  onPressed: onTrailingTap,
                  child: Text(trailingLabel!),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMd),
          child,
        ],
      ),
    );
  }
}
