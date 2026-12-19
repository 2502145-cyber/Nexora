import 'package:flutter/foundation.dart';
import '../core/services/storage_service.dart'; // 2026-12-10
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

  void add(String title, {int target = 0}) { // 2026-11-21: added target
    (_data[_auth.ownerKey] ??= [])
        .add(Task(DateTime.now().microsecondsSinceEpoch.toString(), title, target: target));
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