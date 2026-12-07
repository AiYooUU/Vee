import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'home_drawer_provider.g.dart';

/// 首页站源抽屉是否打开（用于把悬浮底栏让到下层）
@riverpod
class HomeDrawerOpen extends _$HomeDrawerOpen {
  @override
  bool build() => false;

  void setOpen(bool open) => state = open;
}
