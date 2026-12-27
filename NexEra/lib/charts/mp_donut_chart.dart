import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import 'mp_chart_math.dart';

/// Re-creation of the Android `PieChart` (donut): hole 65 %, translucent ring
/// to 70 %, 2dp slice spacing, starts at 12 o'clock, clockwise.
class MpDonutChart extends StatelessWidget {
  const MpDonutChart({
    super.key,
    required this.values,
    required this.colors,
    this.phase = 1,
  });

  /// Slice values (only values > 0 should be passed, as the app did).
  final List<double> values;

  /// Slice colours **by index** (like `PieDataSet.setColors`).
  final List<Color> colors;

  /// Animation progress 0..1 (`animateY`).
  final double phase;

  @override
  Widget build(BuildContext context) {
    final double dpr = MediaQuery.devicePixelRatioOf(context);
    return SizedBox.expand(
      child: CustomPaint(
        painter: _DonutPainter(
          values: values,
          colors: colors,
          phase: phase,
          dpr: dpr,
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.values,
    required this.colors,
    required this.phase,
    required this.dpr,
  });

  final List<double> values;
  final List<Color> colors;
  final double phase;
  final double dpr;

  static double _rad(double deg) => deg * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = Offset(size.width / 2, size.height / 2);
    // PieDataSet.selectionShift defaults to 18 (raw pixels) around the circle.
    final double radius = math.min(size.width, size.height) / 2 - 18 / dpr;
    if (radius <= 0) return;
    final double holeRadius = radius * 0.65;
    final double transparentRadius = radius * 0.70;

    final List<DonutSlice> slices = donutSlices(
      values,
      radius: radius,
      innerRadius: holeRadius,
      sliceSpace: 2,
      phase: phase,
    );
    final Rect outer = Rect.fromCircle(center: c, radius: radius);
    final Rect inner = Rect.fromCircle(center: c, radius: holeRadius);

    if (slices.isEmpty) {
      final Path track = Path()
        ..fillType = PathFillType.evenOdd
        ..addOval(outer)
        ..addOval(inner);
      canvas.drawPath(
        track,
        Paint()
          ..style = PaintingStyle.fill
          ..isAntiAlias = true
          ..color = AppColors.divider,
      );
    }

    for (int i = 0; i < slices.length; i++) {
      final DonutSlice s = slices[i];
      if (s.sweepOuter <= 0) continue;
      final Path p;
      if (s.sweepOuter >= 359.999) {
        // Skia/Impeller Path.arcTo degenerates for a full 360° (2π) sweep.
        p = Path()
          ..fillType = PathFillType.evenOdd
          ..addOval(outer)
          ..addOval(inner);
      } else {
        p = Path()
          ..arcTo(outer, _rad(s.startOuter), _rad(s.sweepOuter), true)
          ..arcTo(
            inner,
            _rad(s.startInner + s.sweepInner),
            -_rad(s.sweepInner),
            false,
          )
          ..close();
      }
      canvas.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.fill
          ..isAntiAlias = true
          ..color = colors[i % colors.length],
      );
    }

    // hole (white) + translucent white ring between 65 % and 70 %
    canvas.drawCircle(
      c,
      holeRadius,
      Paint()
        ..color = AppColors.bgCard
        ..isAntiAlias = true,
    );
    final Path ring = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: c, radius: transparentRadius))
      ..addOval(inner);
    canvas.drawPath(
      ring,
      Paint()
        ..isAntiAlias = true
        ..color = AppColors.bgCard.withAlpha(
          (105 * phase).round().clamp(0, 255),
        ),
    );
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.values != values ||
      old.phase != phase ||
      old.colors != colors ||
      old.dpr != dpr;
}
