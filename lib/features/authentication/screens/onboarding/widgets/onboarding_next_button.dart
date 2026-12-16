import 'package:flutter/material.dart';

import 'package:auth_ui_app/features/authentication/controllers/onboarding_controller.dart';
import 'package:auth_ui_app/utils/constants/app_design_system.dart' show AppColors;

class TOnBoardingNextButton extends StatelessWidget {
  const TOnBoardingNextButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      right: 24,
      bottom: 24,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => OnBoardingController.instance.nextPage(),
          borderRadius: BorderRadius.circular(30),
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
