import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    tz.initializeTimeZones();

    final timezoneInfo = await FlutterTimezone.getLocalTimezone();

    final timezoneName = timezoneInfo.identifier == 'Asia/Calcutta'
        ? 'Asia/Kolkata'
        : timezoneInfo.identifier;

    tz.setLocalLocation(tz.getLocation(timezoneName));

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const settings = InitializationSettings(android: androidSettings);

    await _notifications.initialize(settings: settings);
  }

  static Future<void> requestPermission() async {
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();
  }

  static Future<void> showStepGoalNotification() async {
    const androidDetails = AndroidNotificationDetails(
      'step_goal_channel',
      'Step Goal Reminders',
      channelDescription: 'Notifications about your daily step goal',
      importance: Importance.high,
      priority: Priority.high,
    );

    await _notifications.show(
      id: 1,
      title: 'Fitness Tracker',
      body: 'Keep moving! You are working towards your daily step goal.',
      notificationDetails: const NotificationDetails(android: androidDetails),
    );
  }

  static Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async {
    final now = tz.TZDateTime.now(tz.local);

    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (!scheduledDate.isAfter(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    const androidDetails = AndroidNotificationDetails(
      'daily_step_reminder',
      'Daily Step Reminders',
      channelDescription: 'Your daily fitness goal reminder',
      importance: Importance.max,
      priority: Priority.high,
    );

    await _notifications.zonedSchedule(
      id: 2,
      title: 'Daily Step Goal',
      body: 'Keep moving! Have you reached your daily step goal?',
      scheduledDate: scheduledDate,
      notificationDetails: const NotificationDetails(android: androidDetails),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> cancelDailyReminder() async {
    await _notifications.cancel(id: 2);
  }

  static Future<void> restoreDailyReminder() async {
    final prefs = await SharedPreferences.getInstance();

    final enabled = prefs.getBool('reminder_enabled') ?? false;

    if (!enabled) return;

    final hour = prefs.getInt('reminder_hour') ?? 20;
    final minute = prefs.getInt('reminder_minute') ?? 0;

    await scheduleDailyReminder(hour: hour, minute: minute);
  }
}
