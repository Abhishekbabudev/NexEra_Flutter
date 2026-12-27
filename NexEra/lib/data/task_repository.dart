import 'dart:async';
import 'dart:convert';

import '../core/nx_date.dart';
import '../models/reminder.dart';
import '../models/task.dart';
import 'key_value_store.dart';

/// Port of `TaskRepository.java` (SharedPreferences + Gson).
class TaskRepository {
  TaskRepository(this._store) {
    _ensureAppFirstOpened();
  }

  static const String keyTasks = 'tasks_list';
  static const String keyReminders = 'reminders_list';
  static const String keyAppFirstOpened = 'app_first_opened';

  final KeyValueStore _store;

  static int _idCounter = 0;

  /// Unique id (replacement for `UUID.randomUUID()`; no extra dependency).
  static String newId() {
    final int micros = DateTime.now().microsecondsSinceEpoch;
    _idCounter = (_idCounter + 1) & 0xFFFF;
    return '${micros.toRadixString(16)}-${_idCounter.toRadixString(16)}';
  }

  void _ensureAppFirstOpened() {
    if (_store.containsKey(keyAppFirstOpened)) return;
    int firstOpened = NxDate.today().millisecondsSinceEpoch;
    for (final Task t in getAll()) {
      if (t.startDate > 0 && t.startDate < firstOpened) {
        firstOpened = t.startDate;
      }
    }
    unawaited(_store.setInt(keyAppFirstOpened, firstOpened));
  }

  /// Epoch millis (start of day) when the app was first opened.
  int getAppFirstOpened() {
    _ensureAppFirstOpened();
    return _store.getInt(keyAppFirstOpened) ??
        NxDate.today().millisecondsSinceEpoch;
  }

  // ── Tasks ──────────────────────────────────────────────────────────────

  List<Task> getAll() {
    final String? json = _store.getString(keyTasks);
    if (json == null) return <Task>[];
    try {
      final Object? decoded = jsonDecode(json);
      if (decoded is! List) return <Task>[];
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map(
            (Map<dynamic, dynamic> m) =>
                Task.fromJson(Map<String, dynamic>.from(m)),
          )
          .toList();
    } on FormatException {
      return <Task>[];
    }
  }

  void saveAll(List<Task> tasks) {
    unawaited(
      _store.setString(
        keyTasks,
        jsonEncode(tasks.map((Task t) => t.toJson()).toList()),
      ),
    );
  }

  Task? getById(String id) {
    for (final Task t in getAll()) {
      if (t.id == id) return t;
    }
    return null;
  }

  void add(Task task) {
    if (task.id.isEmpty) task.id = newId();
    final List<Task> tasks = getAll()..add(task);
    saveAll(tasks);
  }

  void update(Task updated) {
    final List<Task> tasks = getAll();
    for (int i = 0; i < tasks.length; i++) {
      if (tasks[i].id == updated.id) {
        tasks[i] = updated;
        break;
      }
    }
    saveAll(tasks);
  }

  void delete(String id) {
    final List<Task> tasks = getAll()..removeWhere((Task t) => t.id == id);
    saveAll(tasks);
  }

  void toggleCompletion(String taskId, String dateKey) {
    final Task? task = getById(taskId);
    if (task == null) return;
    task.setCompletedOn(dateKey, !task.isCompletedOn(dateKey));
    update(task);
  }

  // ── Reminders ──────────────────────────────────────────────────────────

  List<Reminder> getAllReminders() {
    final String? json = _store.getString(keyReminders);
    if (json == null) return <Reminder>[];
    try {
      final Object? decoded = jsonDecode(json);
      if (decoded is! List) return <Reminder>[];
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map(
            (Map<dynamic, dynamic> m) =>
                Reminder.fromJson(Map<String, dynamic>.from(m)),
          )
          .toList();
    } on FormatException {
      return <Reminder>[];
    }
  }

  void saveAllReminders(List<Reminder> reminders) {
    unawaited(
      _store.setString(
        keyReminders,
        jsonEncode(reminders.map((Reminder r) => r.toJson()).toList()),
      ),
    );
  }

  void addReminder(Reminder reminder) {
    final List<Reminder> list = getAllReminders()..add(reminder);
    saveAllReminders(list);
  }

  Reminder? getReminderById(String id) {
    for (final Reminder r in getAllReminders()) {
      if (r.id == id) return r;
    }
    return null;
  }

  void deleteReminder(String id) {
    final List<Reminder> list = getAllReminders()
      ..removeWhere((Reminder r) => r.id == id);
    saveAllReminders(list);
  }

  /// Removes one-time reminders that fired more than 30 minutes ago (the
  /// Android app did this from an alarm; here it runs whenever the app
  /// loads reminders). Returns the removed reminders.
  List<Reminder> purgeExpiredReminders([DateTime? now]) {
    final DateTime t = now ?? NxDate.now();
    final List<Reminder> all = getAllReminders();
    final List<Reminder> expired = all
        .where((Reminder r) => r.isExpired(t))
        .toList();
    if (expired.isNotEmpty) {
      saveAllReminders(all.where((Reminder r) => !r.isExpired(t)).toList());
    }
    return expired;
  }
}
