import 'package:material_ui/material_ui.dart';

import '../nx_text.dart';
import 'app_colors.dart';

abstract final class AppInputs {
  static const cursor = AppColors.greenPrimary;
  static const radius = 14.0;
  static const borderWidth = 1.0;
  static final text = nx(15, AppColors.textPrimary);
  static final hint = nx(15, AppColors.textHint);
  static InputDecoration collapsed(String hintText) =>
      InputDecoration.collapsed(hintText: hintText, hintStyle: hint);
  static BoxDecoration box({
    required Color color,
    required double radius,
    required Color borderColor,
    required double borderWidth,
  }) => BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: borderColor, width: borderWidth),
  );

  static const errorMargin = EdgeInsets.only(top: 4);
  static const badgeSize = 22.0;
  static const badge = BoxDecoration(
    color: AppColors.error,
    shape: BoxShape.circle,
  );
  static final badgeText = nx(
    14,
    AppColors.textWhite,
    bold: true,
  ).copyWith(height: 1.1);
  static const errorElevation = 4.0;
  static const errorRadius = BorderRadius.all(Radius.circular(4));
  static const errorPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 8);
  static final errorText = nx(14, Colors.black);
}
