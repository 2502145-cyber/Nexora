// 2026-12-20: new file. The only place that talks to Android's notification system.
// It does nothing on the web or other platforms, so the FlutLab preview keeps working.
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../models/reminder.dart';

class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'deadlines',
      'Deadlines',
      channelDescription: 'Reminders for task deadlines',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> init() async {
    if (!_supported) return;
    try {
      await _plugin.initialize(const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher')));
      _ready = true;
    } catch (e) {
      debugPrint('Notifications could not start: $e'); // the app still works without them
    }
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
      _plugin.zonedSchedule(r.id, r.title, r.body, when, _details,
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime);

  // For the "Send a test" button in Settings
  Future<void> showNow() async {
    if (!_ready) return;
    await _plugin.show(1, 'Nexora', 'Reminders are working.', _details);
  }
}