// 2026-12-20: new file. Keeps the phone's reminders in step with your deadlines and routines.
// 2026-12-22: sendTest returns the reason when it fails, and there is a "test in 1 minute".
// 2026-12-30: new wording with variations. A renamed task now updates its reminder.
import 'package:flutter/foundation.dart';
import '../core/services/notification_service.dart';
import '../core/services/storage_service.dart';
import '../core/utils/due_format.dart';
import '../models/reminder.dart';
import 'auth_provider.dart';
import 'routine_provider.dart';
import 'task_provider.dart';

class ReminderProvider extends ChangeNotifier {
  ReminderProvider(this._auth, this._tasks, this._routines, this._storage, this._service) {
    enabled = _storage.loadRemindOn();
    leadMin = _storage.loadRemindLead();
    _auth.addListener(_changed);
    _tasks.addListener(_changed);
    _routines.addListener(_changed);
    _init = _service.init().then((_) async {
      blocked = enabled && !await _service.allowed() && _storage.loadRemindAsked();
      notifyListeners();
    });
    _changed();
  }

  final AuthProvider _auth;
  final TaskProvider _tasks;
  final RoutineProvider _routines;
  final StorageService _storage;
  final NotificationService _service;

  static const dayOnlyHour = 8; // day-only deadlines remind at 8:00 AM
  static const _maxPlanned = 200; // Android allows about 500 waiting alarms, so we stay well under

  // the wording takes turns, so reminders don't all read the same
  static const _soonLines = ['Time to wrap it up.', 'A good moment to begin.', 'One thing at a time.'];
  static const _dayLines = ['Pick a time that suits you.', 'A small start counts.', 'Fit it in when you can.'];
  static const _routineLines = ['Your blocks are ready', 'Time to begin', 'One block at a time'];

  bool enabled = true; // the Settings switch
  int leadMin = 10; // minutes before a timed deadline (0 = at the time)
  bool blocked = false; // true when Android is refusing notifications for this app

  late final Future<void> _init;
  Future<void> _queue = Future.value(); // runs one update at a time, so they never overlap
  String _last = ''; // what was scheduled last time, to skip pointless updates

  void _changed() => _queue = _queue.then((_) => _sync());

  // Guests have no deadlines or routines, so they get no reminders
  List<Reminder> _plan() {
    if (!enabled) return [];
    final now = DateTime.now();
    final out = <Reminder>[];
    if (_auth.canUseDeadlines) {
      for (final t in _tasks.list) {
        final due = t.due;
        if (t.done || due == null) continue;
                var at = t.hasTime
            ? due.subtract(Duration(minutes: leadMin))
            : DateTime(due.year, due.month, due.day, dayOnlyHour);
        // 2026-12-31: too late for the early reminder, so remind at the deadline itself
        final tooLate = t.hasTime && !at.isAfter(now);
        if (tooLate) at = due;
        if (!at.isAfter(now)) continue; // already passed
        final pick = t.id.hashCode % 3;
        final String body;
        if (!t.hasTime) {
          body = 'Due today. ${_dayLines[pick]}';
        } else if (tooLate || leadMin == 0) {
          body = 'Due now · ${timeLabel(due)}';
        } else {
          body = 'Due in ${leadText(leadMin)} · ${timeLabel(due)}. ${_soonLines[pick]}';
        }
        out.add(Reminder(
          id: t.id.hashCode & 0x7fffffff,
          at: at,
          title: t.title,
          body: body,
          kind: NoticeKind.task,
        ));
      }
    }
    // one reminder for every time a scheduled routine comes up in the next 4 weeks
    if (_auth.canUseRoutines) {
      for (final r in _routines.list) {
        final s = r.schedule;
        if (s == null) continue;
        for (final at in s.upcoming(now)) {
          out.add(Reminder(
            id: Object.hash(r.id, at.year, at.month, at.day) & 0x7fffffff,
            at: at,
            title: r.name,
            body: '${_routineLines[at.day % 3]} · ${r.timeText}. Tap to open.',
            kind: NoticeKind.routine,
            routineId: r.id,
          ));
        }
      }
    }
    out.sort((a, b) => a.at.compareTo(b.at)); // the soonest ones win if there are too many
    return out.length > _maxPlanned ? out.sublist(0, _maxPlanned) : out;
  }

  // 5 -> "5 min", 60 -> "1 hour", 90 -> "1 h 30 min"
  static String leadText(int m) {
    if (m < 60) return '$m min';
    final h = m ~/ 60, r = m % 60;
    if (r == 0) return h == 1 ? '1 hour' : '$h hours';
    return '$h h $r min';
  }

  Future<void> _sync() async {
    await _init;
    final plan = _plan();
    final key = plan
        .map((r) => '${r.id}@${r.at.millisecondsSinceEpoch}:${r.title}:${r.body}')
        .join(',');
    if (key == _last) return;
    _last = key;
    // the first time something needs a reminder, ask Android once
    if (plan.isNotEmpty && !_storage.loadRemindAsked()) {
      await _storage.saveRemindAsked(true);
      await _service.askPermission();
    }
    await _service.replaceAll(plan);
    final nowBlocked = plan.isNotEmpty && !await _service.allowed();
    if (nowBlocked != blocked) {
      blocked = nowBlocked;
      notifyListeners();
    }
  }

  // The Settings switch
  Future<void> setEnabled(bool v) async {
    enabled = v;
    notifyListeners();
    await _storage.saveRemindOn(v);
    if (v) {
      await _init;
      await _storage.saveRemindAsked(true);
      blocked = !await _service.askPermission();
      notifyListeners();
    } else {
      blocked = false;
    }
    _last = ''; // force an update
    _changed();
  }

  // The Settings slider (minutes before)
  Future<void> setLead(int minutes) async {
    leadMin = minutes;
    notifyListeners();
    await _storage.saveRemindLead(minutes);
    _changed();
  }

  // returns null if the notification was sent, or the reason it was not
  Future<String?> sendTest() async {
    await _init;
    if (!await _service.allowed()) await _service.askPermission();
    if (!await _service.allowed()) {
      return 'Android is blocking notifications for Nexora. Turn them on in the phone\'s settings.';
    }
    return _service.showNow();
  }

  // schedules a test for 1 minute from now, so you can close the app and check it still arrives
  Future<String?> sendTestInOneMinute() async {
    await _init;
    if (!await _service.allowed()) await _service.askPermission();
    if (!await _service.allowed()) {
      return 'Android is blocking notifications for Nexora. Turn them on in the phone\'s settings.';
    }
    return _service.scheduleOnce(NotificationService.scheduledTestId,
        DateTime.now().add(const Duration(minutes: 1)), 'Nexora', 'The 1-minute test worked.');
  }

  @override
  void dispose() {
    _auth.removeListener(_changed);
    _tasks.removeListener(_changed);
    _routines.removeListener(_changed);
    super.dispose();
  }
}