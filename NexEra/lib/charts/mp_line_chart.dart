import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';
import 'mp_chart_math.dart';

/// Re-creation of the two `LineChart` styles the Android app configured with
/// MPAndroidChart:
///  * [MpLineChart.trend]  - linear line, circles, axes, grid, % labels.
///  * [MpLineChart.mini]   - small bezier sparkline, no axes.
/// Layout rules (15dp minimum viewport offset, axis label space, 10 % axis
/// head-room, drawing order) follow MPAndroidChart 3.1.0.
class MpLineChart extends StatelessWidget {
  const MpLineChart.trend({
    super.key,
    required this.values,
    required this.labels,
    this.phase = 1,
  }) : mini = false;

  const MpLineChart.mini({super.key, required this.values})
    : mini = true,
      labels = const <String>[],
      phase = 1;

  final List<double> values;
  final List<String> labels;
  final bool mini;

  /// Animation progress 0..1 (`animateX`).
  final double phase;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: CustomPaint(
        painter: _LinePainter(
          values: values,
          labels: labels,
          mini: mini,
          phase: phase,
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.values,
    required this.labels,
    required this.mini,
    required this.phase,
  });

  final List<double> values;
  final List<String> labels;
  final bool mini;
  final double phase;

  static const double _minOffset = 15;

  TextPainter _text(String s) => TextPainter(
    text: TextSpan(text: s, style: AppTypography.chartAxis),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final int n = values.length;

    // ── axis ranges ────────────────────────────────────────────────────
    double yMin, yMax;
    List<double> yEntries = <double>[];
    List<double> xEntries = <double>[];
    if (mini) {
      final ({double min, double max}) r = autoYRange(
        values.reduce(math.min),
        values.reduce(math.max),
      );
      yMin = r.min;
      yMax = r.max;
    } else {
      yMin = 0;
      yMax = 100;
      yEntries = axisEntries(0, 100);
      xEntries = axisEntries(0, (n - 1).toDouble(), granularityEnabled: true);
    }

    // ── viewport offsets (BarLineChartBase.calculateOffsets) ───────────
    double left = _minOffset,
        top = _minOffset,
        right = _minOffset,
        bottom = _minOffset;
    if (!mini) {
      double longest = 0;
      for (final double e in yEntries) {
        longest = math.max(longest, _text('${e.toInt()}%').width);
      }
      left = math.max(_minOffset, longest + 5 * 2); // label width + 2 x xOffset
      const double xLabelHeight = 8 + 4; // text height + XAxis.yOffset
      bottom = math.max(_minOffset, xLabelHeight + 8); // + extraBottomOffset(8)
    }
    final Rect content = Rect.fromLTRB(
      left,
      top,
      size.width - right,
      size.height - bottom,
    );
    if (content.width <= 0 || content.height <= 0) return;

    double yPx(double v) =>
        content.bottom - (v - yMin) / (yMax - yMin) * content.height;
    double xPx(int i) =>
        n <= 1 ? content.left : content.left + i / (n - 1) * content.width;

    // ── axis lines, then grid lines (MPAndroidChart order) ─────────────
    if (!mini) {
      final Paint axis = Paint()
        ..color = AppColors.chartAxis
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke;
      canvas.drawLine(
        Offset(content.left, content.bottom),
        Offset(content.right, content.bottom),
        axis,
      );
      canvas.drawLine(
        Offset(content.left, content.top),
        Offset(content.left, content.bottom),
        axis,
      );

      final Paint grid = Paint()
        ..color = AppColors.divider
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke;
      for (final double e in yEntries) {
        final double y = yPx(e);
        canvas.drawLine(
          Offset(content.left, y),
          Offset(content.right, y),
          grid,
        );
      }
    }

    // ── data (clipped to the content rect) ─────────────────────────────
    final int visible = ((n - 1) * phase).floor() + 1;
    final List<double> xs = <double>[for (int i = 0; i < visible; i++) xPx(i)];
    final List<double> ys = <double>[
      for (int i = 0; i < visible; i++) yPx(values[i]),
    ];
    final double fillY = content.bottom; // fill baseline = bottom of the axis

    canvas.save();
    canvas.clipRect(content);
    final Path line = Path();
    final Path fill = Path();
    if (mini) {
      if (visible >= 2) {
        line.moveTo(xs[0], ys[0]);
        for (final CubicSegment s in cubicSegments(xs, ys)) {
          line.cubicTo(s.c1x, s.c1y, s.c2x, s.c2y, s.x, s.y);
        }
        fill
          ..addPath(line, Offset.zero)
          ..lineTo(xs.last, fillY)
          ..lineTo(xs.first, fillY)
          ..close();
      }
    } else {
      if (visible >= 2) {
        line.moveTo(xs[0], ys[0]);
        for (int i = 1; i < visible; i++) {
          line.lineTo(xs[i], ys[i]);
        }
        fill.moveTo(xs[0], fillY);
        for (int i = 0; i < visible; i++) {
          fill.lineTo(xs[i], ys[i]);
        }
        fill
          ..lineTo(xs.last, fillY)
          ..close();
      }
    }
    if (visible >= 2) {
      canvas.drawPath(
        fill,
        Paint()
          ..style = PaintingStyle.fill
          ..color = AppColors.chartLine.withAlpha(mini ? 30 : 25),
      );
      canvas.drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..isAntiAlias = true
          ..strokeWidth = mini ? 1.5 : 2
          ..color = AppColors.chartLine,
      );
    }
    canvas.restore();

    if (mini) return;

    // ── circles (drawn after the clip is removed) ──────────────────────
    final Paint dot = Paint()
      ..color = AppColors.chartLine
      ..isAntiAlias = true;
    final Paint hole = Paint()
      ..color = AppColors.bgCard
      ..isAntiAlias = true;
    for (int i = 0; i < visible; i++) {
      canvas.drawCircle(Offset(xs[i], ys[i]), 4, dot);
      canvas.drawCircle(Offset(xs[i], ys[i]), 2, hole);
    }

    // ── axis labels ────────────────────────────────────────────────────
    // y labels: right-aligned 5dp left of the viewport, baseline a little
    // below the grid line (capHeight / 2.5).
    const double capHeight = 7;
    for (final double e in yEntries) {
      final TextPainter tp = _text('${e.toInt()}%');
      final double baseline = yPx(e) + capHeight / 2.5;
      final double ascent = tp.computeDistanceToActualBaseline(
        TextBaseline.alphabetic,
      );
      tp.paint(canvas, Offset(content.left - 5 - tp.width, baseline - ascent));
    }
    // x labels: centred under their entry, top of the text 4dp below the axis.
    for (final double e in xEntries) {
      final int idx = e.round();
      if (idx != e || idx < 0 || idx >= labels.length) continue;
      final TextPainter tp = _text(labels[idx]);
      tp.paint(canvas, Offset(xPx(idx) - tp.width / 2, content.bottom + 4));
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.values != values ||
      old.phase != phase ||
      old.labels != labels ||
      old.mini != mini;
}
