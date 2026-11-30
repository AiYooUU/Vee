import 'package:flutter/material.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/route.dart';

class SiteDrawer extends StatefulWidget {
  final List<Site> sites;
  final Site? current;
  final Function(Site site) onSiteChange;
  const SiteDrawer({
    super.key,
    required this.sites,
    required this.onSiteChange,
    this.current,
  });

  @override
  State<SiteDrawer> createState() => _SiteDrawerState();
}

class _SiteDrawerState extends State<SiteDrawer> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final showFilter = widget.sites.length >= 8;
    final query = _query.trim().toLowerCase();
    final visible = query.isEmpty
        ? widget.sites
        : widget.sites
              .where((site) => site.displayName.toLowerCase().contains(query))
              .toList();

    return Container(
      padding: const EdgeInsets.all(AppTokens.spaceLg),
      width: (width * 0.55).clamp(220.0, 320.0),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: AppTokens.borderPanel,
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.spaceXs,
                AppTokens.spaceSm,
                AppTokens.spaceXs,
                AppTokens.spaceMd,
              ),
              child: Text(
                '站源列表',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            if (showFilter) ...[
              TextField(
                onChanged: (value) => setState(() => _query = value),
                style: Theme.of(context).textTheme.labelLarge,
                decoration: InputDecoration(
                  isDense: true,
                  visualDensity: VisualDensity.compact,
                  hintText: '过滤站源',
                  prefixIcon: const Icon(Icons.search_rounded, size: 18),
                  border: OutlineInputBorder(
                    borderRadius: AppTokens.borderCapsule,
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: scheme.surfaceContainerHigh,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: AppTokens.spaceSm,
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
            ],
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: visible.isEmpty
                    ? Center(
                        child: Text(
                          '没有匹配的站源',
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      )
                    : ListView.separated(
                        itemCount: visible.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          color: scheme.outlineVariant.withValues(alpha: 0.45),
                        ),
                        itemBuilder: (context, index) {
                          final site = visible[index];
                          final selected = widget.current?.key == site.key;
                          return ListTile(
                            dense: true,
                            visualDensity: const VisualDensity(vertical: -2),
                            selected: selected,
                            shape: RoundedRectangleBorder(
                              borderRadius: AppTokens.borderCard,
                            ),
                            title: Text(
                              site.displayName,
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                    color: selected ? scheme.primary : null,
                                  ),
                            ),
                            trailing: selected
                                ? Icon(
                                    Icons.check_rounded,
                                    color: scheme.primary,
                                    size: 18,
                                  )
                                : null,
                            onTap: () {
                              widget.onSiteChange(site);
                              Navigator.of(context).pop();
                            },
                          );
                        },
                      ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceSm),
            SizedBox(
              width: double.infinity,
              child: MaterialButton(
                color: scheme.primary,
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pushNamed(AppRoute.siteManage);
                },
                child:  Text('站源管理',style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: scheme.onPrimary,
                ),),
              ),
              // child: TextButton.icon(
              //   onPressed: () {
              //     Navigator.of(context).pop();
              //     Navigator.of(context).pushNamed(AppRoute.siteManage);
              //   },
              //   icon: const Icon(Icons.tune_rounded, size: 18),
              //   label: const Text('站源管理'),
              // ),
            ),
          ],
        ),
      ),
    );
  }
}
