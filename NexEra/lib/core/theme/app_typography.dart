import 'package:material_ui/material_ui.dart';

import '../nx_text.dart';
import 'app_colors.dart';

/// Shared text roles. Keep Android-compatible line metrics in nx().
abstract final class AppTypography {
  static const family = 'Roboto';
  static const chartAxis = TextStyle(
    fontFamily: family,
    fontSize: 10,
    color: AppColors.textHint,
  );

  static final sectionTitle = nx(16, AppColors.textPrimary, bold: true);
  static final metric = nx(22, AppColors.textPrimary, bold: true);
  static final metricLabel = nx(12, AppColors.textSecondary);
  static final value = nx(13, AppColors.textPrimary, bold: true);
  static final caption = nx(11, AppColors.textSecondary);
  static final hint = nx(11, AppColors.textHint);
  static final emoji = nx(16, AppColors.textPrimary);
  static final dialogTitle = nx(20, AppColors.onSurface87, medium: true);
  static final dialogMessage = nx(16, AppColors.onSurface60, multiline: true);
  static final dialogOption = nx(16, AppColors.onSurface87, multiline: true);
  static final toast = nx(
    14,
    AppColors.textWhite,
    multiline: true,
  ).copyWith(decoration: TextDecoration.none);
}
