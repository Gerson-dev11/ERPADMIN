import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const background = Color(0xFFF2F5FA);
  static const surface = Colors.white;
  static const primary = Color(0xFF07539A);
  static const primaryDark = Color(0xFF083B73);
  static const primaryLight = Color(0xFFD7E9FF);
  static const brandRed = Color(0xFFC9142C);
  static const brandYellow = Color(0xFFFFD923);

  static const textPrimary = Color(0xFF152641);
  static const textSecondary = Color(0xFF50617A);
  static const border = Color(0xFFD9E2EF);

  static const success = Color(0xFF187653);
  static const warning = Color(0xFF9A5B00);
  static const error = brandRed;
  static const info = primary;

  static const sidebarBackground = Color(0xFF082D57);
  static const sidebarTextMuted = Color(0xFFC3D4EA);
  static const sidebarTextActive = Colors.white;
}

class AppTextStyles {
  AppTextStyles._();

  static const TextStyle mono = TextStyle(
    fontFamily: 'RobotoMono',
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  static const TextStyle tableHeader = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.bold,
    color: AppColors.textSecondary,
    letterSpacing: 0.5,
  );

  static const TextStyle tableCell = TextStyle(
    fontSize: 14,
    color: AppColors.textPrimary,
    fontWeight: FontWeight.w500,
  );
}

class AppSpacing {
  AppSpacing._();
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
}
