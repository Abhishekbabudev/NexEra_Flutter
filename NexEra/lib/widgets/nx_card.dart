import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_inputs.dart';
import '../core/theme/app_styles.dart';

/// Equivalent of the Android `CardView` (corner radius + elevation).
class NxCard extends StatelessWidget {
  const NxCard({
    super.key,
    required this.child,
    this.radius = AppStyles.cardRadius,
    this.elevation = AppStyles.cardElevation,
    this.margin = EdgeInsets.zero,
    this.padding = EdgeInsets.zero,
    this.color = AppColors.bgCard,
  });

  final Widget child;
  final double radius;
  final double elevation;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: Material(
        color: color,
        elevation: elevation,
        shadowColor: AppStyles.shadow,
        surfaceTintColor: AppStyles.surfaceTint,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// `bg_input_field.xml`: rounded input background with a 1dp divider stroke.
class NxInputBox extends StatelessWidget {
  const NxInputBox({
    super.key,
    required this.child,
    this.height,
    this.padding = EdgeInsets.zero,
    this.color = AppColors.bgInput,
    this.radius = AppInputs.radius,
    this.borderColor = AppColors.divider,
    this.borderWidth = AppInputs.borderWidth,
    this.alignment = Alignment.center,
  });

  final Widget child;
  final double? height;
  final EdgeInsetsGeometry padding;
  final Color color;
  final double radius;
  final Color borderColor;
  final double borderWidth;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: padding,
      alignment: alignment,
      decoration: AppInputs.box(
        color: color,
        radius: radius,
        borderColor: borderColor,
        borderWidth: borderWidth,
      ),
      child: child,
    );
  }
}
