import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../widgets/bottom_nav_bar.dart';
import 'analytics/analytics_screen.dart';
import 'reminders/reminder_screen.dart';
import 'tasks/task_manage_screen.dart';

const String kRemindersRoute = 'reminders';

Route<void> _route(String name, Widget screen) => MaterialPageRoute<void>(
  settings: RouteSettings(name: name),
  builder: (BuildContext context) => screen,
);

/// Bottom-bar navigation, mirroring the Android `startActivity` calls:
/// "Today" returns to the first screen (CLEAR_TOP); the others open on top.
Future<void> navigateFromTab(
  BuildContext context,
  NavTab current,
  NavTab target,
) async {
  if (target == current) return;
  final NavigatorState nav = Navigator.of(context);
  switch (target) {
    case NavTab.today:
      nav.popUntil((Route<dynamic> r) => r.isFirst);
    case NavTab.addTask:
      await nav.push(_route('add_task', const TaskManageScreen()));
    case NavTab.stats:
      await nav.push(_route('stats', const AnalyticsScreen()));
    case NavTab.reminders:
      await nav.push(_route(kRemindersRoute, const ReminderScreen()));
  }
}

/// Opens (or brings to the front) the Reminders screen, e.g. from a tapped
/// notification (`FLAG_ACTIVITY_CLEAR_TOP` in the Android app).
void openRemindersScreen() {
  final NavigatorState? nav = navigatorKey.currentState;
  if (nav == null) return;
  bool found = false;
  nav.popUntil((Route<dynamic> r) {
    if (r.settings.name == kRemindersRoute) {
      found = true;
      return true;
    }
    return r.isFirst;
  });
  if (!found) {
    nav.push(_route(kRemindersRoute, const ReminderScreen()));
  }
}
