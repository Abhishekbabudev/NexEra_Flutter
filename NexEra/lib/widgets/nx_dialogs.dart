import 'package:material_ui/material_ui.dart';

import '../core/theme/app_buttons.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_styles.dart';
import '../core/theme/app_typography.dart';

/// Two-button alert (`AlertDialog.Builder` with the app's Material theme:
/// green, upper-case buttons). Returns true when the positive button is hit.
Future<bool> showNxConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String positive,
  required String negative,
}) async {
  final bool? result = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      backgroundColor: AppColors.bgCard,
      surfaceTintColor: AppStyles.surfaceTint,
      shape: AppStyles.dialogShape,
      titlePadding: AppStyles.dialogTitlePadding,
      contentPadding: AppStyles.dialogContentPadding,
      actionsPadding: AppStyles.dialogActionsPadding,
      title: Text(title, style: AppTypography.dialogTitle),
      content: Text(message, style: AppTypography.dialogMessage),
      actions: <Widget>[
        TextButton(
          style: AppButtons.dialog,
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(negative.toUpperCase()),
        ),
        TextButton(
          style: AppButtons.dialog,
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(positive.toUpperCase()),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Single-choice list dialog (`AlertDialog.Builder.setItems`). Returns the
/// chosen index, or null when dismissed.
Future<int?> showNxItemPicker(
  BuildContext context, {
  required String title,
  required List<String> items,
}) {
  return showDialog<int>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      backgroundColor: AppColors.bgCard,
      surfaceTintColor: AppStyles.surfaceTint,
      shape: AppStyles.dialogShape,
      titlePadding: AppStyles.pickerTitlePadding,
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: AppTypography.dialogTitle),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: items.length,
          itemBuilder: (BuildContext c, int i) => InkWell(
            onTap: () => Navigator.of(ctx).pop(i),
            child: Container(
              constraints: AppStyles.pickerItemConstraints,
              alignment: Alignment.centerLeft,
              padding: AppStyles.pickerItemPadding,
              child: Text(items[i], style: AppTypography.dialogOption),
            ),
          ),
        ),
      ),
    ),
  );
}
