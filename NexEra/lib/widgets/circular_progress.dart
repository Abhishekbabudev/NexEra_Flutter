import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';

/// Port of `CircularProgressView`. The Android view used a stroke of 8 raw
/// **pixels**, so the stroke is 8 / devicePixelRatio logical pixels here to
/// look the same on every screen density.
class NxCircularProgress extends StatelessWidget {
  const NxCircularProgress({super.key, required this.progress, this.size = 72});

  /// 0..100
  final double progress;
  final double size;

  @override
  Widget build(BuildContext context) {
    final double dpr = MediaQuery.devicePixelRatioOf(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _RingPainter(progress, math.max(8 / dpr, 4))),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.progress, this.stroke);

  final double progress;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final double half = stroke / 2;
    final Rect oval = Rect.fromLTRB(
      half,
      half,
      size.width - half,
      size.height - half,
    );
    final Paint track = Paint()
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = AppColors.divider;
    final Paint arc = Paint()
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = AppColors.greenPrimary;
    const double start = -math.pi / 2;
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (math.min(size.width, size.height) - stroke) / 2;
    canvas.drawCircle(center, radius, track);
    final double p = progress.clamp(0, 100).toDouble();
    if (p >= 100) {
      // A full 360° arc with round caps can leave a seam/gap at the join.
      canvas.drawCircle(center, radius, arc);
    } else if (p > 0) {
      canvas.drawArc(oval, start, 2 * math.pi * (p / 100), false, arc);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.stroke != stroke;
}
