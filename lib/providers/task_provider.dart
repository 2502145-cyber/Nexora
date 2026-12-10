import 'package:flutter/foundation.dart';
import '../models/task.dart';
import 'auth_provider.dart';

class TaskProvider extends ChangeNotifier {
  TaskProvider(this._auth) {
    _auth.addListener(notifyListeners); // 2026-11-21: refresh when the account changes
  }
  final AuthProvider _auth;
  final Map<String, List<Task>> _data = {};

  List<Task> get list => _data[_auth.ownerKey] ?? [];

  // 2026-11-21: finds a task by id (null if deleted or in another account)
  Task? byId(String id) {
    for (final t in list) {
      if (t.id == id) return t;
    }
    return null;
  }

  void add(String title, {int target = 0}) { // 2026-11-21: added target
    (_data[_auth.ownerKey] ??= [])
        .add(Task(DateTime.now().microsecondsSinceEpoch.toString(), title, target: target));
    notifyListeners();
  }

  void toggle(Task t) {
    t.done = !t.done;
    notifyListeners();
  }

  void remove(Task t) {
    _data[_auth.ownerKey]?.remove(t);
    notifyListeners();
  }

  // 2026-11-21: adds one finished Pomodoro; returns true if the task just auto-ticked
  bool recordPomodoro(Task t) {
    t.completed++;
    final ticked = t.target > 0 && t.completed >= t.target && !t.done;
    if (ticked) t.done = true;
    notifyListeners();
    return ticked;
  }

  // 2026-11-21: banner "Undo": reopen the task
  void undoAutoTick(Task t) {
    t.done = false;
    notifyListeners();
  }

  // 2026-11-21: banner "+1 Pomodoro": raise the target by one and reopen the task
  void extend(Task t) {
    t.target++;
    t.done = false;
    notifyListeners();
  }

  // Guest -> User: carry everything over on registration.
  void transfer(String from, String to) {
    final moved = _data.remove(from);
    if (moved != null) (_data[to] ??= []).addAll(moved);
    notifyListeners();
  }

  @override
  void dispose() {
    _auth.removeListener(notifyListeners); // 2026-11-21
    super.dispose();
  }
}