import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppStyles {
  static const shadow = Colors.black;
  static const surfaceTint = Colors.transparent;
  static const cardRadius = 16.0;
  static const cardElevation = 2.0;
  static const sectionRadius = 20.0;
  static const sectionElevation = 4.0;
  static const sectionPadding = EdgeInsets.all(16);
  static const sectionMargin = EdgeInsets.fromLTRB(16, 0, 16, 16);
  static const compactMargin = EdgeInsets.fromLTRB(16, 0, 16, 12);
  static const headingPadding = EdgeInsets.fromLTRB(20, 0, 20, 10);

  static const navHeight = 72.0;
  static const navElevation = 16.0;
  static const navShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.only(
      topLeft: Radius.circular(24),
      topRight: Radius.circular(24),
    ),
  );
  static const navIconSize = 24.0;
  static EdgeInsets navPadding(double inset) => EdgeInsets.only(bottom: inset);
  static EdgeInsets scrollPadding(
    double inset, {
    double top = 0,
    double gap = 16,
  }) => EdgeInsets.only(top: top, bottom: navHeight + gap + inset);

  static const dialogShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(4)),
  );
  static const dialogTitlePadding = EdgeInsets.fromLTRB(24, 24, 24, 0);
  static const dialogContentPadding = EdgeInsets.fromLTRB(24, 20, 24, 24);
  static const dialogActionsPadding = EdgeInsets.fromLTRB(8, 0, 8, 8);
  static const pickerTitlePadding = EdgeInsets.fromLTRB(24, 24, 24, 12);
  static const pickerItemPadding = EdgeInsets.symmetric(
    horizontal: 24,
    vertical: 8,
  );
  static const pickerItemConstraints = BoxConstraints(minHeight: 48);

  static const toastPadding = EdgeInsets.symmetric(
    horizontal: 20,
    vertical: 12,
  );
  static const toastDecoration = BoxDecoration(
    color: AppColors.toast,
    borderRadius: BorderRadius.all(Radius.circular(24)),
  );
}
