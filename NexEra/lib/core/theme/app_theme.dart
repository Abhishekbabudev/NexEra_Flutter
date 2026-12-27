import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  static const systemOverlay = SystemUiOverlayStyle(
    statusBarColor: AppColors.bgMain,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.bgBottomNav,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarContrastEnforced: false,
  );

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTypography.family,
      scaffoldBackgroundColor: AppColors.bgMain,
      colorScheme: const ColorScheme.light(
        primary: AppColors.greenPrimary,
        onPrimary: AppColors.textWhite,
        secondary: AppColors.greenAccent,
        onSecondary: AppColors.textWhite,
        surface: AppColors.bgCard,
      ),
      splashFactory: InkRipple.splashFactory,
      splashColor: AppColors.splash,
      highlightColor: AppColors.highlight,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.greenPrimary,
        selectionHandleColor: AppColors.greenPrimary,
        selectionColor: AppColors.greenPrimary.withValues(alpha: 0.3),
      ),
    );
  }
}
