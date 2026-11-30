import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/features/cast/models/cast_state.dart';
import 'package:vee/features/cast/providers/cast_provider.dart';
import 'package:vee/features/play/providers/play_provider.dart';
import 'package:vee/shared/ui/v_capsule.dart';
import 'package:vee/shared/widgets/app_empty_state.dart';
import 'package:vee/shared/widgets/app_scaffold.dart';
import 'package:vee/shared/widgets/app_section_card.dart';

class CastPage extends ConsumerStatefulWidget {
  const CastPage({
    super.key,
    required this.site,
    required this.video,
    required this.playUrlList,
    required this.currentIndex,
    this.initialPosition,
    this.playUrlMap,
  });

  final Site site;
  final Video video;
  final List<PlayUrl> playUrlList;
  final int currentIndex;
  final Duration? initialPosition;
  final Map<String, List<PlayUrl>>? playUrlMap;

  @override
  ConsumerState<CastPage> createState() => _CastPageState();
}

class _CastPageState extends ConsumerState<CastPage> {
  bool _seeking = false;
  Duration _dragPosition = Duration.zero;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final play = ref.read(playProvider.notifier);
      try {
        await play.controller?.pause();
      } catch (_) {}
      await ref
          .read(castProvider.notifier)
          .onInitialize(
            widget.site,
            widget.video,
            widget.playUrlList,
            widget.currentIndex,
            initialPosition: widget.initialPosition,
            playUrlMap: widget.playUrlMap,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(castProvider);
    final notifier = ref.read(castProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final timeReady =
        state.connectedDevice != null && state.duration > Duration.zero;
    final maxMs = timeReady ? state.duration.inMilliseconds.toDouble() : 1.0;
    final displayPosition = _seeking ? _dragPosition : state.position;
    final timeLabel = timeReady
        ? '${Vee.formatDuration(displayPosition)} / ${Vee.formatDuration(state.duration)}'
        : '--:-- / --:--';
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final notifier = ref.read(castProvider.notifier);
        notifier.persistHistory();
        final bookmark = notifier.currentBookmark();
        if (context.mounted) Navigator.of(context).pop(bookmark);
      },
      child: AppScaffold(
        appBar: AppBar(
          title: Text(
            '投屏管理',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          actions: [
            TextButton(
              onPressed: notifier.searchDevices,
              child: const Text('查找'),
            ),
            TextButton(
              onPressed: () async {
                final bookmark = ref
                    .read(castProvider.notifier)
                    .currentBookmark();
                await notifier.stopRemoteCast();
                if (context.mounted) Navigator.of(context).pop(bookmark);
              },
              child: const Text('停止'),
            ),
          ],
        ),
        body: Column(
          children: [
            if (state.videoTitle.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.spaceLg,
                  AppTokens.spaceSm,
                  AppTokens.spaceLg,
                  0,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    state.videoTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            Expanded(
              flex: 2,
              child: state.isSearching && state.devices.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : state.devices.isEmpty
                  ? AppEmptyState(
                      message: state.exception.isNotEmpty
                          ? state.exception
                          : '未找到投屏设备',
                      subtitle: '请确认手机与电视在同一 Wi‑Fi 后点击「查找」',
                      lottieSize: 100,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppTokens.spaceLg,
                        AppTokens.spaceMd,
                        AppTokens.spaceLg,
                        AppTokens.spaceSm,
                      ),
                      itemCount: state.devices.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppTokens.spaceSm),
                      itemBuilder: (context, index) {
                        final d = state.devices[index];
                        final selected = state.connectedDevice?.id == d.id;
                        final tag = d.protocol == CastProtocol.chromecast
                            ? 'Chromecast'
                            : 'DLNA';
                        return AppSectionCard(
                          shadow: false,
                          radius: AppTokens.borderCard,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.spaceSm,
                            vertical: AppTokens.spaceXs,
                          ),
                          child: ListTile(
                            leading: Icon(
                              d.protocol == CastProtocol.chromecast
                                  ? Icons.cast
                                  : Icons.tv,
                              color: selected
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                            title: Text(
                              d.displayName,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(
                                top: AppTokens.spaceXs,
                              ),
                              child: Row(
                                children: [
                                  VCapsule(
                                    selected: selected,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppTokens.spaceSm,
                                      vertical: 2,
                                    ),
                                    child: Text(
                                      tag,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: selected
                                                ? scheme.primary
                                                : scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                  if (selected) ...[
                                    const SizedBox(width: AppTokens.spaceXs),
                                    Text(
                                      '当前设备',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            trailing: FilledButton.tonal(
                              onPressed: () => notifier.startRemoteCast(d),
                              child: Text(selected ? '重连' : '选择'),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (state.exception.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.spaceLg,
                ),
                child: Text(
                  state.exception,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.error,
                  ),
                ),
              ),
            AppSectionCard(
              margin: EdgeInsets.fromLTRB(
                AppTokens.spaceLg,
                AppTokens.spaceSm,
                AppTokens.spaceLg,
                AppTokens.spaceLg + bottomInset,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.spaceMd,
                vertical: AppTokens.spaceMd,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(timeLabel, style: Theme.of(context).textTheme.bodySmall),
                  Slider(
                    inactiveColor: scheme.surfaceContainerHighest,
                    activeColor: scheme.primary,
                    value: timeReady
                        ? displayPosition.inMilliseconds.toDouble().clamp(
                            0,
                            maxMs,
                          )
                        : 0,
                    min: 0,
                    max: maxMs,
                    onChangeStart: !timeReady
                        ? null
                        : (v) {
                            setState(() {
                              _seeking = true;
                              _dragPosition = Duration(milliseconds: v.toInt());
                            });
                          },
                    onChanged: !timeReady
                        ? null
                        : (v) {
                            setState(() {
                              _dragPosition = Duration(milliseconds: v.toInt());
                            });
                          },
                    onChangeEnd: !timeReady
                        ? null
                        : (v) async {
                            final pos = Duration(milliseconds: v.toInt());
                            setState(() {
                              _dragPosition = pos;
                              _seeking = false;
                            });
                            await notifier.seekTo(pos);
                          },
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        iconSize: 40,
                        onPressed: notifier.prevVideo,
                        icon: const Icon(Icons.skip_previous_rounded),
                      ),
                      IconButton(
                        iconSize: 48,
                        onPressed: state.isPlaying
                            ? notifier.pauseRemoteCast
                            : notifier.resumeRemoteCast,
                        icon: Icon(
                          state.isPlaying
                              ? Icons.pause_circle_filled_rounded
                              : Icons.play_circle_filled_rounded,
                          color: scheme.primary,
                        ),
                      ),
                      IconButton(
                        iconSize: 40,
                        onPressed: notifier.nextVideo,
                        icon: const Icon(Icons.skip_next_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
