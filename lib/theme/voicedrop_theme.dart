import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

@immutable
class VoiceDropPalette extends ThemeExtension<VoiceDropPalette> {
  const VoiceDropPalette({
    required this.background,
    required this.surface,
    required this.elevatedSurface,
    required this.frostedDock,
    required this.hairline,
    required this.label,
    required this.secondaryLabel,
    required this.tertiaryLabel,
    required this.accent,
    required this.accentSoft,
    required this.success,
    required this.warning,
    required this.tagFill,
    required this.tagText,
  });

  final Color background;
  final Color surface;
  final Color elevatedSurface;
  final Color frostedDock;
  final Color hairline;
  final Color label;
  final Color secondaryLabel;
  final Color tertiaryLabel;
  final Color accent;
  final Color accentSoft;
  final Color success;
  final Color warning;
  final Color tagFill;
  final Color tagText;

  static const light = VoiceDropPalette(
    background: Color(0xFFF6F5F1),
    surface: Color(0xFFFFFFFF),
    elevatedSurface: Color(0xFFF0EFEA),
    frostedDock: Color(0xE8F6F5F1),
    hairline: Color(0x16000000),
    label: Color(0xFF141416),
    secondaryLabel: Color(0xFF63636D),
    tertiaryLabel: Color(0xFF9797A2),
    accent: Color(0xFFE84D30),
    accentSoft: Color(0x1CE84D30),
    success: Color(0xFF1A9E65),
    warning: Color(0xFFD97706),
    tagFill: Color(0x143B5BDB),
    tagText: Color(0xFF364FC7),
  );

  static const dark = VoiceDropPalette(
    background: Color(0xFF0A0A0D),
    surface: Color(0xFF15151A),
    elevatedSurface: Color(0xFF1E1E25),
    frostedDock: Color(0xDF121217),
    hairline: Color(0x1AFFFFFF),
    label: Color(0xFFF5F5F7),
    secondaryLabel: Color(0xFF9C9CA8),
    tertiaryLabel: Color(0xFF646470),
    accent: Color(0xFFFF5E42),
    accentSoft: Color(0x24FF5E42),
    success: Color(0xFF2EC486),
    warning: Color(0xFFF59E0B),
    tagFill: Color(0x226366F1),
    tagText: Color(0xFFA5B4FC),
  );

  @override
  VoiceDropPalette copyWith({
    Color? background,
    Color? surface,
    Color? elevatedSurface,
    Color? frostedDock,
    Color? hairline,
    Color? label,
    Color? secondaryLabel,
    Color? tertiaryLabel,
    Color? accent,
    Color? accentSoft,
    Color? success,
    Color? warning,
    Color? tagFill,
    Color? tagText,
  }) {
    return VoiceDropPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      elevatedSurface: elevatedSurface ?? this.elevatedSurface,
      frostedDock: frostedDock ?? this.frostedDock,
      hairline: hairline ?? this.hairline,
      label: label ?? this.label,
      secondaryLabel: secondaryLabel ?? this.secondaryLabel,
      tertiaryLabel: tertiaryLabel ?? this.tertiaryLabel,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      tagFill: tagFill ?? this.tagFill,
      tagText: tagText ?? this.tagText,
    );
  }

  @override
  VoiceDropPalette lerp(ThemeExtension<VoiceDropPalette>? other, double t) {
    if (other is! VoiceDropPalette) return this;
    return VoiceDropPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
      frostedDock: Color.lerp(frostedDock, other.frostedDock, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      label: Color.lerp(label, other.label, t)!,
      secondaryLabel: Color.lerp(secondaryLabel, other.secondaryLabel, t)!,
      tertiaryLabel: Color.lerp(tertiaryLabel, other.tertiaryLabel, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      tagFill: Color.lerp(tagFill, other.tagFill, t)!,
      tagText: Color.lerp(tagText, other.tagText, t)!,
    );
  }
}

class VoiceDropTheme {
  static ThemeData build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final palette = isDark ? VoiceDropPalette.dark : VoiceDropPalette.light;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: palette.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: palette.accent,
        brightness: brightness,
        surface: palette.surface,
      ),
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: brightness,
        primaryColor: palette.accent,
        scaffoldBackgroundColor: palette.background,
      ),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      extensions: [palette],
      textTheme: TextTheme(
        displaySmall: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.9,
          color: palette.label,
          height: 1.12,
        ),
        titleMedium: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          color: palette.label,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.2,
          color: palette.label,
          height: 1.32,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          letterSpacing: -0.1,
          color: palette.secondaryLabel,
          height: 1.35,
        ),
        labelMedium: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
          color: palette.secondaryLabel,
        ),
      ),
    );
  }

  static VoiceDropPalette of(BuildContext context) {
    return Theme.of(context).extension<VoiceDropPalette>() ??
        VoiceDropPalette.dark;
  }
}
