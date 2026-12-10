import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:vee/core/config/app_config.dart';
import 'package:vee/core/utils/resource_lines.dart';
import 'package:vee/core/enums/danmaku_area.dart';
import 'package:vee/core/enums/danmaku_speed.dart';
import 'package:vee/core/enums/loading_size.dart';
import 'package:vee/core/enums/loading_type.dart';
import 'package:vee/core/enums/video_decode_mode.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/themes/brand.dart';
import 'package:vee/core/utils/tv_form.dart';
import 'package:vee/features/app/providers/app_state_provider.dart';
import 'package:vee/features/user/providers/resource_line_tick.dart';
import 'package:vee/features/user/providers/user_settings_provider.dart';
import 'package:vee/route.dart';
import 'package:vee/shared/providers/brand_seed_provider.dart';
import 'package:vee/shared/providers/theme_provider.dart';
import 'package:vee/shared/ui/v_dialog.dart';
import 'package:vee/shared/ui/v_toast.dart';
import 'package:vee/shared/widgets/app_scaffold.dart';
import 'package:vee/shared/widgets/icon_badge.dart';
import 'package:vee/shared/widgets/app_section_card.dart';
import 'package:vee/shared/widgets/setting_option_dialog.dart';
import 'package:vee/shared/widgets/shape_loading.dart';

class SettingPage extends ConsumerWidget {
  const SettingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appState = ref.watch(appStateProvider);
    final userSettingsAsync = ref.watch(userSettingsProvider);
    ref.watch(resourceLineTickProvider);

