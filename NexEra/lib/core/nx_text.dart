import 'package:material_ui/material_ui.dart';

/// Android `TextView`s include "font padding", which makes a single line of
/// Roboto 1.327 x the font size tall (head.yMax/yMin of the font). Flutter
/// uses 1.172 by default, so single-line labels get this explicit height to
/// keep every row/card the same height as the Android layout.
const double kSingleLineHeight = 1.327;

/// Text style equivalent of `android:textSize` (sp) + colour + bold.
/// [multiline] keeps the font's natural line spacing (1.172) as Android does
/// between the lines of a multi-line TextView.
TextStyle nx(
  double size,
  Color color, {
  bool bold = false,
  bool medium = false,
  bool multiline = false,
  double? letterSpacing,
}) => TextStyle(
  fontSize: size,
  color: color,
  fontWeight: bold
      ? FontWeight.w700
      : (medium ? FontWeight.w500 : FontWeight.w400),
  height: multiline ? null : kSingleLineHeight,
  letterSpacing: letterSpacing,
);
