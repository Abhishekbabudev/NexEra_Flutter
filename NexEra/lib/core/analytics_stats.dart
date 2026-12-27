import '../models/task.dart';
import 'nx_date.dart';

/// Pure port of the number crunching in `AnalyticsActivity.java`.
class AnalyticsStats {
  AnalyticsStats(this.tasks, this.appFirstOpened);

  final List<Task> tasks;

  /// Start of the day the app was first opened.
  final DateTime appFirstOpened;

  // ── helpers ────────────────────────────────────────────────────────────

  static bool isTaskActiveOn(Task task, DateTime day) =>
      !NxDate.startOfDay(day).isBefore(task.startDay);

  static int daysBetween(DateTime start, DateTime end) =>
      NxDate.daysBetween(start, end);

  static String axisLabel(DateTime day) => '${NxDate.dayName(day)} ${day.day}';

  static List<double> flatLine(double value, int len) =>
      List<double>.filled(len < 1 ? 1 : len, value);

  // ── all tasks ──────────────────────────────────────────────────────────

  /// % of tasks completed today (truncated).
  int completionRateToday() {
    final DateTime todayDay = NxDate.today();
    final List<Task> active = tasks.where((Task t) => isTaskActiveOn(t, todayDay)).toList();
    if (active.isEmpty) return 0;
    final String today = NxDate.todayKey();
    final int done = active.where((Task t) => t.isCompletedOn(today)).length;
    return done * 100 ~/ active.length;
  }

  int totalCompletedAll() => tasks.fold<int>(
    0,
    (int sum, Task task) => sum + task.completedThrough(NxDate.today()),
  );

  List<double> ratesAll(DateTime start) {
    final int days = daysBetween(start, NxDate.today());
    final List<double> r = <double>[];
    DateTime day = start;
    for (int i = 0; i < days; i++) {
      final String key = NxDate.toKey(day);
      int done = 0, active = 0;
      for (final Task t in tasks) {
        if (isTaskActiveOn(t, day)) {
          active++;
          if (t.isCompletedOn(key)) done++;
        }
      }
      r.add(active == 0 ? 0.0 : done * 100.0 / active);
      day = NxDate.addDays(day, 1);
    }
    return r;
  }

  List<double> countsAll(DateTime start) {
    final int days = daysBetween(start, NxDate.today());
    final List<double> r = <double>[];
    DateTime day = start;
    for (int i = 0; i < days; i++) {
      final String key = NxDate.toKey(day);
      int done = 0;
      for (final Task t in tasks) {
        if (isTaskActiveOn(t, day) && t.isCompletedOn(key)) done++;
      }
      r.add(done.toDouble());
      day = NxDate.addDays(day, 1);
    }
    return r;
  }

  List<double> activeTaskCounts(DateTime start) {
    final int days = daysBetween(start, NxDate.today());
    final List<double> r = <double>[];
    DateTime day = start;
    for (int i = 0; i < days; i++) {
      int active = 0;
      for (final Task t in tasks) {
        if (isTaskActiveOn(t, day)) active++;
      }
      r.add(active.toDouble());
      day = NxDate.addDays(day, 1);
    }
    return r;
  }

  int bestStreakAll() {
    if (tasks.isEmpty) return 0;
    int best = 0, cur = 0;
    DateTime day = appFirstOpened;
    final int days = daysBetween(day, NxDate.today());
    for (int i = 0; i < days; i++) {
      final String key = NxDate.toKey(day);
      bool hasActive = false;
      bool allDone = true;
      for (final Task t in tasks) {
        if (isTaskActiveOn(t, day)) {
          hasActive = true;
          if (!t.isCompletedOn(key)) {
            allDone = false;
            break;
          }
        }
      }
      allDone = hasActive && allDone;
      if (allDone) {
        cur++;
        if (cur > best) best = cur;
      } else {
        cur = 0;
      }
      day = NxDate.addDays(day, 1);
    }
    return best;
  }

  /// Completion % per day since the app was first opened.
  List<double> trendAll() => ratesAll(appFirstOpened);

  List<String> trendLabelsAll() => _labels(appFirstOpened);

  /// (completed, missed, total) over every task's active days.
  ({int completed, int missed, int total}) pieAll() {
    int totalDays = 0, completed = 0;
    for (final Task t in tasks) {
      totalDays += t.startDay.isAfter(NxDate.today()) ? 0 : daysBetween(t.startDay, NxDate.today());
      completed += t.completedThrough(NxDate.today());
    }
    return (
      completed: completed,
      missed: totalDays - completed < 0 ? 0 : totalDays - completed,
      total: totalDays,
    );
  }

  // ── single task ────────────────────────────────────────────────────────

  static List<double> ratesSingle(Task task, DateTime start) {
    final int days = daysBetween(start, NxDate.today());
    final List<double> r = <double>[];
    DateTime day = start;
    for (int i = 0; i < days; i++) {
      r.add(task.isCompletedOn(NxDate.toKey(day)) ? 100.0 : 0.0);
      day = NxDate.addDays(day, 1);
    }
    return r;
  }

  static List<double> countsSingle(Task task, DateTime start) {
    final int days = daysBetween(start, NxDate.today());
    final List<double> r = <double>[];
    DateTime day = start;
    for (int i = 0; i < days; i++) {
      r.add(task.isCompletedOn(NxDate.toKey(day)) ? 1.0 : 0.0);
      day = NxDate.addDays(day, 1);
    }
    return r;
  }

  static int bestStreakSingle(Task task) {
    int best = 0, cur = 0;
    DateTime day = task.startDay;
    final int days = daysBetween(day, NxDate.today());
    for (int i = 0; i < days; i++) {
      if (task.isCompletedOn(NxDate.toKey(day))) {
        cur++;
        if (cur > best) best = cur;
      } else {
        cur = 0;
      }
      day = NxDate.addDays(day, 1);
    }
    return best;
  }

  static List<String> trendLabelsSingle(Task task) =>
      _labelsFrom(task.startDay);

  static ({int completed, int missed, int total}) pieSingle(Task task) {
    final int active = task.totalActiveDays();
    final int completed = task.completedThrough(NxDate.today());
    return (
      completed: completed,
      missed: active - completed < 0 ? 0 : active - completed,
      total: active,
    );
  }

  List<String> _labels(DateTime start) => _labelsFrom(start);

  static List<String> _labelsFrom(DateTime start) {
    final int days = daysBetween(start, NxDate.today());
    final List<String> labels = <String>[];
    DateTime day = start;
    for (int i = 0; i < days; i++) {
      labels.add(axisLabel(day));
      day = NxDate.addDays(day, 1);
    }
    return labels;
  }
}