    return AppScaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          '设置',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
      ),
      body: userSettingsAsync.when(
        data: (userSettings) => ListView(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.spaceMd,
            AppTokens.spaceSm,
            AppTokens.spaceMd,
            AppTokens.spaceXl,
          ),
          children: [
            _title(context, '站源'),
            AppSectionCard(
              child: Column(
                children: _groupedTiles([
                    ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: _settingIcon(
                        Icons.alt_route,
                        const Color(0xFF3B82F6),
                      ),
                      title: Text(
                        '资源线路',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      trailing: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 148),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                ResourceLines.label(userSettings.resourceLine),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              color: Theme.of(context).colorScheme.outline,
                            ),
                          ],
                        ),
                      ),
                      onTap: () {
                        Navigator.of(context).pushNamed(AppRoute.resourceLine);
                      },
                    ),
                    ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: _settingIcon(
                        Icons.dns_rounded,
                        const Color(0xFF14B8A6),
                      ),
                      title: Text(
                        '站源管理',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.of(context).pushNamed(AppRoute.siteManage);
                      },
                    ), // 站源管理
                    ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: _settingIcon(
                        Icons.cloud_download,
                        const Color(0xFF22C55E),
                      ),
                      title: Text(
                        '更新线路',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      trailing: Icon(
                        Icons.download,
                        color: Theme.of(
                          context,
                        ).colorScheme.primary.withValues(alpha: 0.6),
                      ),
                      onTap: () async {
                        try {
                          await ref
                              .read(appStateProvider.notifier)
                              .saveNewSiteList();
                          if (!context.mounted) return;
                          unawaited(VToast.show(context, message: '更新成功'));
                        } catch (_) {
                          if (!context.mounted) return;
                          unawaited(
                            VToast.show(
                              context,
                              ok: false,
                              message: '更新失败',
                            ),
                          );
                        }
                      },
                    ),
                ]),
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            _title(context, '外观'),
            AppSectionCard(
              child: Column(
                children: _groupedTiles([
                    ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: _settingIcon(
                        Icons.wallpaper_rounded,
                        const Color(0xFF06B6D4),
                      ),
                      title: Text(
                        '背景图片',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      subtitle: Text(
                        userSettings.wallpaperUrl.isNotEmpty
                            ? userSettings.wallpaperUrl
                            : (appState.value?.catalogWallpaperUrl ?? '')
                                    .trim()
                                    .isNotEmpty
                                ? '线路默认'
                                : '未设置',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: Icon(
                        Icons.edit,
                        size: 18,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      onTap: () async {
                        final next = await showWallpaperUrlDialog(
                          context,
                          userSettings.wallpaperUrl,
                        );
                        if (next == null) return;
                        ref
                            .read(userSettingsProvider.notifier)
                            .setWallpaperUrl(next);
                      },
                    ),
                    ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: _settingIcon(
                        Icons.photo_rounded,
                        const Color(0xFFFF8A3D),
                      ),
                      title: Text(
                        '封面大小',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      trailing: Text(
                        _getSizeName(appState.value!.imageSize),
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      onTap: () async {
                        final selected = await showSettingOptionDialog<int>(
                          context: context,
                          title: '封面大小',
                          current: appState.value!.imageSize,
                          options: const [
                            SettingOption(
                              value: 6,
                              label: '超小',
                              subtitle: '6列显示,适合平板',
                            ),
                            SettingOption(
                              value: 4,
                              label: '小',
                              subtitle: '4列显示,偏好紧凑',
                            ),
                            SettingOption(
                              value: 3,
                              label: '中',
                              subtitle: '3列显示,默认显示',
                            ),
                            SettingOption(
                              value: 2,
                              label: '大',
                              subtitle: '2列显示,偏好大图',
                            ),
                            SettingOption(
                              value: 1,
                              label: '超大',
                              subtitle: '单列显示,超大图',
                            ),
                          ],
                        );
                        if (selected != null) {
                          ref
                              .read(appStateProvider.notifier)
                              .setImgSize(selected);
                        }
                      },
                    ), // 视频封面图片大小
                    ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: _settingIcon(
                        Icons.view_agenda_rounded,
                        const Color(0xFF14B8A6),
                      ),
                      title: Text(
                        '封面布局',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      trailing: Text(
                        userSettings.homeWaterfall ? '瀑布流' : '固定',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      onTap: () async {
                        final selected = await showSettingOptionDialog<bool>(
                          context: context,
                          title: '封面布局',
                          current: userSettings.homeWaterfall,
                          options: const [
                            SettingOption(
                              value: false,
                              label: '固定',
                              subtitle: '统一封面比例，整齐网格',
                            ),
                            SettingOption(
                              value: true,
                              label: '瀑布流',
                              subtitle: '按真实比例错落排列，跟随列数',
                            ),
                          ],
                        );
                        if (selected != null) {
                          ref
                              .read(userSettingsProvider.notifier)
                              .setHomeWaterfall(selected);
                        }
                      },
                    ),
                    ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: _settingIcon(
                        Icons.history,
                        const Color(0xFF8B5CF6),
                      ),
                      title: Text(
                        '观看记录',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      onTap: () => ref
                          .read(userSettingsProvider.notifier)
                          .toggleHistory(),
                      trailing: _settingSwitch(
                        value: userSettings.useHistory,
                        onChanged: (_) => ref
                            .read(userSettingsProvider.notifier)
                            .toggleHistory(),
                      ),
                    ), // 观看记录
                    ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: _settingIcon(
                        Icons.grid_view,
                        const Color(0xFF0EA5E9),
                      ),
                      title: Text(
                        '搜索结果',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      trailing: Text(
                        userSettings.useImageResult ? "图片" : "文字",
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      onTap: () async {
                        final selected = await showSettingOptionDialog<bool>(
                          context: context,
                          title: '搜索结果展示',
                          current: userSettings.useImageResult,
                          options: const [
                            SettingOption(
                              value: true,
                              label: '图片',
                              subtitle: '搜索结果以图片展示',
                            ),
                            SettingOption(
                              value: false,
                              label: '文字',
                              subtitle: '搜索结果以纯文字展示',
                            ),
                          ],
                        );
                        if (selected != null) {
                          ref
                              .read(userSettingsProvider.notifier)
                              .setSearchResultMode(selected);
                        }
                      },
                    ), // 搜索结果
                    ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: _settingIcon(
                        Icons.color_lens,
                        const Color(0xFFF59E0B),
                      ),
                      title: Text(
                        '深浅模式',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      trailing: Text(
                        _themeModeLabel(ref.watch(appThemeProvider).value),
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      onTap: () async {
                        final current =
                            ref.read(appThemeProvider).value ?? ThemeMode.system;
                        final selected = await showSettingOptionDialog<ThemeMode>(
                          context: context,
                          title: '深浅模式',
                          current: current,
                          options: const [
                            SettingOption(value: ThemeMode.system, label: '跟随系统'),
                            SettingOption(value: ThemeMode.light, label: '浅色'),
                            SettingOption(value: ThemeMode.dark, label: '深色'),
                          ],
                        );
                        if (selected != null) {
                          await ref
                              .read(appThemeProvider.notifier)
                              .setThemeMode(selected);
                        }
                      },
                    ),
                    ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: _settingIcon(
                        Icons.palette_outlined,
                        const Color(0xFFEC4899),
                      ),
                      title: Text(
                        '主题色',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      // subtitle: Text(
                      //   VeeBrand.presets
                      //       .firstWhere(
                      //         (p) =>
                      //             p.color.toARGB32() ==
                      //             ref.watch(brandSeedProvider).toARGB32(),
                      //         orElse: () => (
                      //           name: '自定义',
                      //           color: ref.watch(brandSeedProvider),
                      //         ),
                      //       )
                      //       .name,
                      //   style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      //     color: Theme.of(context).colorScheme.onSurfaceVariant,
                      //   ),
                      // ),
                      trailing: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: ref.watch(brandSeedProvider),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Theme.of(
                              context,
                            ).colorScheme.outline.withValues(alpha: 0.35),
                          ),
                        ),
                      ),
                      onTap: () => _pickBrandSeed(context, ref),
                    ),
                    ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: _settingIcon(
                        Icons.tv_rounded,
                        const Color(0xFF0EA5E9),
                      ),
                      title: Text(
                        '界面模式',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      subtitle: Text(
                        '电视盒子、投影仪可切到电视界面',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: Text(
                        TvForm.mode.label,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      onTap: () => _pickUiMode(context),
                    ),
                ]),
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            _title(context, '隐私'),
            AppSectionCard(
              child: Column(
                children: _groupedTiles([
                    ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: _settingIcon(
                        Icons.fingerprint,
                        const Color(0xFFEF4444),
                      ),
                      title: Text(
                        '隐私记录验证',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      subtitle: Text(
                        '进入隐私记录前验证指纹或锁屏',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      onTap: () => ref
                          .read(userSettingsProvider.notifier)
                          .setProtectPrivateLists(
                            !userSettings.protectPrivateLists,
                          ),
                      trailing: _settingSwitch(
                        value: userSettings.protectPrivateLists,
                        onChanged: (v) {
                          ref
                              .read(userSettingsProvider.notifier)
                              .setProtectPrivateLists(v);
                        },
                      ),
                    ),                
                ]),
              ),
            ),
            // 分割
            const SizedBox(height: AppTokens.spaceMd),
            _title(context, '播放'),
            AppSectionCard(
              child: Column(
                children: _groupedTiles([
                    ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: IconBadge(
                        color: const Color(0xFFEF4444),
                        child: SvgPicture.asset(
                          'assets/icons/ad.svg',
                          width: 18,
                          height: 18,
                          colorFilter: const ColorFilter.mode(
                            Colors.white,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                      title: Text(
                        '去除广告',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      subtitle: Text(
                        '播放异常时可关闭',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      onTap: () => ref
                          .read(userSettingsProvider.notifier)
                          .setSkipAd(!userSettings.skipAd),
                      trailing: _settingSwitch(
                        value: userSettings.skipAd,
                        onChanged: (v) => ref
                            .read(userSettingsProvider.notifier)
                            .setSkipAd(v),
                      ),
                    ), // 去除广告
                    ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: _settingIcon(
                        Icons.play_circle,
                        const Color(0xFFF43F5E),
                      ),
                      title: Text(
                        '自动播放',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      onTap: () => ref
                          .read(userSettingsProvider.notifier)
                          .toggleAutoPlay(),
                      trailing: _settingSwitch(
                        value: userSettings.autoPlay,
                        onChanged: (_) => ref
                            .read(userSettingsProvider.notifier)
                            .toggleAutoPlay(),
                      ),
                    ), // 自动播放
                    ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: _settingIcon(
                        Icons.picture_in_picture_alt,
                        const Color(0xFF10B981),
                      ),
                      title: Text(
                        '画中画',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      onTap: () => ref
                          .read(userSettingsProvider.notifier)
                          .togglePicInPic(),
                      trailing: _settingSwitch(
                        value: userSettings.picInPic,
                        onChanged: (_) => ref
                            .read(userSettingsProvider.notifier)
                            .togglePicInPic(),
                      ),
                    ), // 画中画
                    ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: _settingIcon(
                        Icons.memory,
                        const Color(0xFF7C3AED),
                      ),
                      title: Text(
                        '解码设置',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      trailing: Text(
                        userSettings.decodeMode.label,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      onTap: () async {
                        final selected =
                            await showSettingOptionDialog<VideoDecodeMode>(
                              context: context,
                              title: '解码设置',
                              current: userSettings.decodeMode,
                              options: [
                                for (final mode in VideoDecodeMode.values)
                                  SettingOption(
                                    value: mode,
                                    label: mode.label,
                                    subtitle: switch (mode) {
                                      VideoDecodeMode.auto => '优先硬解，失败后自动软解',
                                      VideoDecodeMode.hardware => '仅硬解，兼容一般但省电',
                                      VideoDecodeMode.software =>
                                        '强制软解，兼容更好更耗电',
                                    },
                                  ),
                              ],
                            );
                        if (selected != null) {
                          ref
                              .read(userSettingsProvider.notifier)
                              .setDecodeMode(selected);
                        }
                      },
                    ), // 解码设置
                    ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -1),
                      leading: _settingIcon(
                        Icons.subtitles,
                        const Color(0xFF38BDF8),
                      ),
                      title: Text(
                        '弹幕',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      onTap: () => ref
                          .read(userSettingsProvider.notifier)
                          .setDanmakuEnabled(!userSettings.danmakuEnabled),
                      trailing: _settingSwitch(
                        value: userSettings.danmakuEnabled,
                        onChanged: (v) {
                          ref
                              .read(userSettingsProvider.notifier)
                              .setDanmakuEnabled(v);
                        },
                      ),
                    ),
                    if (userSettings.danmakuEnabled) ...[
                      ListTile(
                        dense: true,
                        visualDensity: const VisualDensity(vertical: -1),
                        leading: _settingIcon(
                          Icons.splitscreen,
                          const Color(0xFFA855F7),
                        ),
                        title: Text(
                          '弹幕区域',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(fontWeight: FontWeight.w400),
                        ),
                        trailing: Text(
                          userSettings.danmakuArea.label,
                          maxLines: 1,
                          softWrap: false,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        onTap: () async {
                          final selected = await showSettingSliderDialog(
                            context: context,
                            title: '弹幕区域',
                            value: userSettings.danmakuArea.percent,
                            min: 25,
                            max: 100,
                            divisions: 3,
                            labelOf: (v) =>
                                '${DanmakuArea.fromPercent(v).percent}%',
                          );
                          if (selected != null) {
                            ref
                                .read(userSettingsProvider.notifier)
                                .setDanmakuArea(
                                  DanmakuArea.fromPercent(selected),
                                );
                          }
                        },
                      ),
                      ListTile(
                        dense: true,
                        visualDensity: const VisualDensity(vertical: -1),
                        leading: _settingIcon(
                          Icons.format_size,
                          const Color(0xFFFB7185),
                        ),
                        title: Text(
                          '字体最小值',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(fontWeight: FontWeight.w400),
                        ),
                        trailing: Text(
                          '${userSettings.danmakuFontSizeMin}',
                          maxLines: 1,
                          softWrap: false,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        onTap: () async {
                          final selected = await showSettingSliderDialog(
                            context: context,
                            title: '弹幕字体最小值',
                            value: userSettings.danmakuFontSizeMin,
                            min: 8,
                            max: 19,
                            divisions: 11,
                            labelOf: (v) => '$v',
                          );
                          if (selected != null) {
                            ref
                                .read(userSettingsProvider.notifier)
                                .setDanmakuFontSizeMin(selected);
                          }
                        },
                      ),
                      ListTile(
                        dense: true,
                        visualDensity: const VisualDensity(vertical: -1),
                        leading: _settingIcon(
                          Icons.speed,
                          const Color(0xFF84CC16),
                        ),
                        title: Text(
                          '滚动速度',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(fontWeight: FontWeight.w400),
                        ),
                        trailing: Text(
                          userSettings.danmakuSpeed.label,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        onTap: () async {
                          final selected =
                              await showSettingOptionDialog<DanmakuSpeed>(
                                context: context,
                                title: '滚动速度',
                                current: userSettings.danmakuSpeed,
                                options: [
                                  for (final speed in DanmakuSpeed.values)
                                    SettingOption(
                                      value: speed,
                                      label: speed.label,
                                      subtitle: speed.subtitle,
                                    ),
                                ],
                              );
                          if (selected != null) {
                            ref
                                .read(userSettingsProvider.notifier)
                                .setDanmakuSpeed(selected);
                          }
                        },
                      ),
                      ListTile(
                        dense: true,
                        visualDensity: const VisualDensity(vertical: -1),
                        leading: _settingIcon(
                          Icons.link,
                          const Color(0xFF0284C7),
                        ),
                        title: Text(
                          '弹幕 API',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(fontWeight: FontWeight.w400),
                        ),
                        subtitle: Text(
                          userSettings.danmakuApiUrl.isNotEmpty
                              ? userSettings.danmakuApiUrl
                              : AppConfig.danmakuApiUrl.isNotEmpty
                              ? AppConfig.danmakuApiUrl
                              : '未配置',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        trailing: Icon(
                          Icons.edit,
                          size: 18,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        onTap: () async {
                          final current = userSettings.danmakuApiUrl.isEmpty
                              ? AppConfig.danmakuApiUrl
                              : userSettings.danmakuApiUrl;
                          final next = await showDanmakuApiUrlDialog(
                            context,
                            current,
                          );
                          if (next == null) return;
                          ref
                              .read(userSettingsProvider.notifier)
                              .setDanmakuApiUrl(next);
                        },
                      ),
                    ],
                ]),
              ),
            ),
          ],
        ),
        error: (_, _) => const Center(child: Text('设置暂时打不开')),
        loading: () => const ShapeLoading(
          size: LoadingSize.medium,
          type: LoadingType.square,
        ),
      ),
    );
  }
}

Future<void> _pickUiMode(BuildContext context) async {
  final selected = await showSettingOptionDialog<UiMode>(
    context: context,
    title: '界面模式',
    current: TvForm.mode,
    options: const [
      SettingOption(
        value: UiMode.auto,
        label: '自动',
        subtitle: 'Android TV 自动用电视界面',
      ),
      SettingOption(value: UiMode.tv, label: '电视', subtitle: '遥控器操作，横屏全屏'),
      SettingOption(value: UiMode.phone, label: '手机', subtitle: '触屏操作'),
    ],
  );
  if (selected != null) await applyUiMode(selected);
}

Future<void> _pickBrandSeed(BuildContext context, WidgetRef ref) {
  return VDialog.show<void>(
    context: context,
    builder: (ctx) => _BrandSeedDialog(
      seed: ref.read(brandSeedProvider),
      onSelected: (color) async {
        await ref.read(brandSeedProvider.notifier).setSeed(color);
        if (ctx.mounted) Navigator.pop(ctx);
      },
    ),
  );
}

class _BrandSwatch extends StatelessWidget {
  const _BrandSwatch({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: AppTokens.borderCapsule,
      child: SizedBox(
        width: 64,
        child: Column(
          children: [
            AnimatedContainer(
              duration: AppTokens.durationFast,
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? scheme.onSurface : scheme.outlineVariant,
                  width: selected ? 2.5 : 1,
                ),
                boxShadow: selected ? AppTokens.softShadowSm(scheme) : null,
              ),
              child: selected
                  ? Icon(
                      Icons.check,
                      size: 18,
                      color: color.computeLuminance() > 0.45
                          ? const Color(0xFF0C0C12)
                          : Colors.white,
                    )
                  : null,
            ),
            const SizedBox(height: AppTokens.spaceXs),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandSeedDialog extends StatefulWidget {
  const _BrandSeedDialog({required this.seed, required this.onSelected});

  final Color seed;
  final Future<void> Function(Color color) onSelected;

  @override
  State<_BrandSeedDialog> createState() => _BrandSeedDialogState();
}

class _BrandSeedDialogState extends State<_BrandSeedDialog> {
  late HSVColor _hsv;
  final _red = TextEditingController();
  final _green = TextEditingController();
  final _blue = TextEditingController();
  var _writingRgb = false;

  @override
  void initState() {
    super.initState();
    _hsv = HSVColor.fromColor(widget.seed);
    _writeRgb();
  }

  @override
  void dispose() {
    _red.dispose();
    _green.dispose();
    _blue.dispose();
    super.dispose();
  }

  void _writeRgb() {
    final color = _hsv.toColor();
    final argb = color.toARGB32();
    _writingRgb = true;
    _red.text = '${(argb >> 16) & 0xFF}';
    _green.text = '${(argb >> 8) & 0xFF}';
    _blue.text = '${argb & 0xFF}';
    _writingRgb = false;
  }

  void _setHsv(HSVColor next) {
    setState(() => _hsv = next);
    _writeRgb();
  }

  void _onRgbEdited() {
    if (_writingRgb) return;
    final red = int.tryParse(_red.text);
    final green = int.tryParse(_green.text);
    final blue = int.tryParse(_blue.text);
    if (red == null || green == null || blue == null) return;
    setState(() {
      _hsv = HSVColor.fromColor(
        Color.fromARGB(
          255,
          red.clamp(0, 255),
          green.clamp(0, 255),
          blue.clamp(0, 255),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final picked = _hsv.toColor();
    final onPicked = picked.computeLuminance() > 0.45
        ? const Color(0xFF0C0C12)
        : Colors.white;
    final current = picked.toARGB32();

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.spaceLg,
          AppTokens.spaceXl,
          AppTokens.spaceLg,
          AppTokens.spaceLg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '主题色',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: AppTokens.spaceXs),
            Text(
              '点预设立即生效，或自定义颜色。',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: AppTokens.spaceLg),
            Wrap(
              spacing: AppTokens.spaceSm,
              runSpacing: AppTokens.spaceMd,
              children: [
                for (final preset in VeeBrand.presets)
                  _BrandSwatch(
                    color: preset.color,
                    label: preset.name,
                    selected: preset.color.toARGB32() == current,
                    onTap: () => widget.onSelected(preset.color),
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceLg),
            _SvPad(
              hsv: _hsv,
              onChanged: (saturation, value) => _setHsv(
                _hsv.withSaturation(saturation).withValue(value),
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: picked,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                ),
                const SizedBox(width: AppTokens.spaceSm),
                Expanded(
                  child: _HueBar(
                    hue: _hsv.hue,
                    onChanged: (hue) => _setHsv(_hsv.withHue(hue)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceMd),
            Row(
              children: [
                _RgbField(label: 'R', controller: _red, onChanged: _onRgbEdited),
                const SizedBox(width: AppTokens.spaceSm),
                _RgbField(
                  label: 'G',
                  controller: _green,
                  onChanged: _onRgbEdited,
                ),
                const SizedBox(width: AppTokens.spaceSm),
                _RgbField(label: 'B', controller: _blue, onChanged: _onRgbEdited),
              ],
            ),
            const SizedBox(height: AppTokens.spaceLg),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: picked,
                foregroundColor: onPicked,
              ),
              onPressed: () => widget.onSelected(picked),
              child: const Text('使用此颜色'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SvPad extends StatelessWidget {
  const _SvPad({required this.hsv, required this.onChanged});

  final HSVColor hsv;
  final void Function(double saturation, double value) onChanged;

  void _update(Offset local, Size size) {
    final saturation = (local.dx / size.width).clamp(0.0, 1.0);
    final value = (1 - local.dy / size.height).clamp(0.0, 1.0);
    onChanged(saturation, value);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 148,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return GestureDetector(
            onPanDown: (details) => _update(details.localPosition, size),
            onPanUpdate: (details) => _update(details.localPosition, size),
            child: CustomPaint(
              painter: _SvPainter(hsv.hue),
              child: CustomPaint(
                painter: _ThumbPainter(
                  Offset(
                    hsv.saturation * size.width,
                    (1 - hsv.value) * size.height,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HueBar extends StatelessWidget {
  const _HueBar({required this.hue, required this.onChanged});

  final double hue;
  final ValueChanged<double> onChanged;

  void _update(Offset local, double width) {
    onChanged((local.dx / width).clamp(0.0, 1.0) * 360);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 18,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            onPanDown: (details) =>
                _update(details.localPosition, constraints.maxWidth),
            onPanUpdate: (details) =>
                _update(details.localPosition, constraints.maxWidth),
            child: CustomPaint(
              painter: const _HuePainter(),
              child: CustomPaint(
                painter: _ThumbPainter(
                  Offset(hue / 360 * constraints.maxWidth, 9),
                  radius: 8,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RgbField extends StatelessWidget {
  const _RgbField({
    required this.label,
    required this.controller,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        children: [
          TextField(
            controller: controller,
            onChanged: (_) => onChanged(),
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 3,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              counterText: '',
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              filled: true,
              fillColor: scheme.surfaceContainerLowest,
              border: OutlineInputBorder(borderRadius: AppTokens.borderCard),
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _SvPainter extends CustomPainter {
  const _SvPainter(this.hue);

  final double hue;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final hueColor = HSVColor.fromAHSV(1, hue, 1, 1).toColor();
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(12)),
      Paint()
        ..shader = LinearGradient(
          colors: [Colors.white, hueColor],
        ).createShader(rect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(12)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _SvPainter oldDelegate) => oldDelegate.hue != hue;
}

class _HuePainter extends CustomPainter {
  const _HuePainter();

  static const _colors = [
    Color(0xFFFF0000),
    Color(0xFFFFFF00),
    Color(0xFF00FF00),
    Color(0xFF00FFFF),
    Color(0xFF0000FF),
    Color(0xFFFF00FF),
    Color(0xFFFF0000),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(9)),
      Paint()..shader = const LinearGradient(colors: _colors).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ThumbPainter extends CustomPainter {
  const _ThumbPainter(this.center, {this.radius = 9});

  final Offset center;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(center, radius, Paint()..color = Colors.white);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0xFF1A1A1A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _ThumbPainter oldDelegate) =>
      oldDelegate.center != center || oldDelegate.radius != radius;
}

Widget _settingIcon(IconData icon, Color color) =>
    IconBadge(icon: icon, color: color);

Widget _settingSwitch({
  required bool value,
  required ValueChanged<bool> onChanged,
}) {
  return SizedBox(
    width: 46,
    height: 26,
    child: FittedBox(
      fit: BoxFit.contain,
      alignment: Alignment.centerRight,
      child: Switch(
        value: value,
        onChanged: onChanged,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    ),
  );
}

List<Widget> _groupedTiles(List<Widget> tiles) {
  return [
    for (var i = 0; i < tiles.length; i++) ...[
      tiles[i],
      if (i != tiles.length - 1) const _InsetDivider(),
    ],
  ];
}

class _InsetDivider extends StatelessWidget {
  const _InsetDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 0.6,
      thickness: 0.6,
      indent: 72,
      endIndent: AppTokens.spaceLg,
      color: Theme.of(
        context,
      ).colorScheme.outlineVariant.withValues(alpha: 0.3),
    );
  }
}

/// 标题
Widget _title(BuildContext context, String content) {
  return Padding(
    padding: const EdgeInsets.fromLTRB(
      AppTokens.spaceXs,
      AppTokens.spaceSm,
      AppTokens.spaceXs,
      AppTokens.spaceSm,
    ),
    child: Text(
      content,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

String _themeModeLabel(ThemeMode? mode) {
  switch (mode) {
    case ThemeMode.light:
      return '浅色';
    case ThemeMode.dark:
      return '深色';
    default:
      return '跟随系统';
  }
}

/// 获取图片大小
String _getSizeName(int size) {
  switch (size) {
    case 6:
      return "超小";
    case 4:
      return "小";
    case 3:
      return "中";
    case 2:
      return "大";
    case 1:
      return "超大";
    default:
      return "中";
  }
}

/// 全局背景图 URL 编辑；保存空串即关闭背景图。
Future<String?> showWallpaperUrlDialog(BuildContext context, String current) {
  final controller = TextEditingController(text: current);
  return showDialog<String>(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(
          '背景图片',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            hintText: 'https://example.com/bg.jpg',
            hintStyle: Theme.of(context).textTheme.bodySmall,
            border: InputBorder.none,
            filled: true,
            helperText: '填写网络图片地址；清空后回退线路默认或主题底色',
            helperStyle: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              '取消',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, ''),
            child: const Text('清空'),
          ),
          MaterialButton(
            color: Theme.of(context).colorScheme.primaryContainer,
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(
              '保存',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// 弹幕 API 地址编辑
Future<String?> showDanmakuApiUrlDialog(BuildContext context, String current) {
  final controller = TextEditingController(text: current);
  return showDialog<String>(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(
          '弹幕 API',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            hintText: 'http://IP:9321/TOKEN',
            hintStyle: Theme.of(context).textTheme.bodySmall,
            border: InputBorder.none,
            filled: true,
            helperText: '格式：http://IP:9321/TOKEN',
            helperStyle: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              '取消',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, ''),
            child: const Text('恢复默认'),
          ),
          MaterialButton(
            color: Theme.of(context).colorScheme.primaryContainer,
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(
              '保存',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      );
    },
  );
}
