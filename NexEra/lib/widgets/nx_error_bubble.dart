import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_inputs.dart';

/// Visual stand-in for `EditText.setError(...)`: a red "!" badge and a small
/// popup under the field. Hide it (set [message] to null) when the user types.
class NxErrorBadge extends StatelessWidget {
  const NxErrorBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppInputs.badgeSize,
      height: AppInputs.badgeSize,
      alignment: Alignment.center,
      decoration: AppInputs.badge,
      child: Text('!', style: AppInputs.badgeText),
    );
  }
}

class NxErrorBubble extends StatelessWidget {
  const NxErrorBubble({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        color: AppColors.bgCard,
        elevation: AppInputs.errorElevation,
        borderRadius: AppInputs.errorRadius,
        child: Padding(
          padding: AppInputs.errorPadding,
          child: Text(message, style: AppInputs.errorText),
        ),
      ),
    );
  }
}
