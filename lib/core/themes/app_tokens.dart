import 'package:flutter/material.dart';

/// Shared spacing, radius, motion, blur and layout constants.
/// Color lives in [ColorScheme] / [VeeColors]; tokens only shape the UI.
abstract final class AppTokens {
  // —— Spacing ——
  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 12;
  static const double spaceLg = 16;
  static const double spaceXl = 24;

  // —— Corner radii (3 levels + capsule) ——
  /// Cards, posters, list tiles.
  static const double radiusCard = 12;

  /// Panels, dialogs, section shells, bottom sheets.
  static const double radiusPanel = 24;

  /// Buttons, chips, search fields, tabs, floating nav.
  /// Keep moderate: extreme values (e.g. 999) can hang some Android emulators.
  static const double radiusCapsule = 28;

  static BorderRadius get borderCard => BorderRadius.circular(radiusCard);
  static BorderRadius get borderPanel => BorderRadius.circular(radiusPanel);
  static BorderRadius get borderCapsule => BorderRadius.circular(radiusCapsule);

  // —— Motion ——
  static const Duration durationFast = Duration(milliseconds: 140);
  static const Duration durationNormal = Duration(milliseconds: 220);
  static const Duration durationSlow = Duration(milliseconds: 360);

  static const Curve curveStandard = Curves.easeOutCubic;
  static const Curve curveEmphasized = Curves.easeOutBack;

  // —— Blur ——
  static const double blurSm = 12;
  static const double blurMd = 24;

  // —— Floating bottom nav (must match [BottomNavBar]) ——
  static const double bottomNavBarHeight = 54;

  /// Caps system text scaling so fixed bars grow, without blowing up layout.
  static double uiScale(BuildContext context) {
    return MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.45);
  }
  static const double bottomNavBarSideInset = 24;
  static const double bottomNavBarBottomGap = 18;
  static const double bottomNavContentGap = 16;

  /// Extra scroll padding so last row clears the floating capsule nav.
  static double bottomNavClearance(BuildContext context) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return bottomNavBarHeight +
        bottomNavBarBottomGap +
        bottomNavContentGap +
        safeBottom;
  }

  /// Soft card shadow aligned with the cinema surfaces, theme-safe.
  static List<BoxShadow> softShadow(ColorScheme scheme, {double alpha = 0.08}) {
    return [
      BoxShadow(
        color: scheme.shadow.withValues(alpha: alpha),
        blurRadius: 16,
        offset: const Offset(0, 6),
      ),
    ];
  }

  static List<BoxShadow> softShadowSm(ColorScheme scheme) =>
      softShadow(scheme, alpha: 0.06);
}
