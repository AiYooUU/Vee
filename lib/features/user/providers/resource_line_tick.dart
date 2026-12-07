import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 自定义线路增删改后加一，让仍在栈里的设置页刷新线路名称。
class ResourceLineTick extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final resourceLineTickProvider = NotifierProvider<ResourceLineTick, int>(
  ResourceLineTick.new,
);
