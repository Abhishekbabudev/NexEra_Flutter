import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/prefs_store.dart';
import 'data/task_repository.dart';
import 'models/reminder.dart';
import 'services/app_services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AppServices.repo = TaskRepository(await PrefsStore.open());
  await AppServices.notifications.init();

  // Drop one-time reminders that already fired, then re-sync the alarms
  // (replaces the old BootReceiver / auto-delete alarms).
  for (final Reminder expired in AppServices.repo.purgeExpiredReminders()) {
    await AppServices.notifications.cancel(expired);
  }
  unawaited(
    AppServices.notifications.rescheduleAll(AppServices.repo.getAllReminders()),
  );

  runApp(const NexeraApp());
}
