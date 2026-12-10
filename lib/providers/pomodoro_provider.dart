import 'dart:async';
import 'package:flutter/material.dart'; // 2026-11-21: was foundation.dart; material needed for the banner
import '../core/theme/app_colors.dart'; // 2026-11-21
import '../core/utils/messenger.dart'; // 2026-11-21
import '../models/pomodoro_session.dart';
import '../models/task.dart'; // 2026-11-21
import 'auth_provider.dart';
import 'task_provider.dart'; // 2026-11-21

class PomodoroProvider extends ChangeNotifier {
  PomodoroProvider(this._auth, this._tasks) { // 2026-11-21: added _tasks
    remaining = focusMin * 60;
    _auth.addListener(_onAuthChanged);
  }
  final AuthProvider _auth;
  final TaskProvider _tasks; // 2026-11-21
  final Map<String, List<PomodoroSession>> _data = {};
  int focusMin = 25, breakMin = 5, remaining = 0;
  bool isFocus = true, running = false;
  Timer? _timer;
  String? activeTaskId; // 2026-11-21: the task the timer is working on

  // 2026-11-21: the active task, or null if none selected or it was deleted
  Task? get activeTask => activeTaskId == null ? null : _tasks.byId(activeTaskId!);

  // 2026-11-21: play button on a task; tapping the active task again deselects it
  // 2026-11-22: restored. Selects the task for the timer without starting it; tapping again deselects
void toggleActive(String id) {
  activeTaskId = activeTaskId == id ? null : id;
  notifyListeners();
}

  void _onAuthChanged() {
    _timer?.cancel();
    running = false;
    isFocus = true;
    activeTaskId = null; // 2026-11-21: no carry-over between accounts
    remaining = focusMin * 60;
    notifyListeners();
  }

  int get total => (isFocus ? focusMin : breakMin) * 60;
  double get progress => 1 - remaining / total;
  List<PomodoroSession> get _mine => _data[_auth.ownerKey] ?? [];
  int get totalCount => _mine.length;
  int get todayCount => _count(DateTime.now());

  int _count(DateTime d) => _mine
      .where((s) => s.at.year == d.year && s.at.month == d.month && s.at.day == d.day)
      .length;

  List<int> last7() =>
      List.generate(7, (i) => _count(DateTime.now().subtract(Duration(days: 6 - i))));

  void toggle() => running ? pause() : start();

  void start() {
    running = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      remaining--;
      if (remaining <= 0) _finish();
      notifyListeners();
    });
    notifyListeners();
  }

  void pause() {
    _timer?.cancel();
    running = false;
    notifyListeners();
  }

  void reset() {
    _timer?.cancel();
    running = false;
    remaining = total;
    notifyListeners();
  }

  void _finish() {
    _timer?.cancel();
    running = false;
    if (isFocus) {
      (_data[_auth.ownerKey] ??= [])
          .add(PomodoroSession(DateTime.now(), focusMin, activeTaskId)); // 2026-11-21: stores the task id
      // 2026-11-21: credit the active task and auto-tick it if it hit its target
      final task = activeTask;
      if (task != null && _tasks.recordPomodoro(task)) {
        activeTaskId = null;
        _showDoneBanner(task);
      }
    }
    isFocus = !isFocus;
    remaining = total;
  }

  // 2026-11-21: in-app notification with Undo and +1 Pomodoro
  void _showDoneBanner(Task t) {
    final m = messengerKey.currentState;
    if (m == null) return;
    m.hideCurrentMaterialBanner();
    m.showMaterialBanner(MaterialBanner(
      backgroundColor: AppColors.mint,
      content: Text('"${t.title}" is done: all ${t.target} Pomodoros finished.'),
      actions: [
        TextButton(
          onPressed: () {
            _tasks.undoAutoTick(t);
            activeTaskId = t.id;
            notifyListeners();
            m.hideCurrentMaterialBanner();
          },
          child: const Text('Undo'),
        ),
        TextButton(
          onPressed: () {
            _tasks.extend(t);
            activeTaskId = t.id;
            notifyListeners();
            m.hideCurrentMaterialBanner();
          },
          child: const Text('+1 Pomodoro'),
        ),
      ],
    ));
    Future.delayed(const Duration(seconds: 10), () => m.hideCurrentMaterialBanner());
  }

  void setDurations({int? focus, int? rest}) {
    focusMin = focus ?? focusMin;
    breakMin = rest ?? breakMin;
    _timer?.cancel();
    running = false;
    remaining = total;
    notifyListeners();
  }

  void transfer(String from, String to) {
    final moved = _data.remove(from);
    if (moved != null) (_data[to] ??= []).addAll(moved);
    notifyListeners();
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _timer?.cancel();
    super.dispose();
  }
  // 2026-11-22: play button on a task: select it and start, pause or resume the timer
void playTask(String id) {
  final task = _tasks.byId(id);
  if (task == null) return;
  if (activeTaskId == id && running && isFocus) {
    pause(); // tapping the running task again pauses it
    return;
  }
  final switching = activeTaskId != id && running && isFocus;
  activeTaskId = id;
  if (!isFocus) {
    // during a break: skip it and go straight to focus
    _timer?.cancel();
    running = false;
    isFocus = true;
    remaining = total;
  }
  if (!running) {
    start();
  } else {
    notifyListeners();
  }
  if (switching) {
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Now working on "${task.title}"')));
  }
}

// 2026-11-22: the x on the "Working on" chip
void clearActive() {
  activeTaskId = null;
  notifyListeners();
}
// 2026-11-22: skip a break and go straight to focus (focus sessions can't be skipped)
void skip() {
  if (isFocus) return;
  final wasRunning = running;
  _timer?.cancel();
  running = false;
  isFocus = true;
  remaining = total;
  if (wasRunning) {
    start();
  } else {
    notifyListeners();
  }
}
}
