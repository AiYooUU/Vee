import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/themes/vee_colors.dart';
import 'package:vee/core/utils/play_url_format_cache.dart';
import 'package:vee/features/download/models/download_task.dart';
import 'package:vee/features/download/providers/download_provider.dart';
import 'package:vee/route.dart';
import 'package:vee/shared/ui/v_capsule.dart';
import 'package:vee/shared/ui/v_toast.dart';
import 'package:vee/shared/widgets/app_empty_state.dart';
import 'package:vee/shared/widgets/app_scaffold.dart';
import 'package:vee/shared/widgets/app_section_card.dart';

class DownloadSelectPage extends ConsumerStatefulWidget {
  const DownloadSelectPage({
    super.key,
    required this.site,
    required this.video,
  });

  final Site site;
  final Video video;

  @override
  ConsumerState<DownloadSelectPage> createState() => _DownloadSelectPageState();
}

class _DownloadSelectPageState extends ConsumerState<DownloadSelectPage> {
  Map<String, List<PlayUrl>> _urlMap = {};
  final Set<String> _selected = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    try {
      final map = await PlayUrlFormatCache.instance.obtain(
        widget.site,
        widget.video,
      );
      if (!mounted) return;
      setState(() {
        _urlMap = map;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  String _key(String vendor, int index) => '$vendor::$index';

  bool _isVendorAllSelected(String vendor, int count) {
    if (count == 0) return false;
    for (var i = 0; i < count; i++) {
      if (!_selected.contains(_key(vendor, i))) return false;
    }
    return true;
  }

  void _toggleVendorSelectAll(String vendor, int count) {
    setState(() {
      if (_isVendorAllSelected(vendor, count)) {
        for (var i = 0; i < count; i++) {
          _selected.remove(_key(vendor, i));
        }
      } else {
        for (var i = 0; i < count; i++) {
          _selected.add(_key(vendor, i));
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final vee = VeeColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return AppScaffold(
      appBar: AppBar(
        title: Text(
          '下载选集',
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? AppEmptyState(message: '加载失败', subtitle: _error)
          : _urlMap.isEmpty
          ? const AppEmptyState(message: '未找到可下载选集', subtitle: '换个线路或稍后再试')
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.spaceMd,
                AppTokens.spaceSm,
                AppTokens.spaceMd,
                AppTokens.spaceXl,
              ),
              children: [
                for (final entry in _urlMap.entries) ...[
                  Padding(
                    padding: const EdgeInsets.only(
                      left: AppTokens.spaceXs,
                      top: AppTokens.spaceXs,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.key,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: entry.value.isEmpty
                              ? null
                              : () => _toggleVendorSelectAll(
                                  entry.key,
                                  entry.value.length,
                                ),
                          child: Text(
                            _isVendorAllSelected(entry.key, entry.value.length)
                                ? '取消全选'
                                : '全选',
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppSectionCard(
                    shadow: false,
                    radius: AppTokens.borderCard,
                    padding: const EdgeInsets.all(AppTokens.spaceMd),
                    child: Wrap(
                      spacing: AppTokens.spaceSm,
                      runSpacing: AppTokens.spaceSm,
                      children: [
                        for (var i = 0; i < entry.value.length; i++)
                          Builder(
                            builder: (context) {
                              final selected = _selected.contains(
                                _key(entry.key, i),
                              );
                              return VCapsule(
                                selected: selected,
                                color: vee.capsuleIdle,
                                selectedColor: vee.capsuleSelected,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppTokens.spaceMd,
                                  vertical: AppTokens.spaceSm,
                                ),
                                onTap: () {
                                  setState(() {
                                    final k = _key(entry.key, i);
                                    if (selected) {
                                      _selected.remove(k);
                                    } else {
                                      _selected.add(k);
                                    }
                                  });
                                },
                                child: Text(
                                  entry.value[i].name,
                                  style: textTheme.labelMedium?.copyWith(
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected
                                        ? scheme.primary
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.spaceLg,
            AppTokens.spaceSm,
            AppTokens.spaceLg,
            AppTokens.spaceLg,
          ),
          child: FilledButton(
            onPressed: _selected.isEmpty ? null : _startDownload,
            child: Text(
              _selected.isEmpty ? '开始下载' : '开始下载（${_selected.length}）',
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _startDownload() async {
    final episodes = <DownloadEpisode>[];
    var globalIndex = 0;
    for (final entry in _urlMap.entries) {
      for (var i = 0; i < entry.value.length; i++) {
        if (_selected.contains(_key(entry.key, i))) {
          episodes.add(
            DownloadEpisode(index: globalIndex, playUrl: entry.value[i]),
          );
        }
        globalIndex++;
      }
    }
    final added = await ref
        .read(downloadProvider.notifier)
        .addEpisodes(widget.site, widget.video, episodes);
    if (!mounted) return;
    if (!added) {
      await VToast.show(context, message: '已全部缓存');
      return;
    }
    Navigator.of(context).pushReplacementNamed(AppRoute.downloadManager);
  }
}
