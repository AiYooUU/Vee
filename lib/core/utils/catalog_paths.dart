import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// 站源、自定义线路和浏览器会话的存放目录。
///
/// 用应用支持目录，不进 SharedPreferences，也不放到用户可见的外部存储。
class CatalogPaths {
  CatalogPaths._();

  /// 测试时指向临时目录，避免碰真机上的支持目录。
  static Directory? debugRoot;

  static Future<Directory> root() async {
    final base = debugRoot ?? await getApplicationSupportDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}catalog');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<File> file(String name) async {
    final dir = await root();
    return File('${dir.path}${Platform.pathSeparator}$name');
  }

  static Future<Directory> lineSnapshots() async {
    final dir = await root();
    final lines = Directory('${dir.path}${Platform.pathSeparator}lines');
    if (!await lines.exists()) await lines.create(recursive: true);
    return lines;
  }
}

/// 串行写同一个 JSON 文件。后一次保存会盖过还没落盘的前一次，失败时不打断后续写入。
class JsonDocumentStore {
  JsonDocumentStore(this.file);

  final File file;
  Future<void> _tail = Future<void>.value();

  Future<T> run<T>(Future<T> Function() action) {
    final done = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        done.complete(await action());
      } catch (error, stack) {
        done.completeError(error, stack);
      }
    });
    return done.future;
  }

  Future<void> write(String contents) {
    return run(() => writeAtomic(file, contents));
  }

  static Future<void> writeAtomic(File file, String contents) async {
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(contents, flush: true);
    try {
      if (await file.exists()) await file.delete();
      await tmp.rename(file.path);
    } catch (_) {
      await tmp.copy(file.path);
      if (await tmp.exists()) await tmp.delete();
    }
  }
}
