import 'package:bike_community_app/core/theme/app_colors.dart';
import 'package:bike_community_app/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AppColors palette test', () {
    expect(AppColors.primary, const Color(0xFF1FD694));
    expect(AppColors.background, const Color(0xFF071913));
    expect(AppColors.surface, const Color(0xFF0D2920));
    expect(AppColors.textPrimary, const Color(0xFFFFFFFF));
    expect(AppColors.textOnPrimary, const Color(0xFF032015));
  });

  test('AppTheme dark theme configuration test', () {
    final theme = AppTheme.darkTheme;
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, AppColors.background);
    expect(theme.primaryColor, AppColors.primary);
  });
}
