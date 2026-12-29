import 'package:flutter/foundation.dart';
import '../core/services/storage_service.dart'; // 2026-12-10
import '../core/utils/due_format.dart'; // 2026-12-19
import '../models/task.dart';
import 'auth_provider.dart';

class TaskProvider extends ChangeNotifier {
  // 2026-12-10: now gets storage and loads saved tasks
  TaskProvider(this._auth, this._storage) {
    _data.addAll(_storage.loadTasks());
    _auth.addListener(notifyListeners); // 2026-11-21: refresh when the account changes
  }
  final AuthProvider _auth;
  final StorageService _storage; // 2026-12-10
  final Map<String, List<Task>> _data = {};

  List<Task> get list => _data[_auth.ownerKey] ?? [];

  // 2026-11-21: finds a task by id (null if deleted or in another account)
  Task? byId(String id) {
    for (final t in list) {
      if (t.id == id) return t;
    }
    return null;
  }

  // 2026-12-10: every change is saved first, then the screens are updated
  void _changed() {
    _storage.saveTasks(_data);
    notifyListeners();
  }

  // 2026-12-23: puts a task among the others of its day: after every task of that day that is not later
  // than it (day-only tasks first, then by time). A task with no date goes to the end.
  // You can drag tasks into any order afterwards, and that order is kept.
  void _place(Task t) {
    final mine = _data[_auth.ownerKey];
    if (mine == null) return;
    mine.remove(t);
    final due = t.due;
    var at = mine.length;
    if (due != null) {
      var last = -1; // the last task of that day that is not later than this one
      var first = -1; // the first task of that day
      for (var i = 0; i < mine.length; i++) {
        final o = mine[i].due;
        if (o == null || !sameDay(o, due)) continue;
        if (first == -1) first = i;
        if (o.compareTo(due) <= 0) last = i;
      }
      if (last != -1) {
        at = last + 1;
      } else if (first != -1) {
        at = first;
      }
    }
    mine.insert(at, t);
  }

  // 2026-12-19: added due and hasTime (a task with no due date has no deadline)
  void add(String title, {int target = 0, DateTime? due, bool hasTime = false}) {
    final t = Task(DateTime.now().microsecondsSinceEpoch.toString(), title,
        target: target, due: due, hasTime: due != null && hasTime);
    (_data[_auth.ownerKey] ??= []).add(t);
    _place(t); // 2026-12-23
    _changed();
  }

  // 2026-12-23: the edit sheet. Changes the title and Pomodoro target, and the deadline too if setDeadline is true
  // (Guests have no deadlines, so for them it stays false).
  void update(Task t,
      {required String title,
      required int target,
      bool setDeadline = false,
      DateTime? due,
      bool hasTime = false}) {
    t.title = title;
    t.target = target;
    if (setDeadline) {
      t.due = due;
      t.hasTime = due != null && hasTime;
      _place(t);
    }
    _changed();
  }

  // 2026-12-23: a drag in the list. `group` is the tasks as shown on screen, oldIndex/newIndex are places in it.
  // The tasks swap places only with each other, so every other group stays exactly where it is.
  void reorder(List<Task> group, int oldIndex, int newIndex) {
    final mine = _data[_auth.ownerKey];
    if (mine == null || oldIndex == newIndex) return;
    final slots = [for (final t in group) mine.indexOf(t)]..sort();
    if (slots.contains(-1)) return;
    final moved = List<Task>.of(group);
    moved.insert(newIndex, moved.removeAt(oldIndex));
    for (var i = 0; i < slots.length; i++) {
      mine[slots[i]] = moved[i];
    }
    _changed();
  }

  // 2026-12-19: sets, changes or clears (due = null) a task's deadline
  void setDue(Task t, DateTime? due, bool hasTime) {
    t.due = due;
    t.hasTime = due != null && hasTime;
    _place(t); // 2026-12-23
    _changed();
  }

  // 2026-12-19: moves tasks to today, keeping the time of day if they had one
  void moveToToday(Iterable<Task> tasks) {
    final today = dateOnly(DateTime.now());
    for (final t in tasks) {
      final d = t.due;
      if (d == null) continue;
      t.due = t.hasTime
          ? DateTime(today.year, today.month, today.day, d.hour, d.minute)
          : today;
      _place(t); // 2026-12-23
    }
    _changed();
  }

    // 2026-12-28: puts a task on the Day Plan at this time (null takes it off)
  void setStart(Task t, DateTime? start) {
    t.start = start;
    _changed();
  }
  void toggle(Task t) {
    t.done = !t.done;
    _changed();
  }

  void remove(Task t) {
    _data[_auth.ownerKey]?.remove(t);
    _changed();
  }

  // 2026-12-14: Undo after a swipe delete. Puts the task back at its old position.
  void restore(Task t, int index) {
    final mine = (_data[_auth.ownerKey] ??= []);
    var at = index < 0 ? 0 : index;
    if (at > mine.length) at = mine.length; // the list may have changed since the delete
    mine.insert(at, t);
    _changed();
  }

  // 2026-11-21: adds one finished Pomodoro; returns true if the task just auto-ticked
  bool recordPomodoro(Task t) {
    t.completed++;
    final ticked = t.target > 0 && t.completed >= t.target && !t.done;
    if (ticked) t.done = true;
    _changed();
    return ticked;
  }

  // 2026-11-21: banner "Undo": reopen the task
  void undoAutoTick(Task t) {
    t.done = false;
    _changed();
  }

  // 2026-11-21: banner "+1 Pomodoro": raise the target by one and reopen the task
  void extend(Task t) {
    t.target++;
    t.done = false;
    _changed();
  }

  // Guest -> User: carry everything over on registration.
  void transfer(String from, String to) {
    final moved = _data.remove(from);
    if (moved != null) (_data[to] ??= []).addAll(moved);
    _changed();
  }

  @override
  void dispose() {
    _auth.removeListener(notifyListeners); // 2026-11-21
    super.dispose();
  }
}