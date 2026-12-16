import 'package:flutter/material.dart';

import 'package:auth_ui_app/core/branding/branding.dart';

/// Brand header shared by the authentication screens (login, forgot password).
class TLoginHeader extends StatelessWidget {
  const TLoginHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Authentication screens use a fixed white surface, so always use
              // the light-background artwork regardless of the system theme.
              const BrandLogo.vertical(
                size: BrandLogoSize.lg,
                tone: BrandTone.light,
              ),
              const SizedBox(height: 8),
              Text(
                AppBrand.tagline.toUpperCase(),
                textAlign: TextAlign.center,
                style: AppBrand.taglineStyle
                    .copyWith(fontSize: 8.5, letterSpacing: 1.8),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
