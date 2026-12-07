import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'nav_index_provider.g.dart';

@riverpod
class NavIndexNotifier extends _$NavIndexNotifier {
  @override
  int build() => 1;

  void changeNavIndex(int index) {
    state = index;
  }
}
