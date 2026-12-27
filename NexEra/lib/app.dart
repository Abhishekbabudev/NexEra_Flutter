import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'screens/main/main_screen.dart';
import 'screens/navigation.dart';
import 'services/app_services.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class NexeraApp extends StatefulWidget {
  const NexeraApp({super.key});

  @override
  State<NexeraApp> createState() => _NexeraAppState();
}

class _NexeraAppState extends State<NexeraApp> {
  @override
  void initState() {
    super.initState();
    // Tapping a reminder notification opens the Reminders screen.
    AppServices.notifications.onOpenReminders = openRemindersScreen;
    if (AppServices.notifications.launchedFromNotification) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => openRemindersScreen(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nexera',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: AppTheme.light(),
      builder: (BuildContext context, Widget? child) =>
          AnnotatedRegion<SystemUiOverlayStyle>(
            value: AppTheme.systemOverlay,
            child: child ?? const SizedBox.shrink(),
          ),
      home: const MainScreen(),
    );
  }
}
