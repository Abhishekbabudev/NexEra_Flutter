/// Minimal SVG / Android `pathData` parser. Pure Dart: it drives a [PathSink],
/// so it can be unit-tested without Flutter. Supports M L H V C S Q T A Z in
/// absolute and relative form (everything the app's icons use).
abstract interface class PathSink {
  void moveTo(double x, double y);
  void lineTo(double x, double y);
  void cubicTo(double x1, double y1, double x2, double y2, double x, double y);
  void quadTo(double x1, double y1, double x, double y);
  void arcTo(
    double rx,
    double ry,
    double rotationDeg,
    bool largeArc,
    bool sweep,
    double x,
    double y,
  );
  void close();
}

final RegExp _token = RegExp(
  r'[MmLlHhVvCcSsQqTtAaZz]|[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?',
);

void parseSvgPathData(String d, PathSink sink) {
  final List<String> toks = _token
      .allMatches(d)
      .map((RegExpMatch m) => m.group(0)!)
      .toList();
  int i = 0;
  double cx = 0, cy = 0, sx = 0, sy = 0;
  double lastCx = 0, lastCy = 0; // last cubic/quad control point
  String prevCmd = '';
  String cmd = '';

  bool isCmd(String s) => RegExp(r'^[A-Za-z]$').hasMatch(s);
  double num() => double.parse(toks[i++]);
  bool flag() {
    final String t = toks[i++];
    return t != '0';
  }

  while (i < toks.length) {
    if (isCmd(toks[i])) {
      cmd = toks[i++];
    } else if (cmd == '') {
      throw FormatException('Path data must start with a command: $d');
    } else if (cmd == 'M') {
      cmd = 'L'; // implicit lineto after moveto
    } else if (cmd == 'm') {
      cmd = 'l';
    }
    final bool rel = cmd == cmd.toLowerCase();
    final String c = cmd.toUpperCase();
    switch (c) {
      case 'M':
        double x = num(), y = num();
        if (rel) {
          x += cx;
          y += cy;
        }
        sink.moveTo(x, y);
        cx = sx = x;
        cy = sy = y;
      case 'L':
        double x = num(), y = num();
        if (rel) {
          x += cx;
          y += cy;
        }
        sink.lineTo(x, y);
        cx = x;
        cy = y;
      case 'H':
        double x = num();
        if (rel) x += cx;
        sink.lineTo(x, cy);
        cx = x;
      case 'V':
        double y = num();
        if (rel) y += cy;
        sink.lineTo(cx, y);
        cy = y;
      case 'C':
        double x1 = num(),
            y1 = num(),
            x2 = num(),
            y2 = num(),
            x = num(),
            y = num();
        if (rel) {
          x1 += cx;
          y1 += cy;
          x2 += cx;
          y2 += cy;
          x += cx;
          y += cy;
        }
        sink.cubicTo(x1, y1, x2, y2, x, y);
        lastCx = x2;
        lastCy = y2;
        cx = x;
        cy = y;
      case 'S':
        double x2 = num(), y2 = num(), x = num(), y = num();
        if (rel) {
          x2 += cx;
          y2 += cy;
          x += cx;
          y += cy;
        }
        final bool smooth =
            'CS'.contains(prevCmd.toUpperCase()) && prevCmd != '';
        final double x1 = smooth ? 2 * cx - lastCx : cx;
        final double y1 = smooth ? 2 * cy - lastCy : cy;
        sink.cubicTo(x1, y1, x2, y2, x, y);
        lastCx = x2;
        lastCy = y2;
        cx = x;
        cy = y;
      case 'Q':
        double x1 = num(), y1 = num(), x = num(), y = num();
        if (rel) {
          x1 += cx;
          y1 += cy;
          x += cx;
          y += cy;
        }
        sink.quadTo(x1, y1, x, y);
        lastCx = x1;
        lastCy = y1;
        cx = x;
        cy = y;
      case 'T':
        double x = num(), y = num();
        if (rel) {
          x += cx;
          y += cy;
        }
        final bool smooth =
            'QT'.contains(prevCmd.toUpperCase()) && prevCmd != '';
        final double x1 = smooth ? 2 * cx - lastCx : cx;
        final double y1 = smooth ? 2 * cy - lastCy : cy;
        sink.quadTo(x1, y1, x, y);
        lastCx = x1;
        lastCy = y1;
        cx = x;
        cy = y;
      case 'A':
        final double rx = num(), ry = num(), rot = num();
        final bool large = flag(), sweep = flag();
        double x = num(), y = num();
        if (rel) {
          x += cx;
          y += cy;
        }
        sink.arcTo(rx, ry, rot, large, sweep, x, y);
        cx = x;
        cy = y;
      case 'Z':
        sink.close();
        cx = sx;
        cy = sy;
      default:
        throw FormatException('Unsupported path command "$cmd" in: $d');
    }
    prevCmd = cmd;
  }
}
