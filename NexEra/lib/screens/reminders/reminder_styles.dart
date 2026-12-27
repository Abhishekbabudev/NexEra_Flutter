import 'package:material_ui/material_ui.dart';

import '../../core/nx_text.dart';
import '../../core/theme/app_buttons.dart';
import '../../core/theme/app_colors.dart';

abstract final class ReminderStyles {
  static const fieldPadding = EdgeInsets.symmetric(horizontal: 14);
  static const labelPadding = EdgeInsets.only(left: 10);
  static const dailyPadding = EdgeInsets.only(right: 6);
  static const oncePadding = EdgeInsets.only(left: 6);
  static const emptyPadding = EdgeInsets.all(32);
  static const itemMargin = EdgeInsets.fromLTRB(16, 0, 16, 10);
  static const itemPadding = EdgeInsets.all(14);
  static const detailsPadding = EdgeInsets.only(left: 12, right: 8);
  static const chipPadding = EdgeInsets.symmetric(horizontal: 8, vertical: 2);
  static const itemElevation = 3.0;
  static const fieldHeight = 52.0;
  static const fieldIconSize = 20.0;
  static const typeHeight = 44.0;
  static const chevronSize = 18.0;
  static const bellSize = 40.0;
  static const deleteSize = 36.0;

  static final title = nx(20, AppColors.textPrimary, bold: true);
  static final emptyIcon = nx(48, AppColors.textPrimary);
  static final emptyTitle = nx(16, AppColors.textSecondary, bold: true);
  static final emptyHint = nx(13, AppColors.textHint);
  static final bell = nx(20, AppColors.textPrimary);
  static final message = nx(
    15,
    AppColors.textPrimary,
    bold: true,
    multiline: true,
  );
  static final time = nx(12, AppColors.greenPrimary, bold: true);
  static TextStyle typeLabel(bool selected) => nx(
    14,
    selected ? AppColors.textWhite : AppColors.greenPrimary,
    bold: true,
  );
  static BoxDecoration typeButton(bool selected) =>
      selected ? AppButtons.primaryDecoration : AppButtons.selected;
}
