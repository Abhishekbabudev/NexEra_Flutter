import 'dart:math' as math;
import 'dart:typed_data';

/// Pure-Dart ports of the layout maths used by MPAndroidChart 3.1.0, which
/// the Android app used for every chart. Keeping the same maths keeps the
/// charts looking the same.

double _log10(double v) => math.log(v) / math.ln10;

/// `Utils.roundToNextSignificant`.
double roundToNextSignificant(double number) {
  if (number.isInfinite || number.isNaN || number == 0.0) return 0.0;
  final double d = _log10(number < 0 ? -number : number).ceilToDouble();
  final int pw = 1 - d.toInt();
  final double magnitude = math.pow(10.0, pw).toDouble();
  final int shifted = (number * magnitude + 0.5).floor(); // Math.round
  return shifted / magnitude;
}

/// `Utils.nextUp(double)`.
double nextUp(double d) {
  if (d.isInfinite && d > 0) return d;
  final ByteData bd = ByteData(8)..setFloat64(0, d + 0.0);
  final int bits = bd.getInt64(0);
  bd.setInt64(0, bits + (d >= 0.0 ? 1 : -1));
  return bd.getFloat64(0);
}

/// `AxisRenderer.computeAxisValues`: the label positions for [min]..[max].
List<double> axisEntries(
  double min,
  double max, {
  int labelCount = 6,
  bool granularityEnabled = false,
  double granularity = 1.0,
}) {
  final double range = (max - min).abs();
  if (labelCount == 0 || range <= 0 || range.isInfinite) return <double>[];

  final double rawInterval = range / labelCount;
  double interval = roundToNextSignificant(rawInterval);
  if (granularityEnabled) {
    interval = interval < granularity ? granularity : interval;
  }

  final double intervalMagnitude = roundToNextSignificant(
    math.pow(10.0, _log10(interval).truncate()).toDouble(),
  );
  final int intervalSigDigit = (interval / intervalMagnitude).truncate();
  if (intervalSigDigit > 5) {
    interval = (10 * intervalMagnitude).floorToDouble();
  }

  final double first = interval == 0.0
      ? 0.0
      : (min / interval).ceil() * interval;
  final double last = interval == 0.0
      ? 0.0
      : nextUp((max / interval).floor() * interval);

  int n = 0;
  if (interval != 0.0 && last != first) {
    for (double f = first; f <= last; f += interval) {
      n++;
    }
  } else if (last == first && n == 0) {
    n = 1;
  }

  final List<double> entries = <double>[];
  double f = first;
  for (int i = 0; i < n; i++, f += interval) {
    entries.add(f == 0.0 ? 0.0 : f);
  }
  return entries;
}

/// `YAxis.calculate`: auto-scaled axis range with 10 % head/foot room.
({double min, double max}) autoYRange(
  double dataMin,
  double dataMax, {
  double spaceTopPct = 10,
  double spaceBottomPct = 10,
}) {
  double min = dataMin;
  double max = dataMax;
  if ((max - min).abs() == 0) {
    max += 1;
    min -= 1;
  }
  final double range = (max - min).abs();
  return (
    min: min - (range / 100) * spaceBottomPct,
    max: max + (range / 100) * spaceTopPct,
  );
}

/// One cubic bezier segment (control points + end point), in pixel space.
class CubicSegment {
  const CubicSegment(this.c1x, this.c1y, this.c2x, this.c2y, this.x, this.y);
  final double c1x, c1y, c2x, c2y, x, y;
}

/// `LineChartRenderer.drawCubicBezier` control-point maths (cubic intensity
/// 0.2). [xs]/[ys] are already in pixel space; returns one segment per point
/// after the first.
List<CubicSegment> cubicSegments(
  List<double> xs,
  List<double> ys, {
  double intensity = 0.2,
}) {
  final List<CubicSegment> out = <CubicSegment>[];
  final int size = xs.length;
  for (int j = 1; j < size; j++) {
    final int ppi = j < 2 ? j - 1 : j - 2;
    final int pi = j - 1;
    final int ni = j + 1 < size ? j + 1 : j;
    final double prevDx = (xs[j] - xs[ppi]) * intensity;
    final double prevDy = (ys[j] - ys[ppi]) * intensity;
    final double curDx = (xs[ni] - xs[pi]) * intensity;
    final double curDy = (ys[ni] - ys[pi]) * intensity;
    out.add(
      CubicSegment(
        xs[pi] + prevDx,
        ys[pi] + prevDy,
        xs[j] - curDx,
        ys[j] - curDy,
        xs[j],
        ys[j],
      ),
    );
  }
  return out;
}

/// Angles (degrees) of one donut slice, per `PieChartRenderer.drawDataSet`.
class DonutSlice {
  const DonutSlice({
    required this.startOuter,
    required this.sweepOuter,
    required this.startInner,
    required this.sweepInner,
  });
  final double startOuter, sweepOuter, startInner, sweepInner;
}

/// Slice geometry for a donut with [values], [radius] and [innerRadius]
/// (pixels), [sliceSpace] (pixels) and animation [phase] (0..1).
/// Starts at 270° (12 o'clock) and runs clockwise like MPAndroidChart.
List<DonutSlice> donutSlices(
  List<double> values, {
  required double radius,
  required double innerRadius,
  required double sliceSpace,
  double rotation = 270,
  double phase = 1,
}) {
  final double total = values.fold<double>(0, (double a, double b) => a + b);
  final List<DonutSlice> out = <DonutSlice>[];
  if (total <= 0) return out;
  const double deg2rad = math.pi / 180;
  final int visible = values
      .where((double v) => v.abs() > 1.17549435e-38)
      .length;
  final double space = visible <= 1 ? 0 : sliceSpace;
  double angle = 0;
  for (final double v in values) {
    final double sliceAngle = v / total * 360;
    if (!(v.abs() > 1.17549435e-38)) {
      angle += sliceAngle;
      out.add(
        const DonutSlice(
          startOuter: 0,
          sweepOuter: 0,
          startInner: 0,
          sweepInner: 0,
        ),
      );
      continue;
    }
    final double gapOuter = visible == 1 ? 0 : space / (deg2rad * radius);
    final double startOuter = rotation + (angle + gapOuter / 2) * phase;
    double sweepOuter = (sliceAngle - gapOuter) * phase;
    if (sweepOuter < 0) sweepOuter = 0;

    final double gapInner = visible == 1 || innerRadius == 0
        ? 0
        : space / (deg2rad * innerRadius);
    final double startInner = rotation + (angle + gapInner / 2) * phase;
    double sweepInner = (sliceAngle - gapInner) * phase;
    if (sweepInner < 0) sweepInner = 0;

    out.add(
      DonutSlice(
        startOuter: startOuter,
        sweepOuter: sweepOuter,
        startInner: startInner,
        sweepInner: sweepInner,
      ),
    );
    angle += sliceAngle;
  }
  return out;
}
