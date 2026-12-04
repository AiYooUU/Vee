import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/features/tv/push/tv_push_hub.dart';
import 'package:vee/features/tv/push/tv_push_server.dart';
import 'package:vee/features/tv/screens/tv_line_gate_page.dart';
import 'package:vee/features/tv/tv_tokens.dart';
import 'package:vee/features/tv/widgets/tv_focus.dart';

/// 推送页：二维码 + 最近推送。点最近的一条再执行一次。
class TvPushPage extends ConsumerWidget {
  const TvPushPage({super.key, required this.onReplay});

  final ValueChanged<TvPushEvent> onReplay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hub = ref.watch(tvPushHubProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.tvs(48),
        context.tvs(12),
        context.tvs(48),
        context.tvs(28),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ValueListenableBuilder<String?>(
              valueListenable: hub.address,
              builder: (context, address, _) => ValueListenableBuilder<bool>(
                valueListenable: hub.starting,
                builder: (context, starting, _) => TvPushQrCard(
                  address: address,
                  starting: starting,
                  hint: '手机扫码后可推送搜索词、线路地址或播放链接',
                ),
              ),
            ),
          ),
          SizedBox(width: context.tvs(40)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TvSectionTitle(
                  '最近推送',
                  trailing: Align(
                    alignment: Alignment.centerRight,
                    child: TvChip(
                      autofocus: true,
                      label: '重启服务',
                      icon: Icons.refresh_rounded,
                      dense: true,
                      onPressed: hub.restart,
                    ),
                  ),
                ),
                SizedBox(height: context.tvs(12)),
                Expanded(
                  child: ValueListenableBuilder<List<TvPushEvent>>(
                    valueListenable: hub.recent,
                    builder: (context, recent, _) {
                      if (recent.isEmpty) {
                        return const Center(
                          child: Text(
                            '还没有收到推送',
                            style: TextStyle(color: TvTokens.textTertiary),
                          ),
                        );
                      }
                      return ListView.separated(
                        clipBehavior: Clip.none,
                        padding: EdgeInsets.all(context.tvs(4)),
                        itemCount: recent.length,
                        separatorBuilder: (_, _) =>
                            SizedBox(height: context.tvs(8)),
                        itemBuilder: (context, index) {
                          final event = recent[index];
                          return TvListTile(
                            leading: Icon(_icon(event.kind)),
                            title: event.name.isEmpty
                                ? event.text
                                : '${event.name}  ${event.text}',
                            subtitle:
                                '${event.kind.label} · ${_time(event.time)}',
                            trailing: const Text('再次执行'),
                            onPressed: () => onReplay(event),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static IconData _icon(TvPushKind kind) => switch (kind) {
    TvPushKind.search => Icons.search_rounded,
    TvPushKind.line => Icons.hub_outlined,
    TvPushKind.play => Icons.play_circle_outline_rounded,
  };

  static String _time(DateTime time) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
  }
}
