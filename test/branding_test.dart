import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:auth_ui_app/core/branding/branding.dart';

void main() {
  group('Perfylo branding', () {
    test('identity strings', () {
      expect(AppBrand.name, 'Perfylo');
      expect(AppBrand.wordmark, 'perfylo');
      expect(AppBrand.id, 'perfylo');
    });

    test('brand colours match the approved icon', () {
      expect(BrandColors.primary, const Color(0xFF026436));
      expect(BrandColors.accent, const Color(0xFF51B829));
    });

    test('primary has accessible contrast with white text (>= 4.5:1)', () {
      final l = BrandColors.primary.computeLuminance();
      final ratio = 1.05 / (l + 0.05);
      expect(ratio, greaterThan(4.5));
    });

    test('every referenced brand asset exists on disk', () {
      final paths = <String>{};
      for (final tone in BrandTone.values) {
        paths
          ..add(BrandAssets.icon(tone))
          ..add(BrandAssets.wordmarkFor(tone))
          ..add(BrandAssets.horizontal(tone))
          ..add(BrandAssets.compact(tone))
          ..add(BrandAssets.vertical(tone));
      }
      paths.add(BrandAssets.iconGreen);
      for (final p in paths) {
        expect(File(p).existsSync(), isTrue, reason: 'missing $p');
      }
    });

    for (final type in BrandLogoType.values) {
      testWidgets('BrandLogo.$type picks light/dark artwork and is labelled',
          (tester) async {
        for (final brightness in Brightness.values) {
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(brightness: brightness),
              home: Scaffold(body: Center(child: BrandLogo(type: type))),
            ),
          );
          await tester.pumpAndSettle(); // let AnimatedTheme finish
          final image = tester.widget<Image>(find.byType(Image));
          final name = (image.image as ResizeImage).imageProvider as AssetImage;
          expect(name.assetName, contains('perfylo'));
          if (type == BrandLogoType.wordmark) {
            expect(name.assetName.contains('white'),
                brightness == Brightness.dark);
          } else {
            expect(name.assetName.contains('_dark'),
                brightness == Brightness.dark);
          }
          expect(find.bySemanticsLabel(AppBrand.logoSemanticLabel),
              findsOneWidget);
        }
      });
    }

    testWidgets('BrandLogo shrinks to fit narrow constraints, keeping aspect',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 150,
                child: BrandLogo.horizontal(size: BrandLogoSize.xl),
              ),
            ),
          ),
        ),
      );
      final size = tester.getSize(find.byType(Image));
      expect(size.width, lessThanOrEqualTo(150));
      expect(size.width / size.height,
          closeTo(BrandAssets.horizontalAspect, 0.01));
    });
  });
}
