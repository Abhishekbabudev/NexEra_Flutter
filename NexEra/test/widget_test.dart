import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexera/charts/mp_donut_chart.dart';
import 'package:nexera/core/theme/app_colors.dart';
import 'package:nexera/widgets/circular_progress.dart';

Future<bool> _hasNonWhitePixels(WidgetTester tester, Widget widget) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: SizedBox(width: 160, height: 160, child: widget)),
      ),
    ),
  );
  final ui.Image image =
      await tester.binding.runAsync(
        () => captureImage(find.byWidget(widget).evaluate().single),
      ) ??
      (throw StateError('Failed to capture widget image'));
  final data = await tester.binding.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  );
  if (data == null) return false;
  for (int i = 0; i < data.lengthInBytes; i += 4) {
    final int r = data.getUint8(i);
    final int g = data.getUint8(i + 1);
    final int b = data.getUint8(i + 2);
    final int a = data.getUint8(i + 3);
    if (a > 0 && (r != 255 || g != 255 || b != 255)) {
      return true;
    }
  }
  return false;
}

void main() {
  testWidgets('MpDonutChart renders visible ring at 0%, 50%, 100%, and 0/0', (
    WidgetTester tester,
  ) async {
    const List<Color> colors = <Color>[
      AppColors.chartCompleted,
      AppColors.chartMissed,
    ];

    // 0% completed (missed-only full 360° ring)
    expect(
      await _hasNonWhitePixels(
        tester,
        const MpDonutChart(values: <double>[0, 5], colors: colors, phase: 1),
      ),
      isTrue,
    );

    // 100% completed (completed-only full 360° ring)
    expect(
      await _hasNonWhitePixels(
        tester,
        const MpDonutChart(values: <double>[5, 0], colors: colors, phase: 1),
      ),
      isTrue,
    );

    // 50% completed
    expect(
      await _hasNonWhitePixels(
        tester,
        const MpDonutChart(values: <double>[3, 3], colors: colors, phase: 1),
      ),
      isTrue,
    );

    // 0/0 tasks (empty fallback track ring)
    expect(
      await _hasNonWhitePixels(
        tester,
        const MpDonutChart(values: <double>[0, 0], colors: colors, phase: 1),
      ),
      isTrue,
    );
  });

  testWidgets('NxCircularProgress renders visible ring at 0%, 50%, and 100%', (
    WidgetTester tester,
  ) async {
    expect(
      await _hasNonWhitePixels(tester, const NxCircularProgress(progress: 0)),
      isTrue,
    );
    expect(
      await _hasNonWhitePixels(tester, const NxCircularProgress(progress: 50)),
      isTrue,
    );
    expect(
      await _hasNonWhitePixels(tester, const NxCircularProgress(progress: 100)),
      isTrue,
    );
  });
}
