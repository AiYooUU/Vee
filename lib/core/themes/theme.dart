import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vee/core/themes/app_tokens.dart';
import 'package:vee/core/themes/brand.dart';
import 'package:vee/core/themes/vee_colors.dart';

/// Seed-driven brand color on fixed near-black / cool-light surfaces.
class VeeTheme {
  final TextTheme textTheme;

  const VeeTheme(this.textTheme);

  static const Color _darkSurface = Color(0xFF0B0B10);
  /// Cards and sheets. Kept well above the page so dark mode stays readable.
  static const Color _darkContent = Color(0xFF2C2C3A);
  /// Page canvas. Cards and sheets sit on top in white.
  static const Color _lightSurface = Color(0xFFF2F3F5);
  static const Color _lightContent = Color(0xFFFFFFFF);

  static ThemeData lightTheme({Color seed = VeeBrand.defaultSeed}) {
    final scheme = _lightScheme(seed);
    final typography = Typography.material2021();
    return VeeTheme(typography.black).theme(scheme, VeeColors.light(seed));
  }

  static ThemeData darkTheme({Color seed = VeeBrand.defaultSeed}) {
    final scheme = _darkScheme(seed);
    final typography = Typography.material2021();
    return VeeTheme(typography.white).theme(scheme, VeeColors.dark(seed));
  }

