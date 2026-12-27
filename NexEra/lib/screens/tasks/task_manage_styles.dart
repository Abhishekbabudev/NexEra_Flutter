import 'package:material_ui/material_ui.dart';

import '../../core/nx_text.dart';
import '../../core/theme/app_colors.dart';

abstract final class TaskManageStyles {
  static const horizontalPadding = EdgeInsets.symmetric(horizontal: 16);
  static const toolbarPadding = EdgeInsets.symmetric(horizontal: 8);
  static const saveMargin = EdgeInsets.only(right: 16);
  static const namePadding = EdgeInsets.only(left: 12);
  static const gridPadding = EdgeInsets.all(12);
  static const iconPadding = EdgeInsets.all(3);
  static const itemMargin = EdgeInsets.only(bottom: 8);
  static const itemPadding = EdgeInsets.only(left: 10);
  static const itemRadius = 14.0;
  static const iconSize = 42.0;
  static const itemIconSize = 32.0;
  static const backButtonSize = 44.0;
  static const inputHeight = 56.0;
  static const inputIconOpacity = 0.5;
  static const inputIconSize = 20.0;

  static final title = nx(18, AppColors.textPrimary, bold: true);
  static final gridIcon = nx(22, AppColors.textPrimary);
  static final itemIcon = nx(18, AppColors.textPrimary);
  static final itemName = nx(14, AppColors.textPrimary, bold: true);
}
