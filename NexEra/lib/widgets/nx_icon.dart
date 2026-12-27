import 'package:material_ui/material_ui.dart';

import '../core/svg_path.dart';
import '../core/theme/app_colors.dart';

/// Adapter: SVG path commands -> `dart:ui` [Path].
class _UiPathSink implements PathSink {
  final Path path = Path();

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
  @override
  void lineTo(double x, double y) => path.lineTo(x, y);
  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x,
    double y,
  ) => path.cubicTo(x1, y1, x2, y2, x, y);
  @override
  void quadTo(double x1, double y1, double x, double y) =>
      path.quadraticBezierTo(x1, y1, x, y);
  @override
  void arcTo(
    double rx,
    double ry,
    double rotationDeg,
    bool largeArc,
    bool sweep,
    double x,
    double y,
  ) => path.arcToPoint(
    Offset(x, y),
    radius: Radius.elliptical(rx, ry),
    rotation: rotationDeg,
    largeArc: largeArc,
    clockwise: sweep,
  );
  @override
  void close() => path.close();
}

class _IconStroke {
  const _IconStroke(
    this.d, {
    this.stroke,
    this.width = 0,
    this.cap = StrokeCap.butt,
    this.join = StrokeJoin.miter,
    this.fill,
  });
  final String d;
  final Color? stroke;
  final double width;
  final StrokeCap cap;
  final StrokeJoin join;
  final Color? fill;
}

/// A 24x24-viewport vector icon (converted from the app's vector drawables).
class NxIconData {
  const NxIconData(this._paths, this.intrinsicSize);
  final List<_IconStroke> _paths;

  /// The size (dp) the Android drawable declared; used as default.
  final double intrinsicSize;

  static const double viewport = 24;
}

/// All icons used by the app (1:1 with `res/drawable/ic_*.xml`).
class NxIcons {
  NxIcons._();

  static const Color _green = AppColors.greenPrimary;

  static const NxIconData add = NxIconData(<_IconStroke>[
    _IconStroke(
      'M12,5v14M5,12h14',
      stroke: _green,
      width: 1.8,
      cap: StrokeCap.round,
    ),
    _IconStroke(
      'M12,22c5.523,0 10,-4.477 10,-10S17.523,2 12,2 2,6.477 2,12s4.477,10 10,10z',
      stroke: _green,
      width: 1.5,
    ),
  ], 24);

  static const NxIconData arrowBack = NxIconData(<_IconStroke>[
    _IconStroke(
      'M15,18l-6,-6 6,-6',
      stroke: AppColors.textPrimary,
      width: 2,
      cap: StrokeCap.round,
      join: StrokeJoin.round,
    ),
  ], 24);

  static const NxIconData bell = NxIconData(<_IconStroke>[
    _IconStroke(
      'M18,8A6,6 0,0 0,6 8c0,7 -3,9 -3,9h18s-3,-2 -3,-9M13.73,21a2,2 0,0 1,-3.46 0',
      stroke: AppColors.textSecondary,
      width: 1.5,
      cap: StrokeCap.round,
      join: StrokeJoin.round,
    ),
  ], 22);

  static const NxIconData check = NxIconData(<_IconStroke>[
    _IconStroke(
      'M4,13 L9,18 L20,7',
      stroke: AppColors.textWhite,
      width: 2.5,
      cap: StrokeCap.round,
      join: StrokeJoin.round,
    ),
  ], 18);

  static const NxIconData chevronRight = NxIconData(<_IconStroke>[
    _IconStroke(
      'M9,18l6,-6 -6,-6',
      stroke: AppColors.textHint,
      width: 2,
      cap: StrokeCap.round,
      join: StrokeJoin.round,
    ),
  ], 20);

  static const NxIconData delete = NxIconData(<_IconStroke>[
    _IconStroke(
      'M6,19c0,1.1 0.9,2 2,2h8c1.1,0 2,-0.9 2,-2V7H6v12zM8,9h8v10H8V9zM15.5,4l-1,-1h-5l-1,1H5v2h14V4z',
      fill: AppColors.orangeMissed,
    ),
  ], 24);

  static const NxIconData dropdown = NxIconData(<_IconStroke>[
    _IconStroke(
      'M6,9l6,6 6,-6',
      stroke: AppColors.textPrimary,
      width: 2,
      cap: StrokeCap.round,
      join: StrokeJoin.round,
    ),
  ], 16);

  static const NxIconData stats = NxIconData(<_IconStroke>[
    _IconStroke(
      'M6,20V10M12,20V4M18,20v-6',
      stroke: _green,
      width: 1.8,
      cap: StrokeCap.round,
    ),
  ], 24);

  static const NxIconData today = NxIconData(<_IconStroke>[
    _IconStroke(
      'M8,2v3M16,2v3M3.5,9.09h17M21,8.5V17c0,3-1.5,5-5,5H8c-3.5,0-5-2-5-5V8.5c0-3,1.5-5,5-5h8c3.5,0,5,2,5,5z',
      stroke: _green,
      width: 1.5,
      cap: StrokeCap.round,
      join: StrokeJoin.round,
    ),
    _IconStroke(
      'M15.69,13.7h.01M15.69,16.7h.01M11.99,13.7h.01M11.99,16.7h.01M8.29,13.7h.01M8.29,16.7h.01',
      stroke: _green,
      width: 2,
      cap: StrokeCap.round,
      join: StrokeJoin.round,
    ),
  ], 24);
}

final Map<String, Path> _pathCache = <String, Path>{};

Path _pathFor(String d) => _pathCache.putIfAbsent(d, () {
  final _UiPathSink sink = _UiPathSink();
  parseSvgPathData(d, sink);
  return sink.path;
});

class _IconPainter extends CustomPainter {
  const _IconPainter(this.icon);
  final NxIconData icon;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(
      size.width / NxIconData.viewport,
      size.height / NxIconData.viewport,
    );
    for (final _IconStroke p in icon._paths) {
      final Path path = _pathFor(p.d);
      if (p.fill != null) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.fill
            ..isAntiAlias = true
            ..color = p.fill!,
        );
      }
      if (p.stroke != null) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..isAntiAlias = true
            ..color = p.stroke!
            ..strokeWidth = p.width
            ..strokeCap = p.cap
            ..strokeJoin = p.join,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.icon != icon;
}

/// Draws [icon] at [size] dp (defaults to the Android drawable's intrinsic size).
class NxIcon extends StatelessWidget {
  const NxIcon(this.icon, {super.key, this.size});

  final NxIconData icon;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final double s = size ?? icon.intrinsicSize;
    return SizedBox(
      width: s,
      height: s,
      child: CustomPaint(painter: _IconPainter(icon)),
    );
  }
}
