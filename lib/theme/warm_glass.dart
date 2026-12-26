import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Warm Glass design tokens for Millo.
///
/// Source of truth:
/// `stitch_threadmymail_ai_client/millo_flutter_design_spec.md`
abstract final class WarmGlass {
  static ColorScheme get lightScheme => ColorScheme.light(
        primary: const Color(0xFF9B2F00),
        onPrimary: Colors.white,
        secondary: const Color(0xFFBA0035),
        onSecondary: Colors.white,
        surface: const Color(0xFFFDF9F5),
        onSurface: const Color(0xFF1C1C19),
        outline: const Color(0xFF8D7168),
        outlineVariant: const Color(0xFFE1BFB5),
      );

  static ColorScheme get darkScheme => ColorScheme.dark(
        primary: const Color(0xFFFFB59D),
        onPrimary: const Color(0xFF5D1800),
        secondary: const Color(0xFFFFB3B6),
        onSecondary: const Color(0xFF68001A),
        surface: const Color(0xFF141311),
        onSurface: const Color(0xFFE5E2DE),
        outline: const Color(0xFFA88A81),
        outlineVariant: const Color(0xFF59413A),
      );

  static TextTheme textTheme(ColorScheme c) {
    final muted = c.onSurface.withValues(alpha: 0.72);
    return TextTheme(
      displayLarge: _jakarta(c.onSurface, 30, FontWeight.w700, height: 1.15, spacing: -0.4),
      headlineMedium: _jakarta(c.onSurface, 22, FontWeight.w600, height: 1.25, spacing: -0.2),
      titleMedium: _jakarta(c.onSurface, 17, FontWeight.w600, height: 1.3),
      bodyLarge: _rubik(c.onSurface, 16, FontWeight.w400, height: 1.5),
      bodyMedium: _rubik(c.onSurface, 14, FontWeight.w400, height: 1.45),
      bodySmall: _rubik(muted, 12, FontWeight.w400, height: 1.3),
      labelMedium: _rubik(muted, 14, FontWeight.w500, height: 1.25, spacing: 0.1),
    );
  }

  static ThemeData lightTheme() => _theme(Brightness.light);

  static ThemeData darkTheme() => _theme(Brightness.dark);

  static ThemeData _theme(Brightness brightness) {
    final scheme = brightness == Brightness.dark ? darkScheme : lightScheme;
    return ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme(scheme),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }

  static TextStyle _jakarta(
    Color color,
    double size,
    FontWeight weight, {
    double height = 1.2,
    double spacing = 0,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: spacing,
      color: color,
    );
  }

  static TextStyle _rubik(
    Color color,
    double size,
    FontWeight weight, {
    double height = 1.2,
    double spacing = 0,
  }) {
    return GoogleFonts.rubik(
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: spacing,
      color: color,
    );
  }
}