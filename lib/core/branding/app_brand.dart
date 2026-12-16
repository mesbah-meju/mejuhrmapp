import 'package:flutter/material.dart';

/// Single source of truth for the application's identity.
///
/// Changing the display name, tagline or typography here updates the whole app.
/// The Android application id / iOS bundle identifier are intentionally *not*
/// part of this class: they are release-identity values and must not change.
class AppBrand {
  AppBrand._();

  /// Display name, e.g. launcher label, app bar titles, about dialog.
  static const String name = 'Perfylo';

  /// Lowercase wordmark as drawn in the logo.
  static const String wordmark = 'perfylo';

  /// Internal branding identifier (asset prefixes, semantics keys).
  static const String id = 'perfylo';

  static const String tagline = 'Workforce & Performance Platform';
  static const String description =
      'Perfylo is a modern HRM, workforce management and employee performance platform.';

  static const String copyright = '© 2026 Perfylo. All rights reserved.';

  /// Accessibility label used by the logo widgets.
  static const String logoSemanticLabel = 'Perfylo logo';

  // ---- Typography ----------------------------------------------------------

  /// Brand typeface (bundled in `assets/fonts`). The logo wordmark is set in
  /// Poppins SemiBold.
  static const String fontFamily = 'Poppins';
  static const FontWeight wordmarkWeight = FontWeight.w600;

  /// Small all-caps tagline style used under logos on splash / auth screens.
  static const TextStyle taglineStyle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.6,
    color: Color(0xFF64748B),
  );
}

/// Logical-pixel size presets for brand marks.
///
/// [value] is the height of the *icon* (for lockups the logo is laid out so the
/// icon part matches this height); treat presets as guidelines.
enum BrandLogoSize {
  /// Compact UI (chips, inline).
  xs(20),

  /// Headers and navigation.
  sm(32),

  /// Standard branding.
  md(48),

  /// Authentication screens.
  lg(80),

  /// Splash and onboarding.
  xl(128);

  const BrandLogoSize(this.value);
  final double value;
}