  static ColorScheme _lightScheme(Color seed) {
    // Vibrant + higher contrast so brand/text don't look washed out.
    final base = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
      dynamicSchemeVariant: DynamicSchemeVariant.vibrant,
      contrastLevel: 0.45,
    );
    // Prefer the raw seed as primary when fromSeed softens it too much.
    final primary = Color.lerp(base.primary, seed, 0.55)!;
    final primaryContainer = Color.lerp(base.primaryContainer, seed, 0.25)!;
    return base.copyWith(
      primary: primary,
      onPrimary: _onFor(primary),
      primaryContainer: primaryContainer,
      onPrimaryContainer: _onFor(primaryContainer),
      surface: _lightSurface,
      surfaceDim: const Color(0xFFE4E6EB),
      surfaceBright: _lightContent,
      surfaceContainerLowest: _lightContent,
      surfaceContainerLow: _lightContent,
      surfaceContainer: const Color(0xFFF7F8FA),
      surfaceContainerHigh: const Color(0xFFEEF0F3),
      surfaceContainerHighest: const Color(0xFFE6E8ED),
      onSurface: const Color(0xFF0C0C12),
      onSurfaceVariant: const Color(0xFF333340),
      outline: const Color(0xFF5C5C6C),
      outlineVariant: const Color(0xFFA8A8B8),
    );
  }

  static Color _onFor(Color bg) {
    final luminance = bg.computeLuminance();
    return luminance > 0.45 ? const Color(0xFF0C0C12) : Colors.white;
  }

  static ColorScheme _darkScheme(Color seed) {
    final base = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    );
    return base.copyWith(
      surface: _darkSurface,
      surfaceDim: const Color(0xFF07070C),
      surfaceBright: const Color(0xFF54546A),
      surfaceContainerLowest: _darkContent,
      surfaceContainerLow: _darkContent,
      surfaceContainer: const Color(0xFF38384C),
      surfaceContainerHigh: const Color(0xFF44445A),
      surfaceContainerHighest: const Color(0xFF505068),
      onSurface: const Color(0xFFF2F2F5),
      onSurfaceVariant: const Color(0xFFC4C4D2),
      outline: const Color(0xFF9A9AB0),
      outlineVariant: const Color(0xFF7A7A92),
    );
  }

  /// 浅色底用深色图标。edge-to-edge 下不写这两项时，Android 会保持白色图标。
  static SystemUiOverlayStyle overlayStyle(Brightness brightness) {
    final lightBackground = brightness == Brightness.light;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: lightBackground
          ? Brightness.dark
          : Brightness.light,
      statusBarBrightness: lightBackground ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: lightBackground
          ? Brightness.dark
          : Brightness.light,
      systemNavigationBarContrastEnforced: false,
      systemStatusBarContrastEnforced: false,
    );
  }

  static SystemUiMode? _appliedMode;
  static Brightness? _appliedBrightness;
  static List<SystemUiOverlay>? _appliedOverlays;

  static Brightness? get currentBrightness => _appliedBrightness;

  /// 切换沉浸模式后立刻补回图标颜色。重复调用同一组合时不再改系统栏。
  static void syncSystemUi({
    required SystemUiMode mode,
    required Brightness brightness,
    List<SystemUiOverlay>? overlays,
  }) {
    if (_appliedMode == mode &&
        _appliedBrightness == brightness &&
        _sameOverlays(_appliedOverlays, overlays)) {
      return;
    }
    _appliedMode = mode;
    _appliedBrightness = brightness;
    _appliedOverlays = overlays;
    if (overlays == null) {
      SystemChrome.setEnabledSystemUIMode(mode);
    } else {
      SystemChrome.setEnabledSystemUIMode(mode, overlays: overlays);
    }
    SystemChrome.setSystemUIOverlayStyle(overlayStyle(brightness));
  }

  static bool _sameOverlays(List<SystemUiOverlay>? a, List<SystemUiOverlay>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  ThemeData theme(ColorScheme colorScheme, VeeColors veeColors) {
    final capsule = RoundedRectangleBorder(
      borderRadius: AppTokens.borderCapsule,
    );
    final panel = RoundedRectangleBorder(
      borderRadius: AppTokens.borderPanel,
    );
    final card = RoundedRectangleBorder(
      borderRadius: AppTokens.borderCard,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      textTheme: textTheme.apply(
        bodyColor: colorScheme.onSurface,
        displayColor: colorScheme.onSurface,
      ),
      scaffoldBackgroundColor: colorScheme.surface,
      canvasColor: colorScheme.surface,
      extensions: [veeColors],
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        systemOverlayStyle: overlayStyle(colorScheme.brightness),
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surfaceContainerLow,
        elevation: 0,
        shape: card,
        margin: EdgeInsets.zero,
      ),
      listTileTheme: ListTileThemeData(
        dense: false,
        iconColor: colorScheme.onSurfaceVariant,
        textColor: colorScheme.onSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.spaceLg,
          vertical: AppTokens.spaceXs,
        ),
        minVerticalPadding: AppTokens.spaceSm,
        shape: card,
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant.withValues(alpha: 0.55),
        thickness: 0.5,
        space: 0.5,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainerHigh,
        selectedColor: colorScheme.primaryContainer,
        disabledColor: colorScheme.surfaceContainerHighest,
        labelStyle: textTheme.labelLarge?.copyWith(
          color: colorScheme.onSurface,
        ),
        secondaryLabelStyle: textTheme.labelLarge?.copyWith(
          color: colorScheme.onPrimaryContainer,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.spaceSm,
          vertical: AppTokens.spaceXs,
        ),
        shape: capsule,
        side: BorderSide.none,
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: panel,
        elevation: 2,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTokens.radiusPanel),
          ),
        ),
        showDragHandle: true,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: capsule,
          minimumSize: const Size(48, 44),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: capsule,
          minimumSize: const Size(48, 44),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: capsule,
          minimumSize: const Size(48, 40),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.spaceLg,
          vertical: AppTokens.spaceMd,
        ),
        border: OutlineInputBorder(
          borderRadius: AppTokens.borderCapsule,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppTokens.borderCapsule,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppTokens.borderCapsule,
          borderSide: BorderSide(color: colorScheme.primary, width: 1.2),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onInverseSurface,
        ),
        shape: capsule,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        shape: capsule,
        elevation: 3,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.onPrimary;
          }
          return colorScheme.outline;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.primary;
          }
          return colorScheme.surfaceContainerHighest;
        }),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
        circularTrackColor: colorScheme.primaryContainer,
      ),
    );
  }
}
