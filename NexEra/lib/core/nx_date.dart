/// Date helpers (port of `DateUtils.java`). Pure Dart, no Flutter imports.
///
/// Day / month names are English, matching the app's hard-coded English UI.
class NxDate {
  NxDate._();

  /// Overridable clock so logic can be tested deterministically.
  static DateTime Function() clock = DateTime.now;

  static DateTime now() => clock();

  static const List<String> _dayNames = <String>[
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun', //
  ];
  static const List<String> _monthNames = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static String _two(int v) => v.toString().padLeft(2, '0');

  /// `yyyy-MM-dd`
  static String toKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

  static String keyFromMillis(int epochMillis) =>
      toKey(DateTime.fromMillisecondsSinceEpoch(epochMillis));

  static String todayKey() => toKey(now());

  /// Short day name, e.g. `Mon`.
  static String dayName(DateTime d) => _dayNames[d.weekday - 1];

  /// e.g. `May 2025`
  static String monthYear(DateTime d) =>
      '${_monthNames[d.month - 1]} ${d.year}';

  /// e.g. `Jul 26, 2026`
  static String monthDayYear(DateTime d) =>
      '${_monthNames[d.month - 1]} ${d.day}, ${d.year}';

  static String hhmm(int hour, int minute) => '${_two(hour)}:${_two(minute)}';

  static DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime today() => startOfDay(now());

  /// Calendar arithmetic (like `Calendar.add(DAY_OF_MONTH, n)`): keeps the
  /// time of day and is not affected by daylight-saving changes.
  static DateTime addDays(DateTime d, int n) => DateTime(
    d.year,
    d.month,
    d.day + n,
    d.hour,
    d.minute,
    d.second,
    d.millisecond,
  );

  /// Like `Calendar.add(MONTH, n)`: the day of month is clamped to the
  /// length of the target month (31 Mar - 1 month = 28/29 Feb).
  static DateTime addMonths(DateTime d, int n) {
    final int total = d.year * 12 + (d.month - 1) + n;
    final int year = total ~/ 12;
    final int month = total % 12 + 1;
    final int lastDay = DateTime(year, month + 1, 0).day;
    final int day = d.day > lastDay ? lastDay : d.day;
    return DateTime(
      year,
      month,
      day,
      d.hour,
      d.minute,
      d.second,
      d.millisecond,
    );
  }

  /// Monday (start of day) of the week containing [ref].
  static DateTime weekStart(DateTime ref) =>
      DateTime(ref.year, ref.month, ref.day - (ref.weekday - DateTime.monday));

  /// Seven consecutive days starting exactly at [ref].
  static List<DateTime> sevenDaysFrom(DateTime ref) {
    final DateTime start = startOfDay(ref);
    return List<DateTime>.generate(7, (int i) => addDays(start, i));
  }

  static bool isToday(DateTime d) => toKey(d) == todayKey();

  static bool isFuture(DateTime d) => startOfDay(d).isAfter(today());

  /// Whole calendar days from [start] to [end] **inclusive** (minimum 1).
  /// Equivalent of `daysBetween` in the Android code, but immune to DST.
  static int daysBetween(DateTime start, DateTime end) {
    final DateTime a = DateTime.utc(start.year, start.month, start.day);
    final DateTime b = DateTime.utc(end.year, end.month, end.day);
    final int diff = b.difference(a).inDays;
    return diff + 1 < 1 ? 1 : diff + 1;
  }
}
