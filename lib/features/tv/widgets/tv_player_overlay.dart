import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/features/play/models/play_state.dart';
import 'package:vee/features/tv/tv_tokens.dart';

/// 播放器操作层：顶部片名和时间，底部进度条和按键提示。
/// [seekPreview] 不为空时进度条显示拖动目标，并在中间放大显示目标时间。
class TvPlayerOverlay extends StatelessWidget {
  const TvPlayerOverlay({
    super.key,
    required this.visible,
    required this.play,
    required this.title,
    required this.seekPreview,
  });

  final bool visible;
  final PlayState play;
  final String title;
  final Duration? seekPreview;

  @override
  Widget build(BuildContext context) {
    final episodes = play.playUrlList;
    final index = play.currentVideoIndex;
    final episode = index >= 0 && index < episodes.length
        ? episodes[index].name
        : '';
    final vendors = play.playUrlsMap.keys.toList();
    final vendor = vendors.isEmpty
        ? ''
        : vendors[play.currentVendorIndex.clamp(0, vendors.length - 1)];
    final side = context.tvs(40);

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xB3000000),
                        Color(0x00000000),
                        Color(0x00000000),
                        Color(0xCC000000),
                      ],
                      stops: [0, 0.25, 0.6, 1],
                    ),
                  ),
                ),
                Positioned(
                  top: context.tvs(24),
                  left: side,
                  right: side,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: TvTokens.textPrimary,
                              ),
                            ),
                            SizedBox(height: context.tvs(4)),
                            Text(
                              tvMetaLine([
                                episode,
                                vendor,
                                if (play.playbackSpeed != 1.0)
                                  '${play.playbackSpeed}x',
                              ]),
                              style: const TextStyle(
                                fontSize: 13,
                                color: TvTokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const _Clock(),
                    ],
                  ),
                ),
                Positioned(
                  left: side,
                  right: side,
                  bottom: context.tvs(26),
                  child: _BottomBar(play: play, seekPreview: seekPreview),
                ),
              ],
            ),
          ),
          if (seekPreview != null)
            Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(context.tvs(12)),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.tvs(22),
                    vertical: context.tvs(10),
                  ),
                  child: Text(
                    '${Vee.formatDuration(seekPreview!)} / ${Vee.formatDuration(play.duration)}',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: TvTokens.textPrimary,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
          if (!play.isPlaying &&
              play.hasController &&
              !play.showVideoLoading &&
              play.errorMessage.isEmpty &&
              seekPreview == null)
            Center(
              child: Icon(
                Icons.pause_circle_filled_rounded,
                size: context.tvs(72),
                color: Colors.white70,
              ),
            ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.play, required this.seekPreview});

  final PlayState play;
  final Duration? seekPreview;

  @override
  Widget build(BuildContext context) {
    final total = play.duration.inMilliseconds;
    final current = (seekPreview ?? play.position).inMilliseconds;
    final buffered = play.buffered.inMilliseconds;
    double ratio(int value) => total <= 0 ? 0 : (value / total).clamp(0.0, 1.0);
    const timeStyle = TextStyle(
      fontSize: 13,
      color: TvTokens.textSecondary,
      fontFeatures: [FontFeature.tabularFigures()],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = context.tvs(4);
            final knob = context.tvs(seekPreview == null ? 10 : 14);
            return SizedBox(
              height: knob,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  _bar(width, height, Colors.white24),
                  _bar(width * ratio(buffered), height, Colors.white38),
                  _bar(width * ratio(current), height, TvTokens.accent),
                  Positioned(
                    left: (width * ratio(current) - knob / 2).clamp(
                      0,
                      width - knob,
                    ),
                    child: Container(
                      width: knob,
                      height: knob,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        SizedBox(height: context.tvs(8)),
        Row(
          children: [
            Text(
              Vee.formatDuration(seekPreview ?? play.position),
              style: timeStyle,
            ),
            const Spacer(),
            const Text(
              '↑ 设置   ↓ 选集   ←→ 快退快进   OK 暂停',
              style: TextStyle(fontSize: 12, color: TvTokens.textTertiary),
            ),
            const Spacer(),
            Text(Vee.formatDuration(play.duration), style: timeStyle),
          ],
        ),
      ],
    );
  }

  Widget _bar(double width, double height, Color color) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(height),
      ),
    );
  }
}

class _Clock extends StatefulWidget {
  const _Clock();

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String two(int value) => value.toString().padLeft(2, '0');
    return Text(
      '${two(_now.hour)}:${two(_now.minute)}',
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: TvTokens.textPrimary,
      ),
    );
  }
}
