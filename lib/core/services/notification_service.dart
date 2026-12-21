// 2026-12-20: new file. The only place that talks to Android's notification system.
// It does nothing on the web or other platforms, so the FlutLab preview keeps working.
// 2026-12-20: routine reminders get their own channel, and tapping one reports the routine id through onTap.
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../models/reminder.dart';

class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  // 2026-12-20: called with the routine id when a routine notification is tapped. Set it before init().
  void Function(String routineId)? onTap;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'deadlines',
      'Deadlines',
      channelDescription: 'Reminders for task deadlines',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  // 2026-12-20
  static const _routineDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'routines',
      'Routines',
      channelDescription: 'Reminders for your routines',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> init() async {
    if (!_supported) return;
    try {
      await _plugin.initialize(
        const InitializationSettings(
            android: AndroidInitializationSettings('ic_stat_nexora')),
        onDidReceiveNotificationResponse: (r) => _tapped(r.payload), // 2026-12-20: app is open or in the background
      );
      _ready = true;
      // 2026-12-20: the app was closed and this notification started it
      final d = await _plugin.getNotificationAppLaunchDetails();
      if (d?.didNotificationLaunchApp ?? false) _tapped(d!.notificationResponse?.payload);
    } catch (e) {
      debugPrint('Notifications could not start: $e'); // the app still works without them
    }
  }

  void _tapped(String? payload) {
    if (payload != null && payload.isNotEmpty) onTap?.call(payload);
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  // Is the app allowed to show notifications right now?
  Future<bool> allowed() async {
    if (!_ready) return false;
    try {
      return await _android?.areNotificationsEnabled() ?? false;
    } catch (_) {
      return false;
    }
  }

  // Shows Android's "Allow notifications?" question. Returns true if allowed.
  Future<bool> askPermission() async {
    if (!_ready) return false;
    try {
      return await _android?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  // Removes every waiting reminder, then schedules exactly these ones
  Future<void> replaceAll(List<Reminder> reminders) async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      for (final r in reminders) {
        // an exact moment is the same everywhere, so UTC is enough here
        final when = tz.TZDateTime.from(r.at, tz.UTC);
        try {
          await _schedule(r, when, AndroidScheduleMode.exactAllowWhileIdle);
        } catch (_) {
          // exact alarms refused: still remind, maybe a few minutes late
          await _schedule(r, when, AndroidScheduleMode.inexactAllowWhileIdle);
        }
      }
    } catch (e) {
      debugPrint('Could not schedule reminders: $e');
    }
  }

  Future<void> _schedule(Reminder r, tz.TZDateTime when, AndroidScheduleMode mode) =>
      _plugin.zonedSchedule(r.id, r.title, r.body, when,
          r.routineId == null ? _details : _routineDetails, // 2026-12-20
          payload: r.routineId, // 2026-12-20
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime);

  // For the "Send a test" button in Settings
  Future<void> showNow() async {
    if (!_ready) return;
    await _plugin.show(1, 'Nexora', 'Reminders are working.', _details);
  }
}