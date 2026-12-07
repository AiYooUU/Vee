import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:vee/core/models/custom_resource_line.dart';
import 'package:vee/core/utils/resource_lines.dart';
import 'package:vee/features/app/providers/app_state_provider.dart';
import 'package:vee/features/tv/push/tv_push_hub.dart';
import 'package:vee/features/tv/push/tv_push_server.dart';
import 'package:vee/features/tv/tv_line_actions.dart';
import 'package:vee/features/tv/tv_tokens.dart';
import 'package:vee/features/tv/widgets/tv_focus.dart';
import 'package:vee/features/tv/widgets/tv_keyboard.dart';
import 'package:vee/features/user/providers/user_settings_provider.dart';
import 'package:vee/shared/ui/v_toast.dart';

enum _Field { name, url }

/// 门禁保存期间先按住，避免线路 key 一写入就把这一页拆掉。
class TvGateHold extends Notifier<bool> {
  @override
  bool build() => false;

  void hold(bool value) => state = value;
}

final tvGateHoldProvider = NotifierProvider<TvGateHold, bool>(TvGateHold.new);

/// 添加或编辑远程线路。
/// 左边是二维码，手机扫码后把地址推到电视；右边是名称、地址和确认。
/// [exitOnCancel] 为真时，取消直接退出应用（未添加线路的门禁）。
class TvLineGatePage extends ConsumerStatefulWidget {
  const TvLineGatePage({
    super.key,
    this.existing,
    this.exitOnCancel = false,
    this.selectOnSave = true,
    this.initialName,
    this.initialUrl,
  });

  final CustomResourceLine? existing;
  final bool exitOnCancel;
  final bool selectOnSave;

  /// 外壳收到线路推送后带着内容打开本页。
  final String? initialName;
  final String? initialUrl;

  @override
  ConsumerState<TvLineGatePage> createState() => _TvLineGatePageState();
}

