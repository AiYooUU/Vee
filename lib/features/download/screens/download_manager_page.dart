import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/constants/const.dart';
import 'package:vee/core/utils/encrypted_cover.dart';
import 'package:vee/core/enums/loading_size.dart';
import 'package:vee/core/enums/loading_type.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/features/download/models/download_task.dart';
import 'package:vee/features/download/providers/download_provider.dart';
import 'package:vee/route.dart';
import 'package:vee/shared/ui/v_toast.dart';
import 'package:vee/shared/widgets/app_empty_state.dart';
import 'package:vee/shared/widgets/app_scaffold.dart';
import 'package:vee/shared/widgets/app_section_card.dart';
import 'package:vee/shared/widgets/selection_bottom_bar.dart';
import 'package:vee/shared/widgets/shape_loading.dart';

class DownloadManagerPage extends ConsumerStatefulWidget {
  const DownloadManagerPage({super.key});

  @override
  ConsumerState<DownloadManagerPage> createState() =>
      _DownloadManagerPageState();
}

class _DownloadManagerPageState extends ConsumerState<DownloadManagerPage> {
  /// 0 = 下载中，1 = 已下载
  int _tabIndex = 0;
  bool _picking = false;
  final Set<String> _picked = {};

  static const _tabs = ['下载中', '已下载'];

  String _pickKey(String taskId, int episodeIndex) => '$taskId:$episodeIndex';

  void _leavePicking() {
    setState(() {
      _picking = false;
      _picked.clear();
    });
  }

  List<Mp4Pick> _selectedPicks(List<DownloadTask> tasks) {
    final picks = <Mp4Pick>[];
    for (final task in tasks) {
      for (final episode in task.episodes) {
        if (!_picked.contains(_pickKey(task.id, episode.index))) continue;
        if (!episode.completed ||
            episode.localPath?.toLowerCase().endsWith('.m3u8') != true) {
          continue;
        }
        picks.add(Mp4Pick(taskId: task.id, episodeIndex: episode.index));
      }
    }
    return picks;
  }

  void _toggleAll(List<DownloadTask> tasks, bool select) {
    setState(() {
      _picked.clear();
      if (!select) return;
      for (final task in tasks) {
        for (final episode in task.episodes) {
          if (episode.completed &&
              episode.localPath?.toLowerCase().endsWith('.m3u8') == true) {
            _picked.add(_pickKey(task.id, episode.index));
          }
        }
      }
    });
  }

