import 'package:material_ui/material_ui.dart';

import '../core/theme/app_buttons.dart';
import 'nx_icon.dart';

/// `ImageButton` with a borderless ripple. The icon is drawn at its intrinsic
/// size centred in the box (ImageButton's default `scaleType="center"`).
class NxIconButton extends StatelessWidget {
  const NxIconButton({
    super.key,
    required this.icon,
    required this.boxSize,
    this.onTap,
    this.enabled = true,
  });

  final NxIconData icon;
  final double boxSize;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : AppButtons.disabledOpacity,
      child: InkResponse(
        onTap: enabled ? onTap : null,
        radius: AppButtons.iconRippleRadius(boxSize),
        child: SizedBox(
          width: boxSize,
          height: boxSize,
          child: Center(child: NxIcon(icon)),
        ),
      ),
    );
  }
}
