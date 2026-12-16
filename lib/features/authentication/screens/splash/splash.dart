import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:auth_ui_app/core/branding/branding.dart';
import 'package:auth_ui_app/features/authentication/screens/onboarding/onboarding.dart';
import 'package:auth_ui_app/features/hrm/screens/manager/manager_dashboard.dart';
import 'package:auth_ui_app/features/hrm/screens/staff/staff_dashboard_screen.dart';
import 'package:auth_ui_app/services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeIn,
    );

    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutBack,
      ),
    );

    _animationController.forward();

    Timer(const Duration(milliseconds: 2400), () {
      if (mounted) {
        if (AuthService.instance.isLoggedIn()) {
          if (AuthService.instance.isManager()) {
            Get.off(
              () => const ManagerDashboardScreen(),
              transition: Transition.fadeIn,
              duration: const Duration(milliseconds: 500),
            );
          } else {
            Get.off(
              () => const HrmDashboardScreen(),
              transition: Transition.fadeIn,
              duration: const Duration(milliseconds: 500),
            );
          }
        } else {
          Get.off(
            () => const OnBoardingScreen(),
            transition: Transition.fadeIn,
            duration: const Duration(milliseconds: 500),
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;

    return Scaffold(
      // Same colour as the native splash so the hand-off is seamless.
      backgroundColor: BrandColors.background(brightness),
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandLogo.vertical(size: BrandLogoSize.xl),
                  const SizedBox(height: 14),
                  Text(
                    AppBrand.tagline.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: brightness == Brightness.dark
                        ? AppBrand.taglineStyle.copyWith(color: const Color(0xFF94A3B8))
                        : AppBrand.taglineStyle,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}