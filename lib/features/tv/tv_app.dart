import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/themes/theme.dart';
import 'package:vee/core/utils/tv_form.dart';
import 'package:vee/features/tv/push/tv_push_hub.dart';
import 'package:vee/features/tv/screens/tv_shell.dart';
import 'package:vee/features/tv/tv_tokens.dart';
import 'package:vee/features/tv/widgets/tv_focus.dart';
import 'package:vee/shared/providers/brand_seed_provider.dart';

/// 电视端根。强制深色影院底，方向键走 [tvShortcuts]，字号和布局按 [TvMetrics] 缩放。
class TvApp extends ConsumerStatefulWidget {
  const TvApp({super.key});

  @override
  ConsumerState<TvApp> createState() => _TvAppState();
}

class _TvAppState extends ConsumerState<TvApp> {
  FocusHighlightStrategy? _previousStrategy;

  @override
  void initState() {
    super.initState();
    // Android 默认按触摸模式处理，第一次按方向键前焦点框不显示。
    _previousStrategy = FocusManager.instance.highlightStrategy;
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    lockTvChrome();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(tvPushHubProvider).start();
    });
  }

  @override
  void dispose() {
    final previous = _previousStrategy;
    if (previous != null) FocusManager.instance.highlightStrategy = previous;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seed = ref.watch(brandSeedProvider);
    final base = VeeTheme.darkTheme(seed: seed);
    final theme = base.copyWith(
      scaffoldBackgroundColor: TvTokens.background,
      colorScheme: base.colorScheme.copyWith(primary: TvTokens.accent),
      dialogTheme: base.dialogTheme.copyWith(
        backgroundColor: TvTokens.surface,
      ),
    );
    return MaterialApp(
      title: 'Vee',
      theme: theme,
      darkTheme: theme,
      themeMode: ThemeMode.dark,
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
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final scale = TvMetrics.scaleOf(media.size);
        return MediaQuery(
          data: media.copyWith(textScaler: TextScaler.linear(scale)),
          child: Shortcuts(
            shortcuts: tvShortcuts,
            child: Actions(
              actions: <Type, Action<Intent>>{
                DirectionalFocusIntent: DirectionalFocusAction(),
                ActivateIntent: DoNothingAction(consumesKey: false),
                TvMenuIntent: DoNothingAction(consumesKey: false),
                TvChannelIntent: DoNothingAction(consumesKey: false),
              },
              child: TvFocusBootstrap(child: child ?? const SizedBox.shrink()),
            ),
          ),
        );
      },
      home: const TvShell(),
    );
  }
}
