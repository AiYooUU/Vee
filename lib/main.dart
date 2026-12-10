import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/config/app_config.dart';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/spiders/site_browser_profile.dart';
import 'package:vee/core/themes/theme.dart';
import 'package:vee/core/utils/better_native_player_config.dart';
import 'package:vee/core/utils/db.dart';
import 'package:vee/core/utils/http.dart';
import 'package:vee/core/utils/resource_lines.dart';
import 'package:vee/core/utils/site_catalog_store.dart';
import 'package:vee/core/utils/tv_form.dart';
import 'package:vee/features/tv/tv_app.dart';
import 'package:vee/route.dart';
import 'package:vee/shared/providers/brand_seed_provider.dart';
import 'package:vee/shared/providers/theme_provider.dart';
import 'package:vee_core/vee_core.dart';

Future<void> bootstrapVee() async {
  WidgetsFlutterBinding.ensureInitialized();

  VeeTheme.syncSystemUi(
    mode: SystemUiMode.edgeToEdge,
    brightness: WidgetsBinding.instance.platformDispatcher.platformBrightness,
  );

  await DB().init();
  await SiteCatalogStore.instance.init();
  await ResourceLines.init();
  await SiteBrowserProfiles.instance.init();
  await Http().initDio();
  MediaScorebook.omdbApiKey = AppConfig.omdbApiKey;
  MediaScorebook.tmdbApiKey = AppConfig.tmdbApiKey;
  TmdbArtwork.loadStore = () => DB().get<String>(CacheKeys.tmdbArtworkCache);
  TmdbArtwork.saveStore = (json) =>
      DB().save<String>(CacheKeys.tmdbArtworkCache, json);
  BetterNativePlayerConfig.ensureInitialized();
}

void main() async {
  await bootstrapVee();
  TvForm.active.value = await shouldUseTvUi();
  runApp(const ProviderScope(child: VeeRoot()));
}

/// 按 [TvForm.active] 在手机壳和电视壳之间切换，设置里改界面模式后立即生效。
class VeeRoot extends StatelessWidget {
  const VeeRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: TvForm.active,
      builder: (context, television, _) {
        return television
            ? const TvApp(key: ValueKey('tv'))
            : const MyApp(key: ValueKey('phone'));
      },
    );
  }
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
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [
        Locale('zh', 'CN'),
        Locale('zh', 'TW'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      initialRoute: AppRoute.app,
      routes: AppRoute.routes,
    );
  }
}
