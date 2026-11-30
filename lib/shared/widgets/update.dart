import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vee/core/utils/http.dart';
import 'package:vee/shared/ui/v_toast.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class Update extends StatefulWidget {
  // 版本
  final String version;
  // 更新内容
  final String changelog;
  // 下载路径
  final String downloadUrl;

  const Update({
    super.key,
    required this.version,
    required this.changelog,
    required this.downloadUrl,
  });

  @override
  State<Update> createState() => _UpdateState();
}

class _UpdateState extends State<Update> {
  bool _isDownloading = false;
  double _progress = 0.0;
  String _error = '';
  String _filePath = '';
  CancelToken? _cancelToken;

  @override
  void dispose() {
    super.dispose();
    _cancelToken?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    final changelogHeight = (MediaQuery.sizeOf(context).height * 0.42)
        .clamp(160.0, 360.0)
        .toDouble();

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_isDownloading) {
          VToast.show(context, message: '正在下载中，请稍候', ok: false);
        }
      },
      child: AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "发现新版本",
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            Text(
              'v ${widget.version}',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "更新内容:",
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                height: changelogHeight,
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Text(
                    widget.changelog,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // 下载进度显示区域
              if (_isDownloading) ...[
                _progressIndicator(),
                const SizedBox(height: 6),
              ],
              // 错误信息显示
              if (_error.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _error,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "取消",
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            ),
          ),
          MaterialButton(
            onPressed: () => _startDownload(),
            color: Theme.of(context).colorScheme.primary,
            child: Text(
              "更新",
              style: TextStyle(color: Theme.of(context).colorScheme.onPrimary),
            ),
          ),
        ],
      ),
    );
  }

  /// 进度条
  Widget _progressIndicator() {
    return Column(
      children: [
        LinearProgressIndicator(
          value: _progress,
          backgroundColor: Colors.grey[200],
          valueColor: AlwaysStoppedAnimation<Color>(
            Theme.of(context).colorScheme.primaryContainer,
          ),
          minHeight: 8,
          borderRadius: BorderRadius.circular(4),
        ),
        const SizedBox(height: 4),
        Text(
          '${(_progress * 100).toStringAsFixed(1)}%',
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  /// 开始下载
  void _startDownload() async {
    if (_filePath.isNotEmpty) {
      Navigator.pop(context);
      _resetState();
    }

    await downloadAndInstallApk(widget.downloadUrl);
  }

  /// 下载APK并唤起安装
  /// [url] 下载路径
  Future<void> downloadAndInstallApk(String url) async {
    if (_isDownloading) return;

    try {
      setState(() {
        _isDownloading = true;
        _error = '';
      });

      // 仅写入应用私有外部目录（Android/data/<pkg>/files），配合收紧后的 FileProvider
      final dir =
          await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();

      final saveDir = Directory('${dir.path}/apk');

      if (!await saveDir.exists()) {
        await saveDir.create(recursive: true);
      }

      final savePath =
          '${saveDir.path}/update_${DateTime.now().millisecondsSinceEpoch}.apk';

      final dio = Http().createDio();
      _cancelToken = CancelToken();

      // 检查文件是否已存在（断点续传）
      final file = File(savePath);
      final fileExists = await file.exists();
      final fileLength = fileExists ? await file.length() : 0;

      // 设置下载选项
      final options = Options(
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: fileExists ? {'Range': 'bytes=$fileLength-'} : {},
      );

      // 开始下载
      await dio.download(
        url,
        savePath,
        options: options,
        cancelToken: _cancelToken,
        deleteOnError: false, // 出错时不删除文件，支持断点续传
        onReceiveProgress: (received, total) {
          if (total != -1) {
            setState(() {
              _progress = (received + fileLength) / (total + fileLength);
            });
          }
        },
      );

      setState(() {
        _filePath = savePath;
        _isDownloading = false;
      });

      // 等待1秒后触发安装
      await Future.delayed(const Duration(seconds: 1));

      // 开始安装
      await _installApk(_filePath);
    } catch (e) {
      setState(() {
        _error = '$e';
        _isDownloading = false;
      });
    }
  }

  /// 安装Apk
  /// [filePath] Apk路径
  Future<void> _installApk(String filePath) async {
    try {
      const channel = MethodChannel('install_channel');
      await channel.invokeMethod('installApk', {
        'path': filePath,
        'showPermissionRequest': true,
      });
    } on PlatformException catch (e) {
      if (e.code == 'NEED_INSTALL_PERMISSION') {
        // 处理安装权限
        final result = await Permission.requestInstallPackages.request();
        if (result.isGranted) {
          await _installApk(filePath); // 重试安装
        } else {
          // 引导用户去设置
          unawaited(openAppSettings());
        }
      } else {
        setState(() {
          _error = '安装失败: ${e.message}';
        });
      }
    } catch (e) {
      setState(() {
        _error = '安装失败: $e';
      });
    }
  }

  /// 重置状态
  void _resetState() {
    setState(() {
      _progress = 0;
      _isDownloading = false;
      _filePath = '';
      _error = '';
    });
  }
}
