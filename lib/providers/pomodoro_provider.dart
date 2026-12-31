// 2026-12-22: the timer is now clock-based (it stores WHEN it ends), so it stays exact in the background.
// 2026-12-30: the timer is saved, so it survives the app being closed or killed.
import 'dart:async';
import 'package:flutter/material.dart'; // 2026-11-21: was foundation.dart; material needed for the banner
import '../core/services/storage_service.dart'; // 2026-12-10
import '../core/theme/app_colors.dart'; // 2026-11-21
import '../core/utils/messenger.dart'; // 2026-11-21
import '../models/pomodoro_session.dart';
import '../models/task.dart'; // 2026-11-21
import 'auth_provider.dart';
import 'task_provider.dart'; // 2026-11-21

class PomodoroProvider extends ChangeNotifier with WidgetsBindingObserver {
  // 2026-12-10: now gets storage and loads saved history and timer lengths
  PomodoroProvider(this._auth, this._tasks, this._storage) {
    _data.addAll(_storage.loadHistory());
    _loadDurations();
    relaxed = _storage.loadRelaxed(); // 2026-12-25
    _restore(); // 2026-12-30
    _auth.addListener(_onAuthChanged);
    WidgetsBinding.instance.addObserver(this); // 2026-12-22: to know when the app goes to the background
  }
  final AuthProvider _auth;
  final TaskProvider _tasks; // 2026-11-21
  final StorageService _storage; // 2026-12-10
  final Map<String, List<PomodoroSession>> _data = {};
  int focusMin = 25, breakMin = 5, remaining = 0;
  bool isFocus = true, running = false;
  bool relaxed = false; // 2026-12-25: Relaxed mode shows a Reset button
  Timer? _timer;
  DateTime? _endsAt; // 2026-12-22: when the running session ends (null while paused)
  String? activeTaskId; // 2026-11-21: the task the timer is working on
  bool Function()? routineIsBusy; // 2026-12-20: set in main.dart. True while a routine is running.
  // 2026-12-22: set in main.dart. Used to show a phone notification when the session ends in the background.
  void Function(DateTime at, String title, String body)? scheduleEnd;
  void Function()? cancelEnd;

  // 2026-11-21: the active task, or null if none selected or it was deleted
  Task? get activeTask => activeTaskId == null ? null : _tasks.byId(activeTaskId!);

  // 2026-12-30: writes down where the timer is. Nothing to keep = the saved copy is removed.
  void _save() {
    final keep = underWay || !isFocus;
    _storage.saveTimer(
        'focus',
        !keep
            ? null
            : {
                'owner': _auth.ownerKey,
                'isFocus': isFocus,
                'remaining': remaining,
                'endsAt': _endsAt?.toIso8601String(),
                'taskId': activeTaskId,
              });
  }

  // 2026-12-30: puts the timer back after the app was closed or killed
  void _restore() {
    final d = _storage.loadTimer('focus');
    if (d == null) return;
    if (d['owner'] != _auth.ownerKey) {
      _storage.saveTimer('focus', null);
      return;
    }
    isFocus = d['isFocus'] as bool;
    activeTaskId = d['taskId'] as String?;
    final left = d['remaining'] as int;
    remaining = left > total ? total : left;
    final endsAt = d['endsAt'] as String?;
    if (endsAt == null) return; // it was paused (or a break was waiting for Start)
    _endsAt = DateTime.parse(endsAt);
    if (_secondsLeft() <= 0) {
      _finish(); // it ran out while the app was closed, so it counts
    } else {
      remaining = _secondsLeft();
      running = true;
      _startTicker();
    }
  }

  // 2026-11-22: Selects the task for the timer without starting it; tapping again deselects
  void toggleActive(String id) {
    activeTaskId = activeTaskId == id ? null : id;
    _save(); // 2026-12-30
    notifyListeners();
  }

  // 2026-11-22: the x on the "Working on" chip
  void clearActive() {
    activeTaskId = null;
    _save(); // 2026-12-30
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
    _endsAt = null; // 2026-12-22
    cancelEnd?.call();
    running = false;
    isFocus = true;
    activeTaskId = null; // 2026-11-21: no carry-over between accounts
    _loadDurations(); // 2026-12-10
    _save(); // 2026-12-30
    notifyListeners();
  }

  int get total => (isFocus ? focusMin : breakMin) * 60;
  double get progress => 1 - remaining / total;
  List<PomodoroSession> get _mine => _data[_auth.ownerKey] ?? [];
  // 2026-12-25: a session is under way if it is running or paused part-way
  bool get underWay => running || remaining < total;
  int get totalCount => _mine.where((s) => s.counted).length; // 2026-12-25: reset time is not a Pomodoro
  // 2026-12-25: all focus time, including time kept after a reset
  int get focusSeconds => _mine.fold<int>(0, (sum, s) => sum + s.minutes * 60);
  int get todayCount => _count(DateTime.now());

