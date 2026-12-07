import 'package:flutter/material.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/utils/custom_menu.dart';
import 'package:vee/core/utils/play_url_format_cache.dart';
import 'package:vee/features/search/models/result_state.dart';
import 'package:vee/route.dart';
import 'package:vee/shared/widgets/app_section_card.dart';

class TextUI extends StatelessWidget {
  final SearchItem item;

  const TextUI({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AppSectionCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: AppTokens.borderPanel,
        onTap: () {
          PlayUrlFormatCache.instance.prefetch(item.site, item.video);
          Navigator.pushNamed(
            context,
            AppRoute.play,
            arguments: {'site': item.site, 'video': item.video},
          );
        },
        onLongPress: item.site.key == 'douban'
            ? null
            : () => showCustomMenu(context, item.site, item.video),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spaceSm,
            vertical: AppTokens.spaceMd,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.spaceSm,
                  vertical: AppTokens.spaceXs,
                ),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: AppTokens.borderCard,
                ),
                child: Text(
                  item.site.displayName,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.spaceXl),
              Expanded(
                child: Text(
                  item.video.vodName ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
                ),
              ),
              if (item.site.key != 'douban')
                IconButton(
                  tooltip: '更多',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 28,
                    height: 28,
                  ),
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: scheme.onSurfaceVariant,
                  ),
                  onPressed: () =>
                      showCustomMenu(context, item.site, item.video),
                  icon: const Icon(Icons.more_horiz_rounded, size: 20),
                ),
                const SizedBox(width: AppTokens.spaceMd),
            ],
          ),
        ),
      ),
    );
  }
}
