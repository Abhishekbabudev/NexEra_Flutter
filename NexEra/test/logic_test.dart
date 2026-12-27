// Pure-Dart tests of the ported logic. Run with:  dart run test/logic_test.dart
// (or `flutter test`). No Flutter imports so they also run on the Dart VM alone.
import 'package:nexera/charts/mp_chart_math.dart';
import 'package:nexera/core/analytics_stats.dart';
import 'package:nexera/core/motivation.dart';
import 'package:nexera/core/nx_date.dart';
import 'package:nexera/data/key_value_store.dart';
import 'package:nexera/data/task_repository.dart';
import 'package:nexera/models/reminder.dart';
import 'package:nexera/models/task.dart';

int _failures = 0;
int _checks = 0;

void check(String name, Object? actual, Object? expected) {
  _checks++;
  if (actual.toString() != expected.toString()) {
    _failures++;
    // ignore: avoid_print
    print('FAIL  $name\n      expected: $expected\n      actual:   $actual');
  }
}

void main() {
  // Wednesday 15 Jan 2025, 10:30
  NxDate.clock = () => DateTime(2025, 1, 15, 10, 30);

  // ── dates ────────────────────────────────────────────────────────────
  check('toKey', NxDate.toKey(DateTime(2025, 3, 7)), '2025-03-07');
  check('dayName Wed', NxDate.dayName(DateTime(2025, 1, 15)), 'Wed');
  check('monthYear', NxDate.monthYear(DateTime(2025, 5, 2)), 'May 2025');
  check(
    'monthDayYear',
    NxDate.monthDayYear(DateTime(2026, 7, 26)),
    'Jul 26, 2026',
  );
  check(
    'weekStart(Wed)=Mon',
    NxDate.toKey(NxDate.weekStart(DateTime(2025, 1, 15))),
    '2025-01-13',
  );
  check(
    'weekStart(Sun)=Mon',
    NxDate.toKey(NxDate.weekStart(DateTime(2025, 1, 19))),
    '2025-01-13',
  );
  check(
    'weekStart(Mon)=Mon',
    NxDate.toKey(NxDate.weekStart(DateTime(2025, 1, 13))),
    '2025-01-13',
  );
  check(
    'weekStart crosses month',
    NxDate.toKey(NxDate.weekStart(DateTime(2025, 3, 2))),
    '2025-02-24',
  );
  check(
    'addMonths clamp Mar31-1',
    NxDate.toKey(NxDate.addMonths(DateTime(2025, 3, 31), -1)),
    '2025-02-28',
  );
  check(
    'addMonths leap',
    NxDate.toKey(NxDate.addMonths(DateTime(2024, 3, 31), -1)),
    '2024-02-29',
  );
  check(
    'addMonths year wrap',
    NxDate.toKey(NxDate.addMonths(DateTime(2025, 1, 13), -1)),
    '2024-12-13',
  );
  check(
    'addMonths fwd wrap',
    NxDate.toKey(NxDate.addMonths(DateTime(2024, 12, 31), 2)),
    '2025-02-28',
  );
  check(
    'addDays across month',
    NxDate.toKey(NxDate.addDays(DateTime(2025, 1, 30), 3)),
    '2025-02-02',
  );
  check(
    'sevenDays',
    NxDate.sevenDaysFrom(DateTime(2025, 1, 13)).map(NxDate.toKey).join(','),
    '2025-01-13,2025-01-14,2025-01-15,2025-01-16,2025-01-17,2025-01-18,2025-01-19',
  );
  check(
    'daysBetween same day',
    NxDate.daysBetween(DateTime(2025, 1, 15), DateTime(2025, 1, 15)),
    1,
  );
  check(
    'daysBetween 3 inclusive',
    NxDate.daysBetween(DateTime(2025, 1, 13), DateTime(2025, 1, 15)),
    3,
  );
  check(
    'daysBetween never < 1',
    NxDate.daysBetween(DateTime(2025, 1, 20), DateTime(2025, 1, 15)),
    1,
  );
  check('isToday', NxDate.isToday(DateTime(2025, 1, 15, 23, 59)), true);
  check('isFuture', NxDate.isFuture(DateTime(2025, 1, 16)), true);
  check('hhea', NxDate.hhmm(7, 5), '07:05');

  // ── float32 completion rate vs exact integer maths ───────────────────
  int diffs = 0;
  final List<String> samples = <String>[];
  for (int active = 1; active <= 800; active++) {
    for (int done = 0; done <= active; done++) {
      final int exact = done * 100 ~/ active;
      final int f32 = (toFloat32(toFloat32(done / active) * 100.0)).truncate();
      if (exact != f32) {
        diffs++;
        if (samples.length < 4) {
          samples.add('$done/$active exact=$exact float32=$f32');
        }
      }
    }
  }
  // Informational: the app truncates the float32 result (as the Android app did).
  // ignore: avoid_print
  print(
    'info: float32 vs exact truncation differs in $diffs cases ${samples.isEmpty ? '' : samples}',
  );

  // ── task model / JSON ────────────────────────────────────────────────
  final Task t =
      Task(
          id: 'a',
          name: 'Read',
          icon: '📚',
          startDate: DateTime(2025, 1, 10).millisecondsSinceEpoch,
        )
        ..setCompletedOn('2025-01-10', true)
        ..setCompletedOn('2025-01-11', true)
        ..setCompletedOn('2025-01-12', false)
        ..setCompletedOn('2025-01-15', true);
  check('totalCompleted', t.totalCompleted(), 3);
  check('totalActiveDays', t.totalActiveDays(), 6);
  check('completionRate', t.completionRate().truncate(), 50);
  final Task rt = Task.fromJson(t.toJson());
  check('json roundtrip', rt.toJson().toString(), t.toJson().toString());
  check(
    'json keys',
    (t.toJson().keys.toList()..sort()).join(','),
    'category,completions,icon,id,name,note,reminder,startDate',
  );
  final Task fromGson = Task.fromJson(<String, dynamic>{
    'id': 'z',
    'name': 'x',
    'startDate': 5,
  });
  check(
    'tolerant parse',
    '${fromGson.category}|${fromGson.note}|${fromGson.completions.length}',
    '||0',
  );

  // ── repository ───────────────────────────────────────────────────────
  final MemoryKeyValueStore store = MemoryKeyValueStore();
  final TaskRepository repo = TaskRepository(store);
  check(
    'appFirstOpened = today',
    repo.getAppFirstOpened(),
    DateTime(2025, 1, 15).millisecondsSinceEpoch,
  );
  repo.add(
    Task(id: '', name: 'Run', startDate: NxDate.today().millisecondsSinceEpoch),
  );
  check('add assigns id', repo.getAll().single.id.isNotEmpty, true);
  final String id = repo.getAll().single.id;
  repo.toggleCompletion(id, '2025-01-15');
  check('toggle on', repo.getById(id)!.isCompletedOn('2025-01-15'), true);
  repo.toggleCompletion(id, '2025-01-15');
  check('toggle off', repo.getById(id)!.isCompletedOn('2025-01-15'), false);
  final Task edit = repo.getById(id)!..name = 'Run far';
  repo.update(edit);
  check('update', repo.getById(id)!.name, 'Run far');
  repo.delete(id);
  check('delete', repo.getAll().length, 0);
  check(
    'ids unique',
    <String>{for (int i = 0; i < 500; i++) TaskRepository.newId()}.length,
    500,
  );

  // first-opened is back-dated by pre-existing tasks (migration path)
  final MemoryKeyValueStore s2 = MemoryKeyValueStore();
  final int old = DateTime(2024, 12, 1).millisecondsSinceEpoch;
  s2.setString(
    TaskRepository.keyTasks,
    '[{"id":"1","name":"Old","startDate":$old,"completions":{"2024-12-01":true}}]',
  );
  check(
    'first-opened from old tasks',
    TaskRepository(s2).getAppFirstOpened(),
    old,
  );
  final MemoryKeyValueStore s3 = MemoryKeyValueStore()
    ..setString(TaskRepository.keyTasks, '{not json');
  check('corrupt json tolerated', TaskRepository(s3).getAll().length, 0);

  // ── reminders ────────────────────────────────────────────────────────
  final Reminder ev = Reminder(
    id: 'r1',
    text: 'Gym',
    type: ReminderType.everyday,
    hour: 9,
    minute: 0,
  );
  check(
    'everyday next (already passed today)',
    ev.nextEverydayTrigger(DateTime(2025, 1, 15, 10, 30)),
    DateTime(2025, 1, 16, 9, 0),
  );
  check(
    'everyday next (later today)',
    ev.nextEverydayTrigger(DateTime(2025, 1, 15, 8, 0)),
    DateTime(2025, 1, 15, 9, 0),
  );
  check(
    'everyday exact now rolls to tomorrow',
    ev.nextEverydayTrigger(DateTime(2025, 1, 15, 9, 0)),
    DateTime(2025, 1, 16, 9, 0),
  );
  final Reminder one = Reminder(
    id: 'r2',
    text: 'Call',
    type: ReminderType.oneTime,
    hour: 10,
    minute: 0,
    dateMillis: DateTime(2025, 1, 15).millisecondsSinceEpoch,
  );
  check('oneTime trigger', one.oneTimeTrigger(), DateTime(2025, 1, 15, 10, 0));
  check(
    'not expired at +29m',
    one.isExpired(DateTime(2025, 1, 15, 10, 29)),
    false,
  );
  check('expired at +30m', one.isExpired(DateTime(2025, 1, 15, 10, 30)), true);
  check('everyday never expires', ev.isExpired(DateTime(2030, 1, 1)), false);
  check(
    'reminder json',
    Reminder.fromJson(one.toJson()).toJson().toString(),
    one.toJson().toString(),
  );
  check('type json', ev.toJson()['type'], 'EVERYDAY');
  check(
    'notificationId stable',
    ev.notificationId,
    Reminder(
      id: 'r1',
      text: '',
      type: ReminderType.oneTime,
      hour: 0,
      minute: 0,
    ).notificationId,
  );
  check(
    'notificationId positive 31-bit',
    ev.notificationId >= 0 && ev.notificationId <= 0x7FFFFFFF,
    true,
  );
  final TaskRepository rr = TaskRepository(MemoryKeyValueStore());
  rr.addReminder(ev);
  rr.addReminder(one);
  check(
    'purge removes expired one-time (+30m)',
    rr
        .purgeExpiredReminders(DateTime(2025, 1, 15, 10, 30))
        .map((Reminder r) => r.id)
        .join(),
    'r2',
  );
  check(
    'purge keeps everyday',
    rr.getAllReminders().map((Reminder r) => r.id).join(),
    'r1',
  );

  // ── analytics ────────────────────────────────────────────────────────
  final DateTime appStart = DateTime(2025, 1, 12);
  Task mk(String id, int y, int m, int d, List<String> done) {
    final Task x = Task(
      id: id,
      name: id,
      startDate: DateTime(y, m, d).millisecondsSinceEpoch,
    );
    for (final String k in done) {
      x.setCompletedOn(k, true);
    }
    return x;
  }

  final Task a = mk('A', 2025, 1, 12, <String>[
    '2025-01-12',
    '2025-01-13',
    '2025-01-14',
    '2025-01-15',
  ]);
  final Task b = mk('B', 2025, 1, 12, <String>[
    '2025-01-12',
    '2025-01-14',
    '2025-01-15',
  ]);
  final Task late = mk('C', 2025, 1, 14, <String>['2025-01-14', '2025-01-15']);
  final AnalyticsStats st = AnalyticsStats(<Task>[a, b, late], appStart);
  check('today rate 3/3', st.completionRateToday(), 100);
  check('totalCompletedAll', st.totalCompletedAll(), 9);
  check(
    'trendAll',
    st.trendAll().map((double v) => v.round()).join(','),
    '100,50,100,100',
  );
  check('countsAll', st.countsAll(appStart).join(','), '2.0,1.0,3.0,3.0');
  check(
    'activeTaskCounts',
    st.activeTaskCounts(appStart).join(','),
    '2.0,2.0,3.0,3.0',
  );
  check('bestStreakAll', st.bestStreakAll(), 2);
  check(
    'trendLabels',
    st.trendLabelsAll().join(','),
    'Sun 12,Mon 13,Tue 14,Wed 15',
  );
  check('pieAll', st.pieAll(), '(completed: 9, missed: 1, total: 10)');
  check('single streak A', AnalyticsStats.bestStreakSingle(a), 4);
  check('single streak B', AnalyticsStats.bestStreakSingle(b), 2);
  check(
    'single rates',
    AnalyticsStats.ratesSingle(b, b.startDay).join(','),
    '100.0,0.0,100.0,100.0',
  );
  check(
    'pieSingle',
    AnalyticsStats.pieSingle(b),
    '(completed: 3, missed: 1, total: 4)',
  );
  check(
    'empty today rate',
    AnalyticsStats(<Task>[], appStart).completionRateToday(),
    0,
  );
  check('empty streak', AnalyticsStats(<Task>[], appStart).bestStreakAll(), 0);
  check('flatLine', AnalyticsStats.flatLine(3, 4).join(','), '3.0,3.0,3.0,3.0');

  // ── motivation ───────────────────────────────────────────────────────
  check('motivation 100', motivationFor(100), 'Good Job, Keep Consistent');
  check('motivation 99', motivationFor(99), 'Keep the promise to yourself');
  check('motivation 0', motivationFor(0), 'Start today.');
  check('motivation 9', motivationFor(9), 'Start today.');
  check('motivation 10', motivationFor(10), 'Small Dih Big Dreams');
  check(
    'motivation 50',
    motivationFor(50),
    'The only thing chasing you is regret.',
  );

  // ── MPAndroidChart maths ─────────────────────────────────────────────
  check('roundToNextSignificant 16.67', roundToNextSignificant(100 / 6), 20.0);
  check('roundToNextSignificant 1.5', roundToNextSignificant(1.5), 2.0);
  check(
    'y axis 0..100',
    axisEntries(0, 100).join(','),
    '0.0,20.0,40.0,60.0,80.0,100.0',
  );
  check(
    'x axis 0..9 gran1',
    axisEntries(0, 9, granularityEnabled: true).join(','),
    '0.0,2.0,4.0,6.0,8.0',
  );
  check(
    'x axis 0..29',
    axisEntries(0, 29, granularityEnabled: true).join(','),
    '0.0,5.0,10.0,15.0,20.0,25.0',
  );
  check(
    'x axis 0..37 (sig digit>5)',
    axisEntries(0, 37, granularityEnabled: true).join(','),
    '0.0,10.0,20.0,30.0',
  );
  check(
    'x axis 0..1',
    axisEntries(0, 1, granularityEnabled: true).join(','),
    '0.0,1.0',
  );
  check(
    'x axis range 0 -> none',
    axisEntries(0, 0, granularityEnabled: true).length,
    0,
  );
  final ({double min, double max}) r = autoYRange(0, 100);
  check('autoYRange', '${r.min}..${r.max}', '-10.0..110.0');
  final ({double min, double max}) flat = autoYRange(5, 5);
  check('autoYRange flat', '${flat.min}..${flat.max}', '3.8..6.2');
  final List<CubicSegment> seg = cubicSegments(
    <double>[0, 10, 20],
    <double>[0, 10, 0],
  );
  check('cubic seg count', seg.length, 2);
  check('cubic seg1 c1', '${seg[0].c1x},${seg[0].c1y}', '2.0,2.0');
  check('cubic seg1 c2', '${seg[0].c2x},${seg[0].c2y}', '6.0,10.0');
  final List<DonutSlice> ds = donutSlices(
    <double>[75, 25],
    radius: 62,
    innerRadius: 40.3,
    sliceSpace: 2,
  );
  check('donut 2 slices', ds.length, 2);
  check(
    'donut total sweep < 360 (gaps)',
    ds[0].sweepOuter + ds[1].sweepOuter < 360,
    true,
  );
  check(
    'donut single slice has no gap',
    donutSlices(
      <double>[1, 0],
      radius: 62,
      innerRadius: 40,
      sliceSpace: 2,
    ).first.sweepOuter,
    360.0,
  );
  // animation: slice 2 must start where slice 1 ends at phase 0.5 too (no double scaling)
  final List<DonutSlice> half = donutSlices(
    <double>[50, 50],
    radius: 62,
    innerRadius: 40,
    sliceSpace: 0,
    phase: 0.5,
  );
  check('donut phase start', half[0].startOuter, 270.0);
  check('donut phase slice2 start', half[1].startOuter, 270 + 180 * 0.5);
  check('donut phase sweep', half[0].sweepOuter, 90.0);
  check(
    'donut empty',
    donutSlices(
      <double>[0, 0],
      radius: 62,
      innerRadius: 40,
      sliceSpace: 2,
    ).length,
    0,
  );

  // ignore: avoid_print
  print('\n$_checks checks, $_failures failed');
  if (_failures > 0) throw StateError('$_failures test(s) failed');
}
