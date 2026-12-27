import 'package:material_ui/material_ui.dart';

import '../nx_text.dart';
import 'app_colors.dart';

abstract final class AppButtons {
  static const padding = EdgeInsets.all(8);
  static const primaryColor = AppColors.greenButton;
  static const primaryElevation = 2.0;
  static const primaryRadius = BorderRadius.all(Radius.circular(18));
  static const primaryHeight = 52.0;
  static const primaryDecoration = BoxDecoration(
    color: primaryColor,
    borderRadius: primaryRadius,
  );
  static final primaryLabel = nx(
    15,
    AppColors.textWhite,
    bold: true,
    letterSpacing: 15 * 0.0892857143,
  );
  static final save = nx(15, AppColors.greenPrimary, bold: true);
  static final dialog = TextButton.styleFrom(
    foregroundColor: AppColors.greenPrimary,
    textStyle: nx(
      14,
      AppColors.greenPrimary,
      medium: true,
      letterSpacing: 1.25,
    ),
    padding: const EdgeInsets.symmetric(horizontal: 8),
    minimumSize: const Size(64, 36),
  );

  static TextStyle navigationLabel(bool active) =>
      nx(11, active ? AppColors.greenPrimary : AppColors.textSecondary);

  static const disabledOpacity = 0.3;
  static double iconRippleRadius(double boxSize) => boxSize / 2 + 4;

  // The same outline frames task icons, reminder types and reminder chips.
  static const selected = BoxDecoration(
    color: AppColors.bgCategorySelected,
    borderRadius: BorderRadius.all(Radius.circular(14)),
    border: Border.fromBorderSide(
      BorderSide(color: AppColors.greenPrimary, width: 1.5),
    ),
  );
  static const unselected = BoxDecoration(
    color: AppColors.bgCard,
    borderRadius: BorderRadius.all(Radius.circular(14)),
    border: Border.fromBorderSide(BorderSide(color: AppColors.divider)),
  );
  static BoxDecoration choice(bool isSelected) =>
      isSelected ? selected : unselected;
}
