// 2026-12-20: new file. The only place that talks to Android's notification system.
// It does nothing on the web or other platforms, so the FlutLab preview keeps working.
// 2026-12-20: routine reminders get their own channel, and tapping one reports the routine id through onTap.
// 2026-12-22: the test buttons now report WHY a notification failed. Timer-end alerts added.
// replaceAll no longer wipes the timer-end alerts.
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../models/reminder.dart';

class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  String? _initError; // 2026-12-22: why start-up failed, so Settings can show it

  // 2026-12-22: ids that replaceAll must never cancel
  static const testId = 1;
  static const focusEndId = 2;
  static const routineEndId = 3;
  static const scheduledTestId = 4;
  static const _reserved = {testId, focusEndId, routineEndId, scheduledTestId};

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

  // 2026-12-22: "your Pomodoro or routine block ended" while the app is in the background
  static const _timerDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'timers',
      'Timers',
      channelDescription: 'Tells you when a Pomodoro or a routine block ends',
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
      _initError = '$e'; // 2026-12-22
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

  // 2026-12-22: cancels every waiting reminder EXCEPT the reserved ones (tests and timer-end alerts)
  Future<void> _cancelReminders() async {
    final waiting = await _plugin.pendingNotificationRequests();
    for (final p in waiting) {
      if (!_reserved.contains(p.id)) await _plugin.cancel(p.id);
    }
  }

  // Removes every waiting reminder, then schedules exactly these ones
  Future<void> replaceAll(List<Reminder> reminders) async {
    if (!_ready) return;
    try {
      await _cancelReminders(); // 2026-12-22: was cancelAll(), which also killed the timer-end alerts
      for (final r in reminders) {
        // an exact moment is the same everywhere, so UTC is enough here
        final when = tz.TZDateTime.from(r.at, tz.UTC);
        try {
          await _schedule(r.id, r.title, r.body, when,
              r.routineId == null ? _details : _routineDetails, r.routineId,
              AndroidScheduleMode.exactAllowWhileIdle);
        } catch (_) {
          // exact alarms refused: still remind, maybe a few minutes late
          await _schedule(r.id, r.title, r.body, when,
              r.routineId == null ? _details : _routineDetails, r.routineId,
              AndroidScheduleMode.inexactAllowWhileIdle);
        }
      }
    } catch (e) {
      debugPrint('Could not schedule reminders: $e');
    }
  }

  // 2026-12-22: one shared scheduling call (was two copies)
  Future<void> _schedule(int id, String title, String body, tz.TZDateTime when,
          NotificationDetails details, String? payload, AndroidScheduleMode mode) =>
      _plugin.zonedSchedule(id, title, body, when, details,
          payload: payload,
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime);

  // 2026-12-22: a single alert at a set time (used by the timers and the "in 1 minute" test).
  // Returns null if it worked, or a short reason if it did not.
  Future<String?> scheduleOnce(int id, DateTime at, String title, String body) async {
    if (!_ready) return _notReadyText();
    final when = tz.TZDateTime.from(at, tz.UTC);
    try {
      await _schedule(id, title, body, when, _timerDetails, null,
          AndroidScheduleMode.exactAllowWhileIdle);
      return null;
    } catch (_) {
      try {
        await _schedule(id, title, body, when, _timerDetails, null,
            AndroidScheduleMode.inexactAllowWhileIdle);
        return null;
      } catch (e) {
        debugPrint('Could not schedule alert: $e');
        return '$e';
      }
    }
  }

  // 2026-12-22
  Future<void> cancel(int id) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id);
    } catch (_) {}
  }

  String _notReadyText() => 'Notifications did not start on this phone. ${_initError ?? ''}'.trim();

  // For the "Send a test" button in Settings.
  // 2026-12-22: returns null if shown, or the reason it failed (so the app can tell you).
  Future<String?> showNow() async {
    if (!_ready) return _notReadyText();
    try {
      await _plugin.show(testId, 'Nexora', 'Reminders are working.', _timerDetails);
      return null;
    } catch (e) {
      debugPrint('Test notification failed: $e');
      return '$e';
    }
  }
}