  Future<void> _clearCurrentTab() async {
    final state = ref.read(downloadProvider);
    final tasks = _tabIndex == 0 ? state.activeTasks : state.completedTasks;
    if (tasks.isEmpty) return;

    var deleteFiles = true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              title: Text(_tabIndex == 0 ? '清空下载中' : '清空已下载'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_tabIndex == 0 ? '确定清空全部下载中任务？' : '确定清空全部已下载内容？'),
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: deleteFiles,
                    onChanged: (v) => setState(() => deleteFiles = v ?? true),
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text('同时删除本地文件'),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('取消'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('清空'),
                ),
              ],
            );
          },
        );
      },
    );
    if (ok != true || !mounted) return;
    await ref
        .read(downloadProvider.notifier)
        .deleteAllTasks(
          deleteFiles: deleteFiles,
          completedOnly: _tabIndex == 1,
        );
  }

  Future<void> _convertPicks(List<Mp4Pick> picks) async {
    _leavePicking();
    try {
      final result = await ref
          .read(downloadProvider.notifier)
          .convertEpisodes(picks);
      if (!mounted) return;
      await _showConvertResult(result);
    } catch (error) {
      if (!mounted) return;
      _showMessage('MP4 转换失败：$error');
    }
  }

  Future<void> _showConvertResult(Mp4BatchResult result) async {
    final gallery = result.savedToGallery > 0
        ? '已放入手机相册的「Vee」相簿，打开系统相册就能看到。'
        : result.galleryError == null
        ? '这次没有新的 MP4 需要放入相册。'
        : '还没有放进相册：${result.galleryError}。可以稍后点「存相册」。';
    final summary = result.errors.isEmpty
        ? '转换完成，共 ${result.converted} 集。$gallery'
        : '成功 ${result.converted} 集，失败 ${result.errors.length} 集。${result.errors.first} $gallery';
    final canTrim = result.readyToTrim.isNotEmpty;
    final delete = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(result.errors.isEmpty ? '转换完成' : '转换结束'),
          content: Text(
            canTrim
                ? '$summary\n\n原始分片还在下载目录里。删掉后只保留 MP4，这集在应用里可以继续播放。'
                : summary,
          ),
          actions: [
            if (canTrim)
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('保留分片'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, canTrim),
              child: Text(canTrim ? '删除原始分片' : '知道了'),
            ),
          ],
        );
      },
    );
    if (delete != true || !mounted) return;
    final removed = await ref
        .read(downloadProvider.notifier)
        .deleteOriginalMedia(result.readyToTrim);
    if (!mounted) return;
    _showMessage(removed > 0 ? '已删除 $removed 集的原始分片，MP4 仍可播放' : '没有可删除的原始分片');
  }

  void _showMessage(String message, {bool ok = true}) {
    VToast.show(context, message: message, ok: ok);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(downloadProvider);
    final notifier = ref.read(downloadProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final currentEmpty = _tabIndex == 0
        ? state.activeTasks.isEmpty
        : state.completedTasks.isEmpty;
    final convertibleTasks = state.completedTasks
        .where(notifier.canConvertTask)
        .toList();
    final picked = _selectedPicks(state.completedTasks);
    final allConvertible = convertibleTasks.fold<int>(
      0,
      (count, task) =>
          count +
          task.episodes
              .where(
                (episode) =>
                    episode.completed &&
                    episode.localPath?.toLowerCase().endsWith('.m3u8') == true,
              )
              .length,
    );

    return AppScaffold(
      appBar: AppBar(
        title: Text(
          _picking ? '选择要转换的集' : '下载管理',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        actions: [
          if (_picking)
            TextButton(onPressed: _leavePicking, child: const Text('取消'))
          else ...[
            if (_tabIndex == 1 && convertibleTasks.isNotEmpty)
              TextButton(
                onPressed: state.isConversionRunning
                    ? null
                    : () => setState(() => _picking = true),
                child: const Text('选择'),
              ),
            TextButton(
              onPressed:
                  !state.ready || currentEmpty || state.isConversionRunning
                  ? null
                  : _clearCurrentTab,
              child: const Text('清空'),
            ),
          ],
        ],
      ),
      bottomNavigationBar: _picking
          ? Material(
              color: scheme.surfaceContainerLow,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.spaceMd,
                    vertical: AppTokens.spaceSm,
                  ),
                  child: Row(
                    children: [
                      SelectAllControl(
                        allSelected: picked.length >= allConvertible &&
                            allConvertible > 0,
                        onToggle: () => _toggleAll(
                          state.completedTasks,
                          picked.length < allConvertible,
                        ),
                      ),
                      const Spacer(),
                      FilledButton(
                        onPressed: picked.isEmpty || state.isConversionRunning
                            ? null
                            : () => _convertPicks(picked),
                        child: Text('转换 ${picked.length}'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : null,
      body: !state.ready
          ? const Center(
              child: ShapeLoading(
                size: LoadingSize.medium,
                type: LoadingType.square,
              ),
            )
          : Column(
              children: [
                Container(
                  height: 46 * AppTokens.uiScale(context),
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(
                    AppTokens.spaceMd,
                    0,
                    AppTokens.spaceMd,
                    0,
                  ),
                  padding: const EdgeInsets.all(AppTokens.spaceXs),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: AppTokens.borderCapsule,
                  ),
                  child: _SlidingTabs(
                    tabs: _tabs,
                    index: _tabIndex,
                    onChanged: (i) => setState(() {
                      _tabIndex = i;
                      _picking = false;
                      _picked.clear();
                    }),
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                if (state.isConversionRunning)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppTokens.spaceMd,
                      0,
                      AppTokens.spaceMd,
                      AppTokens.spaceSm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ConvertProgress(value: state.conversionProgress),
                        const SizedBox(height: AppTokens.spaceXs),
                        Text(
                          '${state.conversionLabel ?? '正在转换'}  ${state.conversionProgress == null ? '' : '${(state.conversionProgress! * 100).toStringAsFixed(0)}%  '}${state.conversionCompleted}/${state.conversionTotal}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: _tabIndex == 0
                      ? _TaskList(
                          tasks: state.activeTasks,
                          emptyText: '暂无下载中任务',
                          notifier: notifier,
                          completed: false,
                          conversionRunning: state.isConversionRunning,
                        )
                      : _TaskList(
                          tasks: state.completedTasks,
                          emptyText: '暂无已下载内容',
                          notifier: notifier,
                          completed: true,
                          conversionRunning: state.isConversionRunning,
                          picking: _picking,
                          picked: _picked,
                          onPick: (taskId, episodeIndex, selected) {
                            setState(() {
                              final key = _pickKey(taskId, episodeIndex);
                              if (selected) {
                                _picked.add(key);
                              } else {
                                _picked.remove(key);
                              }
                            });
                          },
                          onConverted: _showConvertResult,
                          onMessage: _showMessage,
                        ),
                ),
              ],
            ),
    );
  }
}

/// Equal-width tabs with a sliding selection pill (no InkWell flash).
class _SlidingTabs extends StatelessWidget {
  const _SlidingTabs({
    required this.tabs,
    required this.index,
    required this.onChanged,
  });

  final List<String> tabs;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final tabWidth = constraints.maxWidth / tabs.length;
        return Stack(
          children: [
            AnimatedPositioned(
              duration: AppTokens.durationSlow,
              curve: AppTokens.curveStandard,
              left: index * tabWidth,
              top: 0,
              bottom: 0,
              width: tabWidth,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: AppTokens.borderCapsule,
                ),
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < tabs.length; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (i == index) return;
                        onChanged(i);
                      },
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: AppTokens.durationNormal,
                          curve: AppTokens.curveStandard,
                          style: (textTheme.labelLarge ?? const TextStyle())
                              .copyWith(
                                color: i == index
                                    ? scheme.onPrimaryContainer
                                    : scheme.onSurfaceVariant,
                                fontWeight: i == index
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                          child: Text(tabs[i]),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _TaskList extends StatelessWidget {
  const _TaskList({
    required this.tasks,
    required this.emptyText,
    required this.notifier,
    required this.completed,
    required this.conversionRunning,
    this.picking = false,
    this.picked = const {},
    this.onPick,
    this.onConverted,
    this.onMessage,
  });

  final List<DownloadTask> tasks;
  final String emptyText;
  final DownloadNotifier notifier;
  final bool completed;
  final bool conversionRunning;
  final bool picking;
  final Set<String> picked;
  final void Function(String taskId, int episodeIndex, bool selected)? onPick;
  final Future<void> Function(Mp4BatchResult result)? onConverted;
  final void Function(String message)? onMessage;

  Future<void> _convertToMp4(BuildContext context, DownloadTask task) async {
    try {
      final result = await notifier.convertTaskToMp4(task.id);
      if (!context.mounted) return;
      await onConverted?.call(result);
    } catch (error) {
      if (!context.mounted) return;
      onMessage?.call('MP4 转换失败：$error');
    }
  }

  Future<void> _saveToGallery(DownloadTask task) async {
    final error = await notifier.saveTaskToGallery(task.id);
    onMessage?.call(error ?? '已放入手机相册的「Vee」相簿');
  }

  Future<void> _deleteOriginals(BuildContext context, DownloadTask task) async {
    final episodes = task.episodes.where(notifier.episodeKeepsOriginal).toList();
    if (episodes.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除原始分片'),
        content: Text(
          '删除「${task.video.vodName ?? ''}」里 ${episodes.length} 集的 m3u8 和分片？MP4 会留下，应用里可以继续播放。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('保留'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除原始分片'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final removed = await notifier.deleteOriginalMedia([
      for (final episode in episodes)
        Mp4Pick(taskId: task.id, episodeIndex: episode.index),
    ]);
    onMessage?.call(
      removed > 0 ? '已删除 $removed 集的原始分片' : '没有可删除的原始分片',
    );
  }

  String _convertLabel(DownloadTask task) {
    if (task.episodes.any((episode) => episode.converting)) return '转换中';
    if (task.episodes.any((episode) => episode.queued)) return '等待中';
    return '转MP4';
  }

  bool _convertBusy(DownloadTask task) =>
      conversionRunning ||
      task.episodes.any((episode) => episode.converting || episode.queued);

  List<Widget> _conversionLines(BuildContext context, DownloadTask task) {
    final converting = task.episodes.where((episode) => episode.converting);
    final queued = task.episodes.where((episode) => episode.queued).toList();
    if (converting.isEmpty && queued.isEmpty) return const [];
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    final shown = queued.take(3).toList();
    return [
      const SizedBox(height: AppTokens.spaceXs),
      for (final episode in converting) _EpisodeConvertLine(episode: episode),
      for (final episode in shown)
        Text(
          '等待中：${episode.playUrl.name}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        ),
      if (queued.length > shown.length)
        Text('还有 ${queued.length - shown.length} 集等待中', style: style),
    ];
  }

  Future<void> _confirmDelete(BuildContext context, DownloadTask task) async {
    var deleteFiles = true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              title: Text(
                '删除下载任务',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('确定删除「${task.video.vodName ?? ''}」？'),
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: deleteFiles,
                    onChanged: (v) => setState(() => deleteFiles = v ?? true),
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text('同时删除本地文件'),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('取消'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('删除'),
                ),
              ],
            );
          },
        );
      },
    );
    if (ok == true) {
      await notifier.deleteTask(task.id, deleteFiles: deleteFiles);
    }
  }

  void _openPlay(BuildContext context, DownloadTask task) {
    final list = task.episodes
        .where((e) => e.completed && e.localPath != null)
        .map(
          (e) => PlayUrl(
            name: e.playUrl.name,
            url: e.localPath!.startsWith('/')
                ? 'file://${e.localPath}'
                : e.localPath!,
          ),
        )
        .toList();
    if (list.isEmpty) return;
    final exists = list.every(
      (p) => File(p.url.replaceFirst('file://', '')).existsSync(),
    );
    if (!exists) {
      VToast.show(context, message: '本地文件缺失', ok: false);
      return;
    }
    Navigator.pushNamed(
      context,
      AppRoute.play,
      arguments: {
        'site': task.site,
        'video': task.video,
        'playUrlList': list,
        'fromHistory': false,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) {
      return AppEmptyState(
        message: emptyText,
        subtitle: completed ? '下好的片子会出现在这里' : '开始下载后可在此查看进度',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.spaceMd,
        0,
        AppTokens.spaceMd,
        AppTokens.spaceXl,
      ),
      itemCount: tasks.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppTokens.spaceMd),
      itemBuilder: (context, index) {
        final task = tasks[index];
        return AppSectionCard(
          padding: const EdgeInsets.all(AppTokens.spaceSm),
          child: InkWell(
            borderRadius: AppTokens.borderPanel,
            onTap: completed ? () => _openPlay(context, task) : null,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _CoverThumb(task: task),
                  const SizedBox(width: AppTokens.spaceMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.video.vodName ?? '',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppTokens.spaceXs),
                        Text(
                          '${task.site.name} · ${task.episodeLabel}',
                          style: Theme.of(context).textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppTokens.spaceXs),
                        Text(
                          '${task.displayStatus}  ${task.progressText}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (!completed &&
                            task.status == DownloadStatus.downloading &&
                            task.estimatedRemainingSeconds != null) ...[
                          const SizedBox(height: AppTokens.spaceXs),
                          Text(
                            '预计剩余 ${_formatRemainingTime(task.estimatedRemainingSeconds!)}',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                        if (!completed) ...[
                          const SizedBox(height: AppTokens.spaceSm),
                          LinearProgressIndicator(
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.secondaryContainer,
                            borderRadius: AppTokens.borderCard,
                            valueColor: AlwaysStoppedAnimation(
                              Theme.of(context).colorScheme.primary,
                            ),
                            value: task.progress.clamp(0, 1),
                          ),
                        ],
                        if (completed && picking)
                          for (final episode in task.episodes)
                            if (episode.completed &&
                                episode.localPath?.toLowerCase().endsWith(
                                      '.m3u8',
                                    ) ==
                                    true)
                              _PickEpisode(
                                name: episode.playUrl.name,
                                selected: picked.contains(
                                  '${task.id}:${episode.index}',
                                ),
                                onChanged: (selected) => onPick?.call(
                                  task.id,
                                  episode.index,
                                  selected,
                                ),
                              ),
                        if (completed) ..._conversionLines(context, task),
                        if (task.errorMessage != null) ...[
                          const SizedBox(height: AppTokens.spaceXs),
                          Text(
                            task.errorMessage!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        const Spacer(),
                        Wrap(
                          spacing: 2,
                          runSpacing: 0,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (!completed &&
                                task.status == DownloadStatus.downloading)
                              _ActionChip(
                                icon: Icons.pause,
                                label: '暂停',
                                onTap: () => notifier.pauseTask(task.id),
                              ),
                            if (!completed &&
                                (task.status == DownloadStatus.paused ||
                                    task.status == DownloadStatus.failed ||
                                    task.status == DownloadStatus.waiting))
                              _ActionChip(
                                icon: Icons.play_arrow,
                                label: '继续',
                                onTap: () => notifier.resumeTask(task.id),
                              ),
                            if (completed && !picking)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 2),
                                child: Text(
                                  '点击播放',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                      ),
                                ),
                              ),
                            if (completed &&
                                !picking &&
                                notifier.canConvertTask(task))
                              _ActionChip(
                                icon: Icons.movie_creation_outlined,
                                label: _convertLabel(task),
                                onTap: _convertBusy(task)
                                    ? null
                                    : () => _convertToMp4(context, task),
                              ),
                            if (completed &&
                                !picking &&
                                notifier.taskHasMp4(task) &&
                                !task.episodes.any(
                                  (episode) =>
                                      episode.converting || episode.queued,
                                ))
                              _ActionChip(
                                icon: Icons.photo_library_outlined,
                                label: '存相册',
                                onTap: () => _saveToGallery(task),
                              ),
                            if (completed &&
                                !picking &&
                                notifier.taskKeepsOriginal(task) &&
                                !task.episodes.any(
                                  (episode) =>
                                      episode.converting || episode.queued,
                                ))
                              _ActionChip(
                                icon: Icons.delete_sweep_outlined,
                                label: '删除分片',
                                onTap: () => _deleteOriginals(context, task),
                              ),
                            IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              visualDensity: VisualDensity.compact,
                              style: IconButton.styleFrom(
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              tooltip: '删除',
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: conversionRunning || picking
                                  ? null
                                  : () => _confirmDelete(context, task),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

String _formatRemainingTime(int seconds) {
  final duration = Duration(seconds: seconds);
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  final remainingSeconds = duration.inSeconds.remainder(60);
  if (hours > 0) return '$hours小时$minutes分钟';
  if (minutes > 0) return '$minutes分钟$remainingSeconds秒';
  return '$remainingSeconds秒';
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      style: TextButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w400),
      ),
    );
  }
}

class _ConvertProgress extends StatelessWidget {
  const _ConvertProgress({required this.value});

  final double? value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final track = dark ? const Color(0xFF12121A) : const Color(0xFFD0D3DA);
    final fill = dark
        ? Color.lerp(scheme.primary, Colors.white, 0.5)!
        : Color.lerp(scheme.primary, const Color(0xFF0C0C12), 0.35)!;
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: LinearProgressIndicator(
        value: value,
        minHeight: 8,
        backgroundColor: track,
        color: fill,
      ),
    );
  }
}

class _EpisodeConvertLine extends StatelessWidget {
  const _EpisodeConvertLine({required this.episode});

  final DownloadEpisode episode;

  @override
  Widget build(BuildContext context) {
    final progress = episode.conversionProgress;
    final label = progress == null
        ? '转换中：${episode.playUrl.name}'
        : '转换中：${episode.playUrl.name} ${(progress * 100).toStringAsFixed(0)}%';
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.spaceXs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall,
          ),
          const SizedBox(height: AppTokens.spaceXs),
          _ConvertProgress(value: progress),
        ],
      ),
    );
  }
}

class _PickEpisode extends StatelessWidget {
  const _PickEpisode({
    required this.name,
    required this.selected,
    required this.onChanged,
  });

  final String name;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!selected),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: selected,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: (value) => onChanged(value ?? false),
              ),
            ),
            const SizedBox(width: AppTokens.spaceXs),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoverThumb extends StatelessWidget {
  const _CoverThumb({required this.task});

  final DownloadTask task;

  static const double width = 86;
  static const double height = 120;

  @override
  Widget build(BuildContext context) {
    final cachePath = task.video.vodPicCache ?? '';
    final networkUrl = task.video.vodPic ?? '';

    return ClipRRect(
      borderRadius: AppTokens.borderCard,
      child: SizedBox(
        width: width,
        height: height,
        child: cachePath.isNotEmpty
            ? Image.file(
                File(cachePath),
                fit: BoxFit.cover,
                width: width,
                height: height,
                errorBuilder: (_, _, _) =>
                    Image.asset('assets/images/404.png', fit: BoxFit.cover),
              )
            : CachedNetworkImage(
                imageUrl: networkUrl,
                fit: BoxFit.cover,
                cacheManager: coverCacheManager(networkUrl),
                width: width,
                height: height,
                httpHeaders: task.site.key == 'douban'
                    ? Const.doubanHeader
                    : null,
                errorWidget: (_, _, _) =>
                    Image.asset('assets/images/404.png', fit: BoxFit.cover),
                placeholder: (_, _) => ColoredBox(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: const Center(
                    child: Icon(Icons.movie_outlined, size: 28),
                  ),
                ),
              ),
      ),
    );
  }
}
