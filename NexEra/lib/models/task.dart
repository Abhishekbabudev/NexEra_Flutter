import 'dart:typed_data';

import '../core/nx_date.dart';

final Float32List _f32 = Float32List(1);

/// Rounds to 32-bit float precision (the Android code used `float` maths).
double toFloat32(double v) {
  _f32[0] = v;
  return _f32[0];
}

/// A habit/task tracked day by day. JSON keys match the original Android
/// (Gson) schema.
class Task {
  Task({
    required this.id,
    required this.name,
    this.category = '',
    this.icon,
    this.note = '',
    this.reminder,
    required this.startDate,
    Map<String, bool>? completions,
  }) : completions = completions ?? <String, bool>{};

  String id;
  String name;
  String category;
  String? icon;
  String note;
  String? reminder; // "HH:mm" or null
  int startDate; // epoch millis of the day the task was created
  Map<String, bool> completions; // key = "yyyy-MM-dd"

  factory Task.fromJson(Map<String, dynamic> json) {
    final Map<String, bool> map = <String, bool>{};
    final Object? raw = json['completions'];
    if (raw is Map) {
      raw.forEach((Object? k, Object? v) {
        map[k.toString()] = v == true;
      });
    }
    return Task(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      category: (json['category'] as String?) ?? '',
      icon: json['icon'] as String?,
      note: (json['note'] as String?) ?? '',
      reminder: json['reminder'] as String?,
      startDate: (json['startDate'] as num?)?.toInt() ?? 0,
      completions: map,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'category': category,
    'icon': icon,
    'note': note,
    'reminder': reminder,
    'startDate': startDate,
    'completions': completions,
  };

  bool isCompletedOn(String dateKey) => completions[dateKey] == true;

  void setCompletedOn(String dateKey, bool completed) {
    completions[dateKey] = completed;
  }

  /// Total days completed.
  int totalCompleted() => completions.values.where((bool v) => v).length;

  /// Completed days on or after this task started, through [day].
  int completedThrough(DateTime day) => completions.entries.where((entry) {
    if (!entry.value || entry.key.compareTo(NxDate.toKey(day)) > 0) return false;
    return entry.key.compareTo(NxDate.toKey(startDay)) >= 0;
  }).length;

  /// Calendar day the task was created (start of day).
  DateTime get startDay =>
      NxDate.startOfDay(DateTime.fromMillisecondsSinceEpoch(startDate));

  /// Days since the task was created, including today (minimum 1).
  int totalActiveDays() => startDay.isAfter(NxDate.today())
      ? 0
      : NxDate.daysBetween(startDay, NxDate.today());

  /// Completion percentage, 0..100 (float32 maths like the Android code).
  double completionRate() {
    final int active = totalActiveDays();
    if (active == 0) return 0;
    return toFloat32(toFloat32(completedThrough(NxDate.today()) / active) * 100.0);
  }
}
