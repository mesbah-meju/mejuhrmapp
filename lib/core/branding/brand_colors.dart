import 'package:flutter/material.dart';

/// Perfylo colour tokens.
///
/// [primary] and [accent] are sampled from the approved Perfylo icon
/// (`tool/perfylo_icon_source.jpg`). Everything else is derived from them.
///
/// Functional colours (success / warning / error / info, charts) are NOT part
/// of the brand palette and intentionally live elsewhere (`AppColors`,
/// `TColors`).
class BrandColors {
  BrandColors._();

  // ---- Icon colours (exact) ------------------------------------------------

  /// Deep bottle green, `#026436`. White text on it has a 7.3:1 contrast ratio.
  static const Color primary = Color(0xFF026436);

  /// Secondary green accent, `#51B829`. Use for highlights and for text/icons
  /// on dark surfaces (6.2:1 on [backgroundDark]). It only reaches 2.5:1 on
  /// white, so never use it for text on light backgrounds.
  static const Color accent = Color(0xFF51B829);

  // ---- Primary tonal scale -------------------------------------------------

  /// Pressed / deep variant of [primary].
  static const Color primaryDark = Color(0xFF014A28);

  /// Darkest shade, used for the end of hero gradients and strong text.
  static const Color primaryDeep = Color(0xFF013820);

  /// Slightly lighter shade of [primary] for gradient highlights.
  static const Color primaryBright = Color(0xFF168A4E);

  /// ~10 % tint of [primary]; chip / card / selected backgrounds.
  static const Color primaryLight = Color(0xFFE6EFEB);

  /// ~30 % tint of [primary]; borders on tinted surfaces.
  static const Color primaryMid = Color(0xFFB3D1C3);

  // ---- Foreground / background --------------------------------------------

  static const Color onPrimary = Color(0xFFFFFFFF);

  /// Text/icon colour to place on top of [accent] (5.1:1).
  static const Color onAccent = primaryDeep;

  static const Color backgroundLight = Color(0xFFFFFFFF);

  /// Matches the app's dark scaffold (`TColors.black`) and the native dark
  /// splash background (`values-night/colors.xml`, iOS `LaunchBackground`).
  static const Color backgroundDark = Color(0xFF232323);

  // ---- Theme-aware helpers -------------------------------------------------

  /// Brand colour for text / marks that sit directly on the page background.
  static Color foreground(Brightness brightness) =>
      brightness == Brightness.dark ? Colors.white : primary;

  /// Page background used by brand surfaces (splash, loading, auth headers).
  static Color background(Brightness brightness) =>
      brightness == Brightness.dark ? backgroundDark : backgroundLight;

  /// Brand colour to use for interactive emphasis (links, selected icons) so
  /// that it keeps sufficient contrast in both modes.
  static Color emphasis(Brightness brightness) =>
      brightness == Brightness.dark ? accent : primary;

  /// Wordmark colour for the given brightness.
  static Color wordmark(Brightness brightness) => foreground(brightness);

  /// Material colour schemes seeded from the brand colours.
  static ColorScheme colorScheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
    ).copyWith(
      primary: isDark ? accent : primary,
      onPrimary: isDark ? onAccent : onPrimary,
      secondary: accent,
      onSecondary: onAccent,
    );
  }
}
