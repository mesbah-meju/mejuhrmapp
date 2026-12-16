import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_brand.dart';
import 'brand_assets.dart';

/// Which Perfylo mark to display.
enum BrandLogoType {
  /// The symbol only.
  icon,

  /// The `perfylo` wordmark only.
  wordmark,

  /// Symbol + wordmark side by side (default spacing).
  horizontal,

  /// Tighter, larger-type horizontal lockup for app bars and small spaces.
  compact,

  /// Symbol stacked above the wordmark.
  vertical,
}

/// Reusable, theme-aware Perfylo logo.
///
/// * Picks the correct artwork for the current [Theme] brightness unless a
///   [tone] is forced (e.g. [BrandTone.white] on a coloured banner).
/// * Always keeps the artwork's aspect ratio; never stretches.
/// * [size] (or an explicit [height]) is the height of the *icon part*; lockups
///   are scaled to match and shrink automatically if the available width is
///   smaller than the natural width.
/// * Exposes a single accessibility label ("Perfylo logo").
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.type = BrandLogoType.horizontal,
    this.size = BrandLogoSize.md,
    this.height,
    this.tone,
    this.semanticLabel,
    this.excludeFromSemantics = false,
  });

  const BrandLogo.icon({
    Key? key,
    BrandLogoSize size = BrandLogoSize.md,
    double? height,
    BrandTone? tone,
    String? semanticLabel,
    bool excludeFromSemantics = false,
  }) : this(
          key: key,
          type: BrandLogoType.icon,
          size: size,
          height: height,
          tone: tone,
          semanticLabel: semanticLabel,
          excludeFromSemantics: excludeFromSemantics,
        );

  const BrandLogo.wordmark({
    Key? key,
    BrandLogoSize size = BrandLogoSize.md,
    double? height,
    BrandTone? tone,
    String? semanticLabel,
    bool excludeFromSemantics = false,
  }) : this(
          key: key,
          type: BrandLogoType.wordmark,
          size: size,
          height: height,
          tone: tone,
          semanticLabel: semanticLabel,
          excludeFromSemantics: excludeFromSemantics,
        );

  const BrandLogo.horizontal({
    Key? key,
    BrandLogoSize size = BrandLogoSize.md,
    double? height,
    BrandTone? tone,
    String? semanticLabel,
    bool excludeFromSemantics = false,
  }) : this(
          key: key,
          type: BrandLogoType.horizontal,
          size: size,
          height: height,
          tone: tone,
          semanticLabel: semanticLabel,
          excludeFromSemantics: excludeFromSemantics,
        );

  const BrandLogo.compact({
    Key? key,
    BrandLogoSize size = BrandLogoSize.sm,
    double? height,
    BrandTone? tone,
    String? semanticLabel,
    bool excludeFromSemantics = false,
  }) : this(
          key: key,
          type: BrandLogoType.compact,
          size: size,
          height: height,
          tone: tone,
          semanticLabel: semanticLabel,
          excludeFromSemantics: excludeFromSemantics,
        );

  const BrandLogo.vertical({
    Key? key,
    BrandLogoSize size = BrandLogoSize.lg,
    double? height,
    BrandTone? tone,
    String? semanticLabel,
    bool excludeFromSemantics = false,
  }) : this(
          key: key,
          type: BrandLogoType.vertical,
          size: size,
          height: height,
          tone: tone,
          semanticLabel: semanticLabel,
          excludeFromSemantics: excludeFromSemantics,
        );

  final BrandLogoType type;
  final BrandLogoSize size;

  /// Explicit icon-part height in logical pixels; overrides [size].
  final double? height;

  /// Force a colour treatment. Defaults to the theme-aware choice.
  final BrandTone? tone;

  final String? semanticLabel;

  /// Set to true when the logo is purely decorative next to a text label.
  final bool excludeFromSemantics;

  // Ratio between full artwork height and the icon part height.
  static const double _verticalHeightFactor = 812 / 512;
  static const double _wordmarkHeightFactor = 0.6;

  double get _aspect => switch (type) {
        BrandLogoType.icon => BrandAssets.iconAspect,
        BrandLogoType.wordmark => BrandAssets.wordmarkAspect,
        BrandLogoType.horizontal => BrandAssets.horizontalAspect,
        BrandLogoType.compact => BrandAssets.compactAspect,
        BrandLogoType.vertical => BrandAssets.verticalAspect,
      };

  double _artHeight(double iconHeight) => switch (type) {
        BrandLogoType.vertical => iconHeight * _verticalHeightFactor,
        BrandLogoType.wordmark => iconHeight * _wordmarkHeightFactor,
        _ => iconHeight,
      };

  String _asset(BrandTone t) => switch (type) {
        BrandLogoType.icon => BrandAssets.icon(t),
        BrandLogoType.wordmark => BrandAssets.wordmarkFor(t),
        BrandLogoType.horizontal => BrandAssets.horizontal(t),
        BrandLogoType.compact => BrandAssets.compact(t),
        BrandLogoType.vertical => BrandAssets.vertical(t),
      };

  @override
  Widget build(BuildContext context) {
    final resolvedTone = tone ??
        (Theme.of(context).brightness == Brightness.dark
            ? BrandTone.dark
            : BrandTone.light);
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        var h = _artHeight(height ?? size.value);
        var w = h * _aspect;
        if (constraints.hasBoundedWidth && w > constraints.maxWidth) {
          w = constraints.maxWidth;
          h = w / _aspect;
        }
        final image = Image.asset(
          _asset(resolvedTone),
          width: w,
          height: h,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          cacheHeight: math.max((h * dpr).ceil(), 1),
          excludeFromSemantics: true,
        );
        if (excludeFromSemantics) return ExcludeSemantics(child: image);
        return Semantics(
          label: semanticLabel ?? AppBrand.logoSemanticLabel,
          image: true,
          child: image,
        );
      },
    );
  }
}
