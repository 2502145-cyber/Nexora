import 'dart:async';
import 'package:flutter/material.dart'; // 2026-11-21: was foundation.dart; material needed for the banner
import '../core/services/storage_service.dart'; // 2026-12-10
import '../core/theme/app_colors.dart'; // 2026-11-21
import '../core/utils/messenger.dart'; // 2026-11-21
import '../models/pomodoro_session.dart';
import '../models/task.dart'; // 2026-11-21
import 'auth_provider.dart';
import 'task_provider.dart'; // 2026-11-21

class PomodoroProvider extends ChangeNotifier {
  // 2026-12-10: now gets storage and loads saved history and timer lengths
  PomodoroProvider(this._auth, this._tasks, this._storage) {
    _data.addAll(_storage.loadHistory());
    _loadDurations();
    _auth.addListener(_onAuthChanged);
  }
  final AuthProvider _auth;
  final TaskProvider _tasks; // 2026-11-21
  final StorageService _storage; // 2026-12-10
  final Map<String, List<PomodoroSession>> _data = {};
  int focusMin = 25, breakMin = 5, remaining = 0;
  bool isFocus = true, running = false;
  Timer? _timer;
  String? activeTaskId; // 2026-11-21: the task the timer is working on
  bool Function()? routineIsBusy; // 2026-12-20: set in main.dart. True while a routine is running.

  // 2026-11-21: the active task, or null if none selected or it was deleted
  Task? get activeTask => activeTaskId == null ? null : _tasks.byId(activeTaskId!);

  // 2026-11-22: Selects the task for the timer without starting it; tapping again deselects
  void toggleActive(String id) {
    activeTaskId = activeTaskId == id ? null : id;
    notifyListeners();
  }

  // 2026-11-22: the x on the "Working on" chip
  void clearActive() {
    activeTaskId = null;
    notifyListeners();
  }

  // 2026-12-10: this account's timer lengths (25 and 5 if none saved)
  void _loadDurations() {
    final saved = _storage.loadDurations(_auth.ownerKey);
    focusMin = saved?.focus ?? 25;
    breakMin = saved?.rest ?? 5;
    remaining = total;
  }

  void _onAuthChanged() {
    _timer?.cancel();
    running = false;
    isFocus = true;
    activeTaskId = null; // 2026-11-21: no carry-over between accounts
    _loadDurations(); // 2026-12-10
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
    // 2026-12-20: Focus and routines never run together
    if (routineIsBusy?.call() ?? false) {
      messengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('A routine is running. Pause or end it first.')));
      return;
    }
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

  void _finish() {
    _timer?.cancel();
    running = false;
    if (isFocus) {
      (_data[_auth.ownerKey] ??= [])
          .add(PomodoroSession(DateTime.now(), focusMin, activeTaskId)); // 2026-11-21: stores the task id
      _storage.saveHistory(_data); // 2026-12-10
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
    _storage.saveDurations(_auth.ownerKey, focusMin, breakMin); // 2026-12-10
    _timer?.cancel();
    running = false;
    remaining = total;
    notifyListeners();
  }

  void transfer(String from, String to) {
    final moved = _data.remove(from);
    if (moved != null) (_data[to] ??= []).addAll(moved);
    _storage.saveHistory(_data); // 2026-12-10
    _storage.moveDurations(from, to); // 2026-12-10
    if (to == _auth.ownerKey) _loadDurations(); // 2026-12-10: apply the guest's lengths
    notifyListeners();
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _timer?.cancel();
    super.dispose();
  }
}