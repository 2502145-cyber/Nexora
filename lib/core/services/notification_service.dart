// 2026-12-20: new file. The only place that talks to Android's notification system.
// It does nothing on the web or other platforms.
// 2026-12-22: tests report WHY a notification failed. Timer-end alerts added.
// 2026-12-30: the look now comes from notification_style.dart.
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../models/reminder.dart';
import 'notification_style.dart';

class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  final _style = NotificationStyle();
  bool _ready = false;
  String? _initError; // why start-up failed, so Settings can show it

  // ids that replaceAll must never cancel
  static const testId = 1;
  static const focusEndId = 2;
  static const routineEndId = 3;
  static const scheduledTestId = 4;
  static const _reserved = {testId, focusEndId, routineEndId, scheduledTestId};

  // called with the routine id when a routine notification is tapped. Set it before init().
  void Function(String routineId)? onTap;

  bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> init() async {
    if (!_supported) return;
    try {
      await _plugin.initialize(
        const InitializationSettings(
            android: AndroidInitializationSettings('ic_stat_nexora')),
        onDidReceiveNotificationResponse: (r) => _tapped(r.payload),
      );
      await _style.prepare(); // 2026-12-30: draw the badges before anything is scheduled
      _ready = true;
      // the app was closed and this notification started it
      final d = await _plugin.getNotificationAppLaunchDetails();
      if (d?.didNotificationLaunchApp ?? false) _tapped(d!.notificationResponse?.payload);
    } catch (e) {
      _initError = '$e';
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

  // cancels every waiting reminder EXCEPT the reserved ones (tests and timer-end alerts)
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
      await _cancelReminders();
      for (final r in reminders) {
        // an exact moment is the same everywhere, so UTC is enough here
        final when = tz.TZDateTime.from(r.at, tz.UTC);
        final details = _style.details(r.kind, r.title, r.body);
        try {
          await _schedule(r.id, r.title, r.body, when, details, r.routineId,
              AndroidScheduleMode.exactAllowWhileIdle);
        } catch (_) {
          // exact alarms refused: still remind, maybe a few minutes late
          await _schedule(r.id, r.title, r.body, when, details, r.routineId,
              AndroidScheduleMode.inexactAllowWhileIdle);
        }
      }
    } catch (e) {
      debugPrint('Could not schedule reminders: $e');
    }
  }

  Future<void> _schedule(int id, String title, String body, tz.TZDateTime when,
          NotificationDetails details, String? payload, AndroidScheduleMode mode) =>
      _plugin.zonedSchedule(id, title, body, when, details,
          payload: payload,
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime);

  // A single alert at a set time (used by the timers and the "in 1 minute" test).
  // Returns null if it worked, or a short reason if it did not.
  Future<String?> scheduleOnce(int id, DateTime at, String title, String body) async {
    if (!_ready) return _notReadyText();
    final when = tz.TZDateTime.from(at, tz.UTC);
    final kind = id == routineEndId
        ? NoticeKind.routine
        : (title.startsWith('Break') ? NoticeKind.breakOver : NoticeKind.focusDone);
    final details = _style.details(kind, title, body);
    try {
      await _schedule(id, title, body, when, details, null,
          AndroidScheduleMode.exactAllowWhileIdle);
      return null;
    } catch (_) {
      try {
        await _schedule(id, title, body, when, details, null,
            AndroidScheduleMode.inexactAllowWhileIdle);
        return null;
      } catch (e) {
        debugPrint('Could not schedule alert: $e');
        return '$e';
      }
    }
  }

  Future<void> cancel(int id) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id);
    } catch (_) {}
  }

  String _notReadyText() => 'Notifications did not start on this phone. ${_initError ?? ''}'.trim();

  // For the "Send a test" button in Settings. Returns null if shown, or the reason it failed.
  Future<String?> showNow() async {
    if (!_ready) return _notReadyText();
    const title = 'Nexora';
    const body = 'Reminders are working.';
    try {
      await _plugin.show(testId, title, body, _style.details(NoticeKind.task, title, body));
      return null;
    } catch (e) {
      debugPrint('Test notification failed: $e');
      return '$e';
    }
  }
}