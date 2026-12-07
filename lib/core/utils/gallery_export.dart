import 'dart:io';

import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

/// 把应用私有目录里的 MP4 复制进系统相册。相册扫不到应用私有文件。
class GalleryExport {
  static const _channel = MethodChannel('com.zero.vee/gallery');

  static Future<String?> saveVideo(
    String path, {
    required String displayName,
  }) async {
    if (!Platform.isAndroid) return '当前系统还不能把视频写入相册';
    try {
      await _save(path, displayName);
      return null;
    } on PlatformException catch (error) {
      if (error.code == 'NEED_PERMISSION') {
        final status = await Permission.storage.request();
        if (!status.isGranted) return '需要存储权限才能放入相册';
        try {
          await _save(path, displayName);
          return null;
        } on PlatformException catch (again) {
          return again.message ?? '写入相册失败';
        }
      }
      return error.message ?? '写入相册失败';
    } on MissingPluginException {
      return '当前系统还不能把视频写入相册';
    }
  }

  static Future<void> _save(String path, String displayName) {
    return _channel.invokeMethod<void>('saveVideo', {
      'path': path,
      'name': displayName,
    });
  }
}
