import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexera/app.dart';
import 'package:nexera/core/nx_date.dart';
import 'package:nexera/data/key_value_store.dart';
import 'package:nexera/data/task_repository.dart';
import 'package:nexera/models/reminder.dart';
import 'package:nexera/screens/navigation.dart';
import 'package:nexera/services/app_services.dart';
import 'package:nexera/widgets/bottom_nav_bar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Use the bundled font to exercise real label widths at phone sizes.
  setUpAll(() async {
    final loader = FontLoader('Roboto');
    for (final weight in ['Regular', 'Medium', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/Roboto-$weight.ttf'));
    }
    await loader.load();
  });

  testWidgets('Navigation stays above the bottom inset after resize', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    AppServices.repo = TaskRepository(MemoryKeyValueStore());
    await tester.pumpWidget(const NexeraApp());
    await tester.pump(const Duration(milliseconds: 300));

    for (final size in const [
      Size(320, 568),
      Size(844, 390),
      Size(768, 1024),
    ]) {
      final side = size.width > size.height ? 44.0 : 0.0;
      tester.view.physicalSize = size;
      tester.view.padding = FakeViewPadding(
        left: side,
        right: side,
        bottom: 20,
      );
      await tester.pumpAndSettle();
      for (final (label, destination) in const [
        ('Add Task', NavTab.addTask),
        ('Stats', NavTab.stats),
        ('Reminders', NavTab.reminders),
        ('Today', NavTab.today),
      ]) {
        final bar = find.byType(BottomNavBar);
        final tab = find.descendant(of: bar, matching: find.text(label));
        expect(
          tester.getBottomLeft(tab).dy,
          lessThanOrEqualTo(size.height - 20),
        );
        expect(tester.getTopLeft(bar).dx, side);
        await tester.tap(tab);
        await tester.pumpAndSettle();
        expect(tester.widget<BottomNavBar>(bar).current, destination);
      }
    }
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('Task, analytics and reminder navigation on ${platform.name}', (
      tester,
    ) async {
      final originalClock = NxDate.clock;
      NxDate.clock = () => DateTime(2025, 1, 13, 10);
      final ios = platform == TargetPlatform.iOS;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = ios
          ? const Size(390, 844)
          : const Size(360, 800);
      tester.view.padding = FakeViewPadding(
        top: ios ? 47 : 24,
        bottom: ios ? 34 : 16,
      );
      addTearDown(() {
        tester.view.reset();
        NxDate.clock = originalClock;
      });

      final store = MemoryKeyValueStore();
      AppServices.repo = TaskRepository(store);
      AppServices.repo.addReminder(
        Reminder(
          id: 'daily',
          text: 'Water plants',
          type: ReminderType.everyday,
          hour: 11,
          minute: 15,
        ),
      );
      await tester.pumpWidget(const NexeraApp());
      await tester.pump(const Duration(milliseconds: 300));

      Future<void> tap(String label) async {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      await tap('Add Task');
      await tap('Save');
      expect(find.text('Task name required'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Read');
      await tap('Save');
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Read'), findsOneWidget);
      final id = AppServices.repo.getAll().single.id;
      await tap('✏️');
      await tester.enterText(find.byType(TextField), 'Read daily');
      await tap('Save');
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      await tap('Today');
      expect(find.text('Read daily'), findsOneWidget);
      // Monday is the only enabled cell for this newly created task.
      final tick = find.byWidgetPredicate(
        (widget) => widget is InkResponse && widget.child is Ink,
      );
      await tester.tap(tick);
      await tester.pumpAndSettle();
      expect(find.text('1/1'), findsNWidgets(2));
      AppServices.repo = TaskRepository(store);
      final task = AppServices.repo.getById(id)!;
      expect(task.name, 'Read daily');
      expect(task.isCompletedOn(NxDate.todayKey()), isTrue);

      await tap('Stats');
      expect(find.text('100%'), findsNWidgets(2));
      await tap('Single Task');
      await tap('Read daily');
      expect(find.text('Read daily'), findsOneWidget);

      openRemindersScreen();
      await tester.pumpAndSettle();
      expect(find.text('Water plants'), findsOneWidget);
      expect(find.text('11:15'), findsOneWidget);
      await tap('One-time');
      expect(find.text('Pick a date'), findsOneWidget);
      await tap('ADD REMINDER');
      expect(find.text('Please enter a reminder text'), findsOneWidget);
      await tap('Today');
      final bar = find.byType(BottomNavBar);
      expect(
        tester.getSize(bar).height,
        BottomNavBar.height + tester.view.padding.bottom,
      );
      expect(find.text('Read daily'), findsOneWidget);
    }, variant: TargetPlatformVariant.only(platform));
  }
}
