import '../core/nx_date.dart';

enum ReminderType { everyday, oneTime }

extension ReminderTypeJson on ReminderType {
  /// Same strings the Android (Gson enum) version stored.
  String get jsonName =>
      this == ReminderType.everyday ? 'EVERYDAY' : 'ONE_TIME';

  static ReminderType parse(String? s) =>
      s == 'ONE_TIME' ? ReminderType.oneTime : ReminderType.everyday;
}

class Reminder {
  Reminder({
    required this.id,
    required this.text,
    required this.type,
    required this.hour,
    required this.minute,
    this.dateMillis = 0,
  });

  final String id;
  final String text;
  final ReminderType type;
  final int hour;
  final int minute;

  /// Start-of-day epoch millis; only used for one-time reminders.
  final int dateMillis;

  bool get isEveryday => type == ReminderType.everyday;
  bool get isOneTime => type == ReminderType.oneTime;

  factory Reminder.fromJson(Map<String, dynamic> json) => Reminder(
    id: (json['id'] as String?) ?? '',
    text: (json['text'] as String?) ?? '',
    type: ReminderTypeJson.parse(json['type'] as String?),
    hour: (json['hour'] as num?)?.toInt() ?? 0,
    minute: (json['minute'] as num?)?.toInt() ?? 0,
    dateMillis: (json['dateMillis'] as num?)?.toInt() ?? 0,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'text': text,
    'type': type.jsonName,
    'hour': hour,
    'minute': minute,
    'dateMillis': dateMillis,
  };

  /// The moment a one-time reminder fires (local time).
  DateTime oneTimeTrigger() {
    final DateTime d = DateTime.fromMillisecondsSinceEpoch(dateMillis);
    return DateTime(d.year, d.month, d.day, hour, minute);
  }

  /// Next time an every-day reminder fires after [now] (local time).
  DateTime nextEverydayTrigger(DateTime now) {
    final DateTime t = DateTime(now.year, now.month, now.day, hour, minute);
    return t.isAfter(now) ? t : NxDate.addDays(t, 1);
  }

  /// One-time reminders are removed 30 minutes after they fired.
  bool isExpired(DateTime now) =>
      isOneTime &&
      !oneTimeTrigger().add(const Duration(minutes: 30)).isAfter(now);

  /// Stable positive 31-bit notification id derived from [id] (FNV-1a).
  int get notificationId {
    int h = 0x811c9dc5;
    for (final int unit in id.codeUnits) {
      h ^= unit;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h & 0x7FFFFFFF;
  }
}
