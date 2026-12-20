// 2026-12-20: new file. Keeps the phone's reminders in step with your deadlines.
// Whenever a task or the account changes, it works out what should be scheduled and updates the phone.
import 'package:flutter/foundation.dart';
import '../core/services/notification_service.dart';
import '../core/services/storage_service.dart';
import '../models/reminder.dart';
import 'auth_provider.dart';
import 'task_provider.dart';

class ReminderProvider extends ChangeNotifier {
  ReminderProvider(this._auth, this._tasks, this._storage, this._service) {
    enabled = _storage.loadRemindOn();
    leadMin = _storage.loadRemindLead();
    _auth.addListener(_changed);
    _tasks.addListener(_changed);
    _init = _service.init().then((_) async {
      blocked = enabled && !await _service.allowed() && _storage.loadRemindAsked();
      notifyListeners();
    });
    _changed();
  }

  final AuthProvider _auth;
  final TaskProvider _tasks;
  final StorageService _storage;
  final NotificationService _service;

  static const dayOnlyHour = 8; // day-only deadlines remind at 8:00 AM

  bool enabled = true; // the Settings switch
  int leadMin = 10; // minutes before a timed deadline (0 = at the time)
  bool blocked = false; // true when Android is refusing notifications for this app

  late final Future<void> _init;
  Future<void> _queue = Future.value(); // runs one update at a time, so they never overlap
  String _last = ''; // what was scheduled last time, to skip pointless updates

  void _changed() => _queue = _queue.then((_) => _sync());

  // Guests have no deadlines, so they get no reminders
  List<Reminder> _plan() {
    if (!enabled || !_auth.canUseDeadlines) return [];
    final now = DateTime.now();
    final out = <Reminder>[];
    for (final t in _tasks.list) {
      final due = t.due;
      if (t.done || due == null) continue;
      final at = t.hasTime
          ? due.subtract(Duration(minutes: leadMin))
          : DateTime(due.year, due.month, due.day, dayOnlyHour);
      if (!at.isAfter(now)) continue; // already passed
      out.add(Reminder(
        id: t.id.hashCode & 0x7fffffff,
        at: at,
        title: !t.hasTime ? 'Due today' : (leadMin == 0 ? 'Due now' : 'Due in ${leadText(leadMin)}'),
        body: t.title,
      ));
    }
    return out;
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
    final key = plan.map((r) => '${r.id}@${r.at.millisecondsSinceEpoch}:${r.title}').join(',');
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

  Future<void> sendTest() async {
    await _init;
    if (!await _service.allowed()) await _service.askPermission();
    await _service.showNow();
  }

  @override
  void dispose() {
    _auth.removeListener(_changed);
    _tasks.removeListener(_changed);
    super.dispose();
  }
}