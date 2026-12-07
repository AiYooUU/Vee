import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/utils/tv_form.dart';
import 'package:vee/main.dart';

/// 强制电视壳：`flutter run -t lib/main_tv.dart`
void main() async {
  await bootstrapVee();
  TvForm.active.value = true;
  runApp(const ProviderScope(child: VeeRoot()));
}