class _TvLineGatePageState extends ConsumerState<TvLineGatePage> {
  late final TvPushHub _hub;
  VoidCallback? _releaseClaim;
  String _name = '';
  String _url = '';
  String? _error;
  String? _savedId;
  _Field? _active;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _name = widget.initialName ?? existing?.name ?? '';
    _url = widget.initialUrl ?? existing?.location ?? '';
    _hub = ref.read(tvPushHubProvider);
    _releaseClaim = _hub.claimLines(_onPush);
    unawaited(_hub.start());
  }

  @override
  void dispose() {
    _releaseClaim?.call();
    super.dispose();
  }

  void _onPush(TvPushEvent event) {
    if (!mounted || _busy) return;
    final nextUrl = event.text.trim();
    final nextName = event.name.trim();
    setState(() {
      if (nextUrl.isNotEmpty) _url = nextUrl;
      if (nextName.isNotEmpty) {
        _name = nextName;
      } else if (_name.trim().isEmpty && ResourceLines.isHttpUrl(_url)) {
        _name = Uri.parse(_url).host;
      }
      _error = null;
    });
    unawaited(VToast.show(context, message: '已收到手机推送'));
  }

  void _append(String text) {
    setState(() {
      if (_active == _Field.url) {
        _url += text;
      } else {
        _name += text;
      }
      _error = null;
    });
  }

  void _backspace() {
    setState(() {
      if (_active == _Field.url) {
        if (_url.isEmpty) return;
        _url = _url.substring(0, _url.length - 1);
      } else {
        if (_name.isEmpty) return;
        _name = _name.substring(0, _name.length - 1);
      }
    });
  }

  KeyEventResult _onHardwareKey(FocusNode node, KeyEvent event) {
    if (_active == null || _busy || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      _backspace();
      return KeyEventResult.handled;
    }
    final char = event.character;
    if (char == null || char.isEmpty || char == '\n' || char == '\t') {
      return KeyEventResult.ignored;
    }
    _append(char);
    return KeyEventResult.handled;
  }

  Future<void> _confirm() async {
    if (_busy) return;
    var name = _name.trim();
    final url = _url.trim();
    if (!ResourceLines.isHttpUrl(url)) {
      setState(() => _error = '地址需为 http 或 https');
      await VToast.show(context, message: '地址需为 http 或 https', ok: false);
      return;
    }
    if (name.isEmpty) name = Uri.parse(url).host;
    if (name.isEmpty) {
      setState(() => _error = '请填写线路名称');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    final existing = widget.existing;
    final line = CustomResourceLine(
      id:
          existing?.id ??
          _savedId ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      location: url,
      kind: CustomLineKind.remote,
    );
    _savedId = line.id;
    try {
      if (existing?.kind == CustomLineKind.local) {
        await ResourceLines.deleteSnapshot(existing?.snapshotPath);
      }
      await ResourceLines.upsert(
        line.copyWith(clearFileName: true, clearSnapshot: true),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '保存失败';
      });
      await VToast.show(context, message: '保存失败', ok: false);
      return;
    }
    if (!mounted) return;

    final current = ref.read(userSettingsProvider).value?.resourceLine ?? '';
    final shouldSelect = widget.selectOnSave || line.key == current;
    final hold = ref.read(tvGateHoldProvider.notifier);
    if (widget.exitOnCancel) hold.hold(true);
    try {
      if (shouldSelect) {
        final ok = await applyTvResourceLine(
          ref,
          context,
          line.key,
          success: existing == null ? '已添加${line.name}' : '已更新${line.name}',
        );
        if (!ok) {
          if (mounted) setState(() => _busy = false);
          return;
        }
      } else if (mounted) {
        await VToast.show(context, message: '已更新${line.name}', ok: true);
      }
      if (!widget.exitOnCancel && mounted) {
        Navigator.pop(context, true);
      }
    } finally {
      if (widget.exitOnCancel) hold.hold(false);
    }
  }

  void _cancel() {
    if (_busy) return;
    if (widget.exitOnCancel) {
      SystemNavigator.pop();
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(appStateProvider);
    final editing = widget.existing != null;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_active != null) {
          setState(() => _active = null);
          return;
        }
        _cancel();
      },
      child: Scaffold(
        backgroundColor: TvTokens.background,
        body: Focus(
          // 只拦实体键盘，不参与方向键遍历，否则会挡住确认→键盘。
          canRequestFocus: false,
          skipTraversal: true,
          onKeyEvent: _onHardwareKey,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              context.tvs(40),
              context.tvs(28),
              context.tvs(40),
              context.tvs(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _qrSide()),
                SizedBox(width: context.tvs(40)),
                Expanded(child: _form(editing)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _qrSide() {
    return ValueListenableBuilder<String?>(
      valueListenable: _hub.address,
      builder: (context, address, _) => ValueListenableBuilder<bool>(
        valueListenable: _hub.starting,
        builder: (context, starting, _) => TvPushQrCard(
          address: address,
          starting: starting,
          hint: '用手机扫描二维码，填写线路地址后推送到电视',
        ),
      ),
    );
  }

  Widget _form(bool editing) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          editing ? '编辑线路' : '添加线路',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: TvTokens.textPrimary,
          ),
        ),
        SizedBox(height: context.tvs(6)),
        Text(
          widget.exitOnCancel ? '添加一条远程线路后即可使用。取消将退出应用。' : '确认键输入，或用手机扫码推送',
          style: const TextStyle(color: TvTokens.textTertiary),
        ),
        SizedBox(height: context.tvs(16)),
        _field('线路名称', _name, _Field.name, '例如：我的线路'),
        SizedBox(height: context.tvs(12)),
        _field('线路地址', _url, _Field.url, 'https://'),
        if (_error != null) ...[
          SizedBox(height: context.tvs(8)),
          Text(_error!, style: const TextStyle(color: Color(0xFFFF6B6B))),
        ],
        SizedBox(height: context.tvs(16)),
        Row(
          children: [
            Expanded(
              child: TvChip(
                label: _busy ? '保存中' : '确认',
                filled: true,
                expand: true,
                onPressed: _busy ? null : _confirm,
              ),
            ),
            SizedBox(width: context.tvs(12)),
            Expanded(
              child: TvChip(
                label: '取消',
                expand: true,
                onPressed: _busy ? null : _cancel,
              ),
            ),
          ],
        ),
        SizedBox(height: context.tvs(12)),
        Expanded(
          // 键盘始终挂着，确认/取消才能向下移入；未选字段时输入落到名称。
          child: TvSearchKeyboard(
            searchLabel: '确认',
            symbols: true,
            autofocusFirstKey: false,
            onChar: (text) {
              if (_active == null) {
                setState(() => _active = _Field.name);
              }
              _append(text);
            },
            onBackspace: () {
              if (_active == null) {
                setState(() => _active = _Field.name);
              }
              _backspace();
            },
            onClear: () => setState(() {
              _active ??= _Field.name;
              if (_active == _Field.url) {
                _url = '';
              } else {
                _name = '';
              }
            }),
            onSpace: () {
              if (_active == null || _active == _Field.name) {
                if (_active == null) setState(() => _active = _Field.name);
                _append(' ');
              }
            },
            onSearch: _confirm,
          ),
        ),
      ],
    );
  }

  Widget _field(String label, String value, _Field field, String hint) {
    final active = _active == field;
    final radius = BorderRadius.circular(context.tvs(TvTokens.radiusButton));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: TvTokens.textSecondary)),
        SizedBox(height: context.tvs(6)),
        TvFocusable(
          autofocus: field == _Field.name,
          glow: false,
          borderRadius: radius,
          onPressed: () => setState(() => _active = field),
          onFocusChange: (focused) {
            if (!focused || _active == field) return;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted || _active == field) return;
              setState(() => _active = field);
            });
          },
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: active ? 0.14 : 0.06),
              borderRadius: radius,
            ),
            child: SizedBox(
              height: context.tvs(48),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: context.tvs(14)),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value.isEmpty ? hint : value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: value.isEmpty
                          ? TvTokens.textTertiary
                          : TvTokens.textPrimary,
                      fontSize: 17,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 推送二维码卡片：推送页和线路页共用。
class TvPushQrCard extends StatelessWidget {
  const TvPushQrCard({
    super.key,
    required this.address,
    required this.starting,
    required this.hint,
  });

  final String? address;
  final bool starting;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final size = context.tvs(220);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(context.tvs(18)),
          ),
          child: Padding(
            padding: EdgeInsets.all(context.tvs(12)),
            child: address == null
                ? SizedBox(
                    width: size,
                    height: size,
                    child: Center(
                      child: starting
                          ? const CircularProgressIndicator(
                              color: TvTokens.accent,
                            )
                          : const Text(
                              '推送服务未启动\n请检查网络',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.black54),
                            ),
                    ),
                  )
                : QrImageView(
                    data: address!,
                    size: size,
                    backgroundColor: Colors.white,
                    padding: EdgeInsets.zero,
                  ),
          ),
        ),
        SizedBox(height: context.tvs(14)),
        Text(
          address ?? '手机与电视需在同一网络',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: TvTokens.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: context.tvs(6)),
        Text(
          hint,
          textAlign: TextAlign.center,
          style: const TextStyle(color: TvTokens.textTertiary),
        ),
      ],
    );
  }
}
