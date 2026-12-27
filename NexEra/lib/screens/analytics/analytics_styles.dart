import 'package:material_ui/material_ui.dart';

import '../../core/nx_text.dart';
import '../../core/theme/app_colors.dart';

abstract final class AnalyticsStyles {
  static const selectorRadius = 12.0;
  static const selectorIconSize = 20.0;
  static const selectorPadding = EdgeInsets.symmetric(horizontal: 14);
  static const tabsPadding = EdgeInsets.all(4);
  static const miniPadding = EdgeInsets.only(top: 4);
  static const titlePadding = EdgeInsets.only(bottom: 16);
  static const rowPadding = EdgeInsets.only(bottom: 12);
  static const legendPadding = EdgeInsets.only(left: 24);
  static const legendTextPadding = EdgeInsets.only(left: 8);
  static const legendMarkerSize = 10.0;
  static const donutSize = 160.0;
  static const donutColors = <Color>[
    AppColors.chartCompleted,
    AppColors.chartMissed,
  ];

  static const _tabRadius = BorderRadius.all(Radius.circular(50));
  static const tabs = BoxDecoration(
    color: AppColors.bgCard,
    borderRadius: _tabRadius,
    border: Border.fromBorderSide(BorderSide(color: AppColors.divider)),
  );
  static BoxDecoration tab(bool selected) => BoxDecoration(
    color: selected ? AppColors.bgCategorySelected : AppColors.bgCard,
    borderRadius: _tabRadius,
  );
  static TextStyle tabLabel(bool selected, {required bool bold}) => nx(
    13,
    selected ? AppColors.greenPrimary : AppColors.textSecondary,
    bold: bold,
  );
  static final selector = nx(14, AppColors.textPrimary);
  static final donutPercentage = nx(20, AppColors.textPrimary, bold: true);
}
