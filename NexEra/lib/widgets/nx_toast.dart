import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/theme/app_styles.dart';
import '../core/theme/app_typography.dart';

/// Android-style `Toast`: a dark pill near the bottom that fades in and
/// disappears after about 2 seconds.
class NxToast {
  NxToast._();

  static OverlayEntry? _entry;
  static Timer? _timer;

  static void show(BuildContext context, String message) {
    _timer?.cancel();
    _entry?.remove();
    final OverlayState? overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    final OverlayEntry entry = OverlayEntry(
      builder: (BuildContext ctx) => _ToastView(message: message),
    );
    _entry = entry;
    overlay.insert(entry);
    _timer = Timer(const Duration(milliseconds: 2000), () {
      entry.remove();
      if (identical(_entry, entry)) _entry = null;
    });
  }
}

class _ToastView extends StatelessWidget {
  const _ToastView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final double bottom =
        MediaQuery.paddingOf(context).bottom +
        MediaQuery.viewInsetsOf(context).bottom +
        64;
    return Positioned(
      left: 24,
      right: 24,
      bottom: bottom,
      child: IgnorePointer(
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: const Duration(milliseconds: 180),
            builder: (BuildContext c, double v, Widget? child) =>
                Opacity(opacity: v, child: child),
            child: Container(
              padding: AppStyles.toastPadding,
              decoration: AppStyles.toastDecoration,
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: AppTypography.toast,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
