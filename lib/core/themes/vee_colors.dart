import 'package:flutter/material.dart';
import 'package:vee/core/themes/brand.dart';

/// Semantic colors that Material [ColorScheme] does not cover.
@immutable
class VeeColors extends ThemeExtension<VeeColors> {
  const VeeColors({
    required this.glassFill,
    required this.glassBorder,
    required this.posterScrimTop,
    required this.posterScrimBottom,
    required this.badge,
    required this.onBadge,
    required this.playerOverlay,
    required this.onPlayerOverlay,
    required this.capsuleIdle,
    required this.capsuleSelected,
  });

  final Color glassFill;
  final Color glassBorder;
  final Color posterScrimTop;
  final Color posterScrimBottom;
  final Color badge;
  final Color onBadge;
  final Color playerOverlay;
  final Color onPlayerOverlay;
  final Color capsuleIdle;
  final Color capsuleSelected;

  static VeeColors of(BuildContext context) {
    final ext = Theme.of(context).extension<VeeColors>();
    assert(ext != null, 'VeeColors is missing from ThemeData.extensions');
    return ext!;
  }

  static VeeColors dark([Color seed = VeeBrand.defaultSeed]) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    );
    return VeeColors(
      glassFill: const Color(0xE62C2C3A),
      glassBorder: Colors.white.withValues(alpha: 0.10),
      posterScrimTop: Colors.transparent,
      posterScrimBottom: const Color(0xF00B0B10),
      badge: scheme.secondary,
      onBadge: scheme.onSecondary,
      playerOverlay: Colors.black.withValues(alpha: 0.55),
      onPlayerOverlay: Colors.white,
      capsuleIdle: const Color(0xFF3A3A4E),
      capsuleSelected: scheme.primary.withValues(alpha: 0.22),
    );
  }

  static VeeColors light([Color seed = VeeBrand.defaultSeed]) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
      dynamicSchemeVariant: DynamicSchemeVariant.vibrant,
      contrastLevel: 0.45,
    );
    final primary = Color.lerp(scheme.primary, seed, 0.55)!;
    return VeeColors(
      glassFill: const Color(0xF2FFFFFF),
      glassBorder: Colors.black.withValues(alpha: 0.10),
      posterScrimTop: Colors.transparent,
      posterScrimBottom: const Color(0xCC0C0C12),
      badge: Color.lerp(scheme.secondary, seed, 0.2)!,
      onBadge: scheme.onSecondary,
      playerOverlay: Colors.black.withValues(alpha: 0.45),
      onPlayerOverlay: Colors.white,
      capsuleIdle: const Color(0xFFDCDCE6),
      capsuleSelected: primary.withValues(alpha: 0.24),
    );
  }

  @override
  VeeColors copyWith({
    Color? glassFill,
    Color? glassBorder,
    Color? posterScrimTop,
    Color? posterScrimBottom,
    Color? badge,
    Color? onBadge,
    Color? playerOverlay,
    Color? onPlayerOverlay,
    Color? capsuleIdle,
    Color? capsuleSelected,
  }) {
    return VeeColors(
      glassFill: glassFill ?? this.glassFill,
      glassBorder: glassBorder ?? this.glassBorder,
      posterScrimTop: posterScrimTop ?? this.posterScrimTop,
      posterScrimBottom: posterScrimBottom ?? this.posterScrimBottom,
      badge: badge ?? this.badge,
      onBadge: onBadge ?? this.onBadge,
      playerOverlay: playerOverlay ?? this.playerOverlay,
      onPlayerOverlay: onPlayerOverlay ?? this.onPlayerOverlay,
      capsuleIdle: capsuleIdle ?? this.capsuleIdle,
      capsuleSelected: capsuleSelected ?? this.capsuleSelected,
    );
  }

  @override
  VeeColors lerp(ThemeExtension<VeeColors>? other, double t) {
    if (other is! VeeColors) return this;
    return VeeColors(
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      posterScrimTop: Color.lerp(posterScrimTop, other.posterScrimTop, t)!,
      posterScrimBottom:
          Color.lerp(posterScrimBottom, other.posterScrimBottom, t)!,
      badge: Color.lerp(badge, other.badge, t)!,
      onBadge: Color.lerp(onBadge, other.onBadge, t)!,
      playerOverlay: Color.lerp(playerOverlay, other.playerOverlay, t)!,
      onPlayerOverlay: Color.lerp(onPlayerOverlay, other.onPlayerOverlay, t)!,
      capsuleIdle: Color.lerp(capsuleIdle, other.capsuleIdle, t)!,
      capsuleSelected: Color.lerp(capsuleSelected, other.capsuleSelected, t)!,
    );
  }
}
