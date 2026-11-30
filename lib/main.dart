import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/themes/theme.dart';
import 'package:vee/core/utils/better_native_player_config.dart';
import 'package:vee/core/spiders/site_browser_profile.dart';
import 'package:vee/core/utils/db.dart';
import 'package:vee/core/utils/http.dart';
import 'package:vee/core/utils/resource_lines.dart';
import 'package:vee/core/utils/site_catalog_store.dart';
import 'package:vee/route.dart';
import 'package:vee/shared/providers/brand_seed_provider.dart';
import 'package:vee/shared/providers/theme_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  VeeTheme.syncSystemUi(
    mode: SystemUiMode.edgeToEdge,
    brightness: WidgetsBinding.instance.platformDispatcher.platformBrightness,
  );

  // 初始化缓存工具
  await DB().init();
  await SiteCatalogStore.instance.init();
  await ResourceLines.init();
  await SiteBrowserProfiles.instance.init();

  // 初始化请求工具
  await Http().initDio();

  // 初始化播放器缓存配置
  BetterNativePlayerConfig.ensureInitialized();

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeModeAsync = ref.watch(appThemeProvider);
    final brandSeed = ref.watch(brandSeedProvider);

    return MaterialApp(
      title: 'Vee',
      theme: VeeTheme.lightTheme(seed: brandSeed),
      darkTheme: VeeTheme.darkTheme(seed: brandSeed),
      themeMode: themeModeAsync.value ?? ThemeMode.system,
      debugShowCheckedModeBanner: false,
      initialRoute: AppRoute.app,
      routes: AppRoute.routes,
    );
  }
}
