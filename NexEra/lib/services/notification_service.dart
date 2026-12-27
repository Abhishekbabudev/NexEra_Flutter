import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../core/nx_date.dart';
import '../models/reminder.dart';

/// Replaces `ReminderScheduler` + `ReminderReceiver` + `BootReceiver`.
///
/// * One-time reminders fire once at their date/time.
/// * Every-day reminders repeat daily at the chosen time.
/// * Android uses `setAlarmClock` when exact alarms are allowed and falls back
///   to `inexactAllowWhileIdle` otherwise. The plugin re-schedules after a
///   reboot / app update by itself (see AndroidManifest receivers).
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String channelId = 'nexera_reminders';
  static const String channelName = 'Nexera Reminders';
  static const String channelDescription = 'Scheduled reminders from Nexera';
  static const String _payload = 'reminders';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool _askedOnLaunch = false;
  bool _exactAlarmPrompted = false;
  String? _androidIcon = 'ic_bell';
  Future<bool>? _notifPermFuture;

  /// Set by the app; called when the user taps a reminder notification.
  VoidCallback? onOpenReminders;

  /// True when the app was cold-started by tapping a reminder notification.
  bool launchedFromNotification = false;

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> init() async {
    if (!_supported) return;
    try {
      tz_data.initializeTimeZones();
      try {
        final TimezoneInfo info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (e) {
        debugPrint('Nexera: could not resolve local time zone, using UTC ($e)');
        tz.setLocalLocation(tz.UTC);
      }

      const DarwinInitializationSettings darwinSettings =
          DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          );
      try {
        await _plugin.initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('ic_bell'),
            iOS: darwinSettings,
          ),
          onDidReceiveNotificationResponse: (NotificationResponse response) {
            onOpenReminders?.call();
          },
        );
        _androidIcon = 'ic_bell';
      } catch (e) {
        debugPrint('Nexera: ic_bell init failed, falling back to launch_background ($e)');
        await _plugin.initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('launch_background'),
            iOS: darwinSettings,
          ),
          onDidReceiveNotificationResponse: (NotificationResponse response) {
            onOpenReminders?.call();
          },
        );
        _androidIcon = 'launch_background';
      }

      if (defaultTargetPlatform == TargetPlatform.android) {
        await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.createNotificationChannel(
              const AndroidNotificationChannel(
                channelId,
                channelName,
                description: channelDescription,
                importance: Importance.high,
              ),
            );
      }

      final NotificationAppLaunchDetails? launch = await _plugin
          .getNotificationAppLaunchDetails();
      launchedFromNotification = launch?.didNotificationLaunchApp ?? false;
      _ready = true;
    } catch (e) {
      debugPrint('Nexera: notification setup failed ($e)');
    }
  }

  /// Requests notification permission once at startup without redirecting to
  /// system settings.
  Future<bool> requestPermissionOnLaunch() async {
    if (_askedOnLaunch) return areNotificationsEnabled();
    _askedOnLaunch = true;
    return requestNotificationPermission();
  }

  /// Checks whether the OS currently allows notifications for this app.
  Future<bool> areNotificationsEnabled() async {
    if (!_ready) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final AndroidFlutterLocalNotificationsPlugin? android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return (await android?.areNotificationsEnabled()) ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final NotificationsEnabledOptions? opts = await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.checkPermissions();
        return opts?.isEnabled ?? false;
      }
    } catch (e) {
      debugPrint('Nexera: notification status check failed ($e)');
    }
    return false;
  }

  /// Opens the system notification settings page for this app on Android.
  Future<bool> openNotificationSettings() async {
    if (!_ready || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      final AndroidFlutterLocalNotificationsPlugin? android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return (await android?.openAppNotificationSettings()) ?? false;
    } catch (e) {
      debugPrint('Nexera: could not open notification settings ($e)');
      return false;
    }
  }

  /// Asks the system to allow notifications (Android 13+ POST_NOTIFICATIONS, iOS).
  Future<bool> requestNotificationPermission() {
    if (!_ready) return Future<bool>.value(false);
    final Future<bool>? inFlight = _notifPermFuture;
    if (inFlight != null) return inFlight;
    final Future<bool> future = _doRequestNotificationPermission();
    _notifPermFuture = future;
    future.whenComplete(() {
      if (identical(_notifPermFuture, future)) {
        _notifPermFuture = null;
      }
    });
    return future;
  }

  Future<bool> _doRequestNotificationPermission() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final AndroidFlutterLocalNotificationsPlugin? android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        if (android == null) return false;
        if (await android.areNotificationsEnabled() == true) {
          return true;
        }
        final bool? granted = await android.requestNotificationsPermission();
        if (granted == true) return true;
        return (await android.areNotificationsEnabled()) ?? false;
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final bool? granted = await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: true, sound: true);
        return granted != false;
      }
    } catch (e) {
      debugPrint('Nexera: notification permission request failed ($e)');
    }
    return false;
  }

  /// Asks for notification permission and (once per session, if needed) exact
  /// alarm access when scheduling a reminder.
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    final bool notificationsAllowed = await requestNotificationPermission();
    if (!notificationsAllowed) return false;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final AndroidFlutterLocalNotificationsPlugin? android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        if (android == null) return false;
        final bool? canSchedule = await android.canScheduleExactNotifications();
        if (canSchedule == false && !_exactAlarmPrompted) {
          _exactAlarmPrompted = true;
          await android.requestExactAlarmsPermission();
        }
      }
    } catch (e) {
      debugPrint('Nexera: exact alarm permission request failed ($e)');
    }
    return true;
  }

  NotificationDetails _details(String text) => NotificationDetails(
    android: AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: _androidIcon,
      autoCancel: true,
      styleInformation: BigTextStyleInformation(text),
    ),
    iOS: const DarwinNotificationDetails(),
  );

  /// Schedules (or re-schedules) one reminder.
  Future<bool> schedule(Reminder reminder) async {
    if (!_ready) return false;
    try {
      AndroidScheduleMode scheduleMode = AndroidScheduleMode.alarmClock;
      if (defaultTargetPlatform == TargetPlatform.android) {
        final AndroidFlutterLocalNotificationsPlugin? android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        if (await android?.canScheduleExactNotifications() == false) {
          scheduleMode = AndroidScheduleMode.inexactAllowWhileIdle;
        }
      }
      final DateTime now = NxDate.now();
      final DateTime trigger = reminder.isEveryday
          ? reminder.nextEverydayTrigger(now)
          : reminder.oneTimeTrigger();
      if (reminder.isOneTime && !trigger.isAfter(now)) return false;

      await _plugin.zonedSchedule(
        id: reminder.notificationId,
        scheduledDate: tz.TZDateTime.from(trigger, tz.local),
        notificationDetails: _details(reminder.text),
        androidScheduleMode: scheduleMode,
        title: '⏰ Reminder',
        body: reminder.text,
        payload: _payload,
        matchDateTimeComponents: reminder.isEveryday
            ? DateTimeComponents.time
            : null,
      );
      return true;
    } catch (e) {
      debugPrint('Nexera: could not schedule reminder ($e)');
      return false;
    }
  }

  Future<void> cancel(Reminder reminder) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: reminder.notificationId);
    } catch (e) {
      debugPrint('Nexera: could not cancel reminder ($e)');
    }
  }

  /// Re-schedules everything (keeps alarms in step with the stored list and
  /// the device's current time zone). Called at start-up.
  Future<void> rescheduleAll(List<Reminder> reminders) async {
    for (final Reminder r in reminders) {
      await schedule(r);
    }
  }
}
