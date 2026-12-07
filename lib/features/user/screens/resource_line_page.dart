import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vee/core/config/app_config.dart';
import 'package:vee/core/models/custom_resource_line.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/utils/resource_lines.dart';
import 'package:vee/features/app/providers/app_state_provider.dart';
import 'package:vee/features/user/providers/resource_line_tick.dart';
import 'package:vee/features/user/providers/user_settings_provider.dart';
import 'package:vee/shared/ui/v_capsule.dart';
import 'package:vee/shared/ui/v_toast.dart';
import 'package:vee/shared/widgets/app_scaffold.dart';
import 'package:vee/shared/widgets/app_section_card.dart';
import 'package:vee/shared/widgets/app_dialogs.dart';

/// 用户自行添加、可增删改的资源线路。App 不内置线路。
class ResourceLinePage extends ConsumerStatefulWidget {
  const ResourceLinePage({super.key});

  @override
  ConsumerState<ResourceLinePage> createState() => _ResourceLinePageState();
}

class _ResourceLinePageState extends ConsumerState<ResourceLinePage> {
  List<CustomResourceLine> _lines = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _lines = ResourceLines.loadAll();
  }

  Future<void> _openGuide() async {
    final raw = AppConfig.guideUrl.trim();
    if (raw.isEmpty) return;
    final uri = Uri.tryParse(raw);
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
      if (!mounted) return;
      await VToast.show(context, message: '教程地址无效', ok: false);
      return;
    }
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      await VToast.show(context, message: '无法打开教程页面', ok: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final current = ref.watch(userSettingsProvider).value?.resourceLine ?? '';

    return PopScope(
      canPop: !_busy,
      child: AppScaffold(
        backgroundColor: scheme.surface,
        appBar: AppBar(
          title: Text(
            '资源线路',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          actions: [
            if (AppConfig.guideUrl.trim().isNotEmpty)
              TextButton.icon(
                onPressed: _busy ? null : _openGuide,
                icon: const Icon(Icons.menu_book_outlined),
                label: const Text('设置教程'),
              ),
          ],
        ),
        body: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.spaceMd,
                AppTokens.spaceSm,
                AppTokens.spaceMd,
                AppTokens.spaceXl,
              ),
              children: [
                // _sectionTitle(context, '资源线路'),
                AppSectionCard(
                  child: Column(
                    children: [
                      if (_lines.isEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppTokens.spaceLg,
                            AppTokens.spaceMd,
                            AppTokens.spaceLg,
                            AppTokens.spaceSm,
                          ),
                          child: Text(
                            'Vee 不内置任何线路。线路可以是远程 JSON 地址或本机 JSON 文件，可追加任意条，选中后即可在站源管理里调整。',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  height: 1.4,
                                ),
                          ),
                        ),
                      for (final line in _lines)
                        _lineTile(
                          context,
                          title: line.name,
                          subtitle: line.sourceLabel,
                          selected: current == line.key,
                          onTap: () => _select(line.key),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: '修改',
                                onPressed: _busy ? null : () => _edit(line),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: '删除',
                                onPressed: _busy ? null : () => _delete(line),
                                icon: Icon(
                                  Icons.delete_outline,
                                  color: scheme.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ListTile(
                        leading: Icon(Icons.add, color: scheme.primary),
                        title: Text(
                          '添加线路',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        onTap: _busy ? null : _add,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_busy)
              Positioned.fill(
                child: ColoredBox(
                  color: Theme.of(context).colorScheme.scrim.withValues(
                    alpha: 0.28,
                  ),
                  child: const Center(child: CircularProgressIndicator()),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _lineTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      dense: true,
      onTap: _busy ? null : onTap,
      leading: Icon(
        selected ? Icons.check_circle : Icons.circle_outlined,
        color: selected ? scheme.primary : scheme.outline,
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
      ),
      trailing: trailing,
    );
  }

  Future<void> _add() async {
    final line = await _showEditor();
    if (line == null || !mounted) return;
    _publish();
    await _select(line.key);
  }

  Future<void> _edit(CustomResourceLine currentLine) async {
    final line = await _showEditor(existing: currentLine);
    if (line == null || !mounted) return;
    _publish();
    final selected = ref.read(userSettingsProvider).value?.resourceLine;
    if (selected == line.key) {
      ref.read(userSettingsProvider.notifier).setResourceLine(line.key);
      await _reloadSites(success: '已更新${line.name}');
    }
  }

  Future<void> _delete(CustomResourceLine line) async {
    final ok = await showAppConfirmDialog(
      context: context,
      title: '删除线路',
      message: '确定删除「${line.name}」？已缓存的站源会在切换线路后更新。',
      confirmLabel: '删除',
      isDestructive: true,
    );
    if (ok != true || !mounted) return;

    final selected = ref.read(userSettingsProvider).value?.resourceLine;
    await ResourceLines.delete(line.id);
    if (!mounted) return;
    _publish();
    if (selected == line.key) {
      await _select(ResourceLines.normalizeKey(null));
    }
  }

  void _publish() {
    setState(() => _lines = ResourceLines.loadAll());
    ref.read(resourceLineTickProvider.notifier).bump();
  }

  Future<CustomResourceLine?> _showEditor({CustomResourceLine? existing}) {
    return showAppDialog<CustomResourceLine>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _CustomLineEditor(existing: existing),
    );
  }

  Future<void> _select(String key) async {
    final current = ref.read(userSettingsProvider).value?.resourceLine ?? '';
    if (_busy || key == current) return;

    await ref.read(appStateProvider.notifier).rememberHomeForLine(current);
    ref.read(userSettingsProvider.notifier).setResourceLine(key);
    final ok = await _reloadSites(success: '已切换至${ResourceLines.label(key)}');
    if (!ok && mounted) {
      ref
          .read(userSettingsProvider.notifier)
          .setResourceLine(ResourceLines.normalizeKey(current));
    }
  }

  Future<bool> _reloadSites({required String success}) async {
    setState(() => _busy = true);
    try {
      await ref.read(appStateProvider.notifier).saveNewSiteList();
      if (!mounted) return true;
      _toast(success, ok: true);
      return true;
    } catch (_) {
      if (!mounted) return false;
      _toast('线路拉取失败，请检查地址后重试', ok: false);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toast(String message, {required bool ok}) {
    VToast.show(context, message: message, ok: ok);
  }
}

// Widget _sectionTitle(BuildContext context, String content) {
//   return Padding(
//     padding: const EdgeInsets.fromLTRB(
//       AppTokens.spaceXs,
//       AppTokens.spaceSm,
//       AppTokens.spaceXs,
//       AppTokens.spaceSm,
//     ),
//     child: Text(
//       content,
//       style: Theme.of(context).textTheme.titleSmall?.copyWith(
//         color: Theme.of(context).colorScheme.onSurfaceVariant,
//         fontWeight: FontWeight.w600,
//       ),
//     ),
//   );
// }

class _CustomLineEditor extends StatefulWidget {
  const _CustomLineEditor({this.existing});

  final CustomResourceLine? existing;

  @override
  State<_CustomLineEditor> createState() => _CustomLineEditorState();
}

class _CustomLineEditorState extends State<_CustomLineEditor> {
  late final TextEditingController _name;
  late final TextEditingController _location;
  late CustomLineKind _kind;
  String? _fileName;
  String? _pickedPath;
  List<int>? _bytes;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _name = TextEditingController(text: existing?.name ?? '');
    _location = TextEditingController(text: existing?.location ?? '');
    _kind = existing?.kind ?? CustomLineKind.remote;
    _fileName = existing?.fileName;
  }

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final editing = widget.existing != null;

    return PopScope(
      canPop: !_saving,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.spaceLg,
          AppTokens.spaceLg,
          AppTokens.spaceLg,
          AppTokens.spaceMd,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                editing ? '编辑线路' : '添加线路',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              TextField(
                controller: _name,
                autofocus: true,
                textInputAction: TextInputAction.next,
                decoration:  InputDecoration(
                  labelText: '线路名称',
                  labelStyle: TextStyle(fontSize: textTheme.bodyMedium?.fontSize),
                  hintText: '例如：我的线路',
                  hintStyle: TextStyle(fontSize: textTheme.bodySmall?.fontSize),
                  filled: true,
                  border: InputBorder.none,
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              TextField(
                controller: _location,
                keyboardType: _kind == CustomLineKind.remote
                    ? TextInputType.url
                    : TextInputType.text,
                minLines: 1,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: _kind == CustomLineKind.remote
                      ? '站源地址'
                      : 'JSON 文件路径',
                  labelStyle: TextStyle(fontSize: textTheme.bodyMedium?.fontSize),
                  hintText: _kind == CustomLineKind.remote
                      ? 'https://example.com/sites.json'
                      : '选择文件，或粘贴本机路径',
                  hintStyle: TextStyle(fontSize: textTheme.bodySmall?.fontSize),
                  filled: true,
                  border: InputBorder.none,
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              Row(
                children: [
                  for (final kind in CustomLineKind.values) ...[
                    if (kind != CustomLineKind.values.first)
                      const SizedBox(width: AppTokens.spaceSm),
                    VCapsule(
                      selected: _kind == kind,
                      onTap: _saving
                          ? null
                          : () {
                              setState(() {
                                _kind = kind;
                                _bytes = null;
                                _pickedPath = null;
                                _error = null;
                              });
                            },
                      child: Text(
                        kind == CustomLineKind.remote ? '远程地址' : '本地文件',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              fontWeight: _kind == kind
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: _kind == kind
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ),
                  ],
                ],
              ),

              if (_kind == CustomLineKind.local) ...[
                const SizedBox(height: AppTokens.spaceSm),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _saving ? null : _pickFile,
                    icon: const Icon(Icons.folder_open),
                    label: Text(
                      _fileName == null ? '选择 JSON 文件' : '已选 $_fileName',
                    ),
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: AppTokens.spaceSm),
                Text(
                  _error!,
                  style: textTheme.bodySmall?.copyWith(color: scheme.error),
                ),
              ],
              const SizedBox(height: AppTokens.spaceMd),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: AppTokens.spaceSm),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? '保存中' : '保存'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickFile() async {
    try {
      const group = XTypeGroup(label: 'JSON', extensions: ['json']);
      final file = await openFile(acceptedTypeGroups: [group]);
      if (!mounted || file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _fileName = file.name;
        _bytes = bytes;
        _pickedPath = file.path;
        if (file.path.isNotEmpty) {
          _location.text = file.path;
        }
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = '无法打开文件选择器');
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '请填写线路名称');
      return;
    }

    final existing = widget.existing;
    final location = _location.text.trim();
    var line = CustomResourceLine(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      location: location,
      kind: _kind,
      fileName: _kind == CustomLineKind.local ? _fileName : null,
      snapshotPath: _kind == CustomLineKind.local
          ? existing?.snapshotPath
          : null,
    );

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      if (_kind == CustomLineKind.remote) {
        if (!ResourceLines.isHttpUrl(location)) {
          throw ResourceLineException('地址需为 http 或 https');
        }
        if (existing?.kind == CustomLineKind.local) {
          await ResourceLines.deleteSnapshot(existing?.snapshotPath);
        }
        line = line.copyWith(clearFileName: true, clearSnapshot: true);
      } else {
        if (location.isEmpty &&
            (_bytes == null || _bytes!.isEmpty) &&
            (existing?.snapshotPath == null ||
                existing!.snapshotPath!.isEmpty)) {
          throw ResourceLineException('请选择本地 JSON 文件，或填写文件路径');
        }
        final typed = location;
        final usePickedBytes =
            _bytes != null &&
            (_pickedPath == null ||
                _pickedPath!.isEmpty ||
                typed.isEmpty ||
                typed == _pickedPath);
        line = await ResourceLines.prepareLocal(
          line: line,
          bytes: usePickedBytes ? _bytes : null,
        );
        line = line.copyWith(fileName: _resolvedFileName(line.location));
      }
      if (!mounted) return;
      await ResourceLines.upsert(line);
      if (!mounted) return;
      Navigator.pop(context, line);
    } on ResourceLineException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '保存失败，请检查文件后重试';
      });
    }
  }

  String? _resolvedFileName(String location) {
    if (_bytes != null && _fileName != null && _fileName!.trim().isNotEmpty) {
      return _fileName!.trim();
    }
    if (location.trim().isNotEmpty) return _fileNameOf(location);
    return widget.existing?.fileName;
  }

  String _fileNameOf(String path) {
    final normalized = path.replaceAll('\\', '/');
    final index = normalized.lastIndexOf('/');
    if (index < 0 || index == normalized.length - 1) return path;
    return normalized.substring(index + 1);
  }
}
