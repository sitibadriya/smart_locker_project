import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTextStyles {
  static const TextStyle pageTitle = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w800,
    color: AppColors.navy,
    height: 1.3,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: AppColors.navy,
    height: 1.4,
  );

  static const TextStyle muted = TextStyle(
    fontSize: 12,
    color: AppColors.textSecondary,
    height: 1.5,
  );
}
