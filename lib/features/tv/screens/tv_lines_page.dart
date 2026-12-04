import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/models/custom_resource_line.dart';
import 'package:vee/core/utils/resource_lines.dart';
import 'package:vee/features/tv/screens/tv_line_gate_page.dart';
import 'package:vee/features/tv/tv_line_actions.dart';
import 'package:vee/features/tv/tv_routes.dart';
import 'package:vee/features/tv/tv_tokens.dart';
import 'package:vee/features/tv/widgets/tv_dialog.dart';
import 'package:vee/features/tv/widgets/tv_focus.dart';
import 'package:vee/features/tv/widgets/tv_sub_page.dart';
import 'package:vee/features/user/providers/resource_line_tick.dart';
import 'package:vee/features/user/providers/user_settings_provider.dart';
import 'package:vee/shared/ui/v_toast.dart';

/// 已保存的线路：切换、编辑、删除，以及添加。
class TvLinesPage extends ConsumerStatefulWidget {
  const TvLinesPage({super.key});

  @override
  ConsumerState<TvLinesPage> createState() => _TvLinesPageState();
}

class _TvLinesPageState extends ConsumerState<TvLinesPage> {
  bool _busy = false;

  Future<void> _add() async {
    final saved = await Navigator.of(
      context,
    ).push<bool>(tvRoute<bool>(const TvLineGatePage()));
    if (saved == true && mounted) setState(() {});
  }

  Future<void> _edit(CustomResourceLine line) async {
    if (line.kind != CustomLineKind.remote) {
      await VToast.show(context, message: '本地线路请在手机端修改', ok: false);
      return;
    }
    final saved = await Navigator.of(context).push<bool>(
      tvRoute<bool>(TvLineGatePage(existing: line, selectOnSave: false)),
    );
    if (saved == true && mounted) setState(() {});
  }

  Future<void> _select(CustomResourceLine line) async {
    if (_busy) return;
    final current = ref.read(userSettingsProvider).value?.resourceLine ?? '';
    if (line.key == current) return;
    setState(() => _busy = true);
    await applyTvResourceLine(
      ref,
      context,
      line.key,
      success: '已切换至${line.name}',
    );
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _delete(CustomResourceLine line) async {
    if (_busy) return;
    final ok = await showTvConfirm(
      context: context,
      title: '删除线路',
      message: '确定删除「${line.name}」？',
      confirmLabel: '删除',
    );
    if (!ok || !mounted) return;
    final selected = ref.read(userSettingsProvider).value?.resourceLine;
    await ResourceLines.delete(line.id);
    if (!mounted) return;
    ref.read(resourceLineTickProvider.notifier).bump();
    if (selected != line.key) {
      setState(() {});
      return;
    }
    final next = ResourceLines.loadAll().firstOrNull;
    if (next == null) {
      // 没有线路了：外壳会重新弹出添加线路页。
      ref.read(userSettingsProvider.notifier).setResourceLine('');
      ref.read(resourceLineTickProvider.notifier).bump();
      Navigator.pop(context);
      return;
    }
    setState(() => _busy = true);
    await applyTvResourceLine(
      ref,
      context,
      next.key,
      success: '已切换至${next.name}',
    );
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _open(CustomResourceLine line) async {
    final current = ref.read(userSettingsProvider).value?.resourceLine ?? '';
    final action = await showTvChoice<String>(
      context: context,
      title: line.name,
      current: line.key == current ? 'use' : null,
      options: const [
        TvChoice(value: 'use', label: '使用此线路'),
        TvChoice(value: 'refresh', label: '重新拉取'),
        TvChoice(value: 'edit', label: '编辑'),
        TvChoice(value: 'delete', label: '删除'),
      ],
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'use':
        await _select(line);
      case 'refresh':
        await _refresh(line);
      case 'edit':
        await _edit(line);
      case 'delete':
        await _delete(line);
    }
  }

  Future<void> _refresh(CustomResourceLine line) async {
    if (_busy) return;
    setState(() => _busy = true);
    await applyTvResourceLine(ref, context, line.key, success: '线路已更新');
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(resourceLineTickProvider);
    final current = ref.watch(userSettingsProvider).value?.resourceLine ?? '';
    final lines = ResourceLines.loadAll();

    return TvSubPage(
      title: '资源线路',
      subtitle: lines.isEmpty ? '还没有线路' : '确认键可以使用、重新拉取、编辑或删除',
      action: TvChip(
        label: '添加线路',
        icon: Icons.add_rounded,
        filled: true,
        autofocus: lines.isEmpty,
        onPressed: _busy ? null : _add,
      ),
      child: Stack(
        children: [
          if (lines.isEmpty)
            const Center(
              child: Text(
                '添加一条远程线路后即可浏览',
                style: TextStyle(color: TvTokens.textTertiary),
              ),
            )
          else
            ListView.separated(
              clipBehavior: Clip.none,
              padding: EdgeInsets.all(context.tvs(4)),
              itemCount: lines.length,
              separatorBuilder: (_, _) => SizedBox(height: context.tvs(8)),
              itemBuilder: (context, index) {
                final line = lines[index];
                final selected = line.key == current;
                return TvListTile(
                  autofocus: selected || (current.isEmpty && index == 0),
                  leading: Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: selected ? TvTokens.accent : TvTokens.textTertiary,
                  ),
                  title: line.name,
                  subtitle: line.sourceLabel,
                  trailing: selected ? const Text('使用中') : null,
                  onPressed: _busy ? null : () => _open(line),
                );
              },
            ),
          if (_busy)
            const Positioned(
              right: 0,
              top: 0,
              child: SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: TvTokens.accent,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