  int _count(DateTime d) => _mine
      .where((s) => s.counted && s.at.year == d.year && s.at.month == d.month && s.at.day == d.day)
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
    if (running) return; // 2026-12-22
    // 2026-12-22: remember WHEN it ends, instead of counting ticks (ticks slow down in the background)
    _endsAt = DateTime.now().add(Duration(seconds: remaining));
    running = true;
    _startTicker();
    _save(); // 2026-12-30
    notifyListeners();
  }

  // 2026-12-30: its own method, so a restored timer can use it too
  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
  }

  // 2026-12-22: whole seconds left, worked out from the clock
  int _secondsLeft() {
    final end = _endsAt;
    if (end == null) return remaining;
    final ms = end.difference(DateTime.now()).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  // 2026-12-22: runs 4 times a second but only redraws when the shown second changes
  void _tick() {
    if (!running) return;
    final left = _secondsLeft();
    if (left <= 0) {
      _finish();
      notifyListeners();
    } else if (left != remaining) {
      remaining = left;
      notifyListeners();
    }
  }

  void pause() {
    if (!running) return;
    final left = _secondsLeft(); // 2026-12-22: keep the exact time that was left
    _timer?.cancel();
    _endsAt = null;
    cancelEnd?.call();
    running = false;
    if (left <= 0) {
      _finish(); // it ran out a moment before you tapped
    } else {
      remaining = left;
    }
    _save(); // 2026-12-30
    notifyListeners();
  }

  // 2026-12-22: going to the background schedules a "time's up" notification; coming back removes it
  @override
  // 2026-12-22: going to the background schedules a "time's up" notification; coming back removes it
  // 2026-12-30: the ticker stops in the background, so it can't cancel that notification
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && running && _endsAt != null) {
      _timer?.cancel();
      scheduleEnd?.call(
        _endsAt!,
        isFocus ? 'Focus session done' : 'Break is over',
        isFocus ? 'Nice work. Time for a break.' : 'Ready for the next Pomodoro?',
      );
    } else if (state == AppLifecycleState.resumed) {
      cancelEnd?.call();
      if (running) _startTicker();
      _tick(); // catch up straight away, without waiting for the next tick
    }
  }

  // 2026-12-25: whole minutes of focus done in the current session
  int get workedMinutes => isFocus ? (total - _secondsLeft()) ~/ 60 : 0;

  // 2026-12-25: work done is work done. Before a session is thrown away, save the minutes already worked.
  void _keepWorked() {
    final minutes = workedMinutes;
    if (minutes < 1) return;
    (_data[_auth.ownerKey] ??= [])
        .add(PomodoroSession(DateTime.now(), minutes, activeTaskId, false));
    _storage.saveHistory(_data);
  }

  // 2026-12-25: restarts the current session (used by the Reset button in Relaxed mode)
  void reset() {
    _keepWorked();
    _timer?.cancel();
    _endsAt = null; // 2026-12-22
    cancelEnd?.call();
    running = false;
    remaining = total;
    _save(); // 2026-12-30
    notifyListeners();
  }

  // 2026-11-22: skip a break and go straight to focus (focus sessions can't be skipped)
    // 2026-11-22: skip a break and go straight to focus (focus sessions can't be skipped)
  // 2026-12-31: Focus now waits for Start, even if the break was running
  void skip() {
    if (isFocus) return;
    _timer?.cancel();
    _endsAt = null; // 2026-12-22
    cancelEnd?.call();
    running = false;
    isFocus = true;
    remaining = total;
    _save(); // 2026-12-30
    notifyListeners();
  }
  void _finish() {
    _timer?.cancel();
    final endedAt = _endsAt ?? DateTime.now(); // 2026-12-22: the real end time, even if the app was asleep
    _endsAt = null;
    cancelEnd?.call();
    running = false;
    if (isFocus) {
      (_data[_auth.ownerKey] ??= [])
          .add(PomodoroSession(endedAt, focusMin, activeTaskId)); // 2026-11-21: stores the task id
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
    _save(); // 2026-12-30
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
            _save(); // 2026-12-30
            notifyListeners();
            m.hideCurrentMaterialBanner();
          },
          child: const Text('Undo'),
        ),
        TextButton(
          onPressed: () {
            _tasks.extend(t);
            activeTaskId = t.id;
            _save(); // 2026-12-30
            notifyListeners();
            m.hideCurrentMaterialBanner();
          },
          child: const Text('+1 Pomodoro'),
        ),
      ],
    ));
    Future.delayed(const Duration(seconds: 10), () => m.hideCurrentMaterialBanner());
  }

  // 2026-12-25: remembers the Settings switch
  void setRelaxed(bool v) {
    relaxed = v;
    _storage.saveRelaxed(v);
    notifyListeners();
  }

  void setDurations({int? focus, int? rest}) {
    // 2026-12-25: only restart if the length of the CURRENT session changed, and keep the time worked
    final restarts = isFocus ? focus != null : rest != null;
    if (restarts) _keepWorked();
    focusMin = focus ?? focusMin;
    breakMin = rest ?? breakMin;
    _storage.saveDurations(_auth.ownerKey, focusMin, breakMin); // 2026-12-10
    if (!restarts) {
      notifyListeners();
      return;
    }
    _timer?.cancel();
    _endsAt = null; // 2026-12-22
    cancelEnd?.call();
    running = false;
    remaining = total;
    _save(); // 2026-12-30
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
    WidgetsBinding.instance.removeObserver(this); // 2026-12-22
    _auth.removeListener(_onAuthChanged);
    _timer?.cancel();
    super.dispose();
  }
}