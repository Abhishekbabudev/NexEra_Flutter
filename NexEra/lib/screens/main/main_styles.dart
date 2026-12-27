import 'package:material_ui/material_ui.dart';

import '../../core/nx_text.dart';
import '../../core/theme/app_colors.dart';

abstract final class MainStyles {
  static final progressTitle = nx(14, AppColors.textSecondary);
  static final percentage = nx(20, AppColors.greenPrimary, bold: true);
  static final motivation = nx(10, AppColors.greenMedium, multiline: true);
  static final leaf = nx(28, AppColors.textPrimary);
  static final month = nx(15, AppColors.textPrimary, bold: true);
  static final weekday = nx(10, AppColors.textHint);
  static final taskHeader = nx(13, AppColors.textSecondary, bold: true);
  static final hintIcon = nx(12, AppColors.textPrimary);
  static final hint = nx(12, AppColors.textHint);
  static final taskName = nx(
    11,
    AppColors.textPrimary,
    bold: true,
    multiline: true,
  );

  static TextStyle date(bool today) =>
      nx(13, today ? AppColors.textWhite : AppColors.textPrimary, bold: true);
  static TextStyle dayInitial(bool today) =>
      nx(9, today ? AppColors.greenPrimary : AppColors.textHint);

  static const countPadding = EdgeInsets.only(left: 16);
  static const trailingPadding = EdgeInsets.only(right: 8);
  static const hintPadding = EdgeInsets.only(top: 12);
  static const namePadding = EdgeInsets.only(left: 4);
  static const monthButtonSize = 32.0;
  static const weekButtonSize = 28.0;
  static const progressSize = 72.0;

  // Keep two physical pixels on either side of each tick.
  static EdgeInsets cellPadding(double pixelRatio) =>
      EdgeInsets.symmetric(horizontal: 2 / pixelRatio);
  static const tickSize = 26.0;
  static const tickRipple = 22.0;
  static const _tickRadius = BorderRadius.all(Radius.circular(7));
  static const checked = BoxDecoration(
    color: AppColors.tickChecked,
    borderRadius: _tickRadius,
  );
  static final disabled = _unchecked(0.3);
  static final today = _unchecked(1);
  static final past = _unchecked(0.85);
  static BoxDecoration _unchecked(double alpha) => BoxDecoration(
    color: AppColors.bgCard.withValues(alpha: alpha),
    borderRadius: _tickRadius,
    border: Border.all(
      color: AppColors.tickUnchecked.withValues(alpha: alpha),
      width: 1.5,
    ),
  );
}
