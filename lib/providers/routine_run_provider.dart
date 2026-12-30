// 2026-12-19: new file. The timer engine for routines.
// It is clock-based: it stores WHEN the current block ends, not a count of ticks.
// So if the phone sleeps or the app is in the background, the time is still right when you come back.
// 2026-12-19: now also handles Reps blocks (no timer, you tap Done) and logs your work for the Progress tab.
// 2026-12-30: a routine under way is saved, so it survives the app being closed or killed.
// 2026-12-30: every coming block gets an alert, and missed blocks are only counted if you say so.
import 'dart:async';
import 'package:flutter/material.dart'; // 2026-12-20: was foundation.dart, material is needed for the SnackBar
import 'package:flutter/services.dart';
import '../core/services/storage_service.dart'; // 2026-12-30
import '../core/utils/messenger.dart'; // 2026-12-20
import '../models/routine.dart';
import '../models/routine_entry.dart';
import 'auth_provider.dart';
import 'routine_log_provider.dart';

class RoutineRunProvider extends ChangeNotifier with WidgetsBindingObserver {
  RoutineRunProvider(this._auth, this._log, this._storage) {
    _restore(); // 2026-12-30
    _auth.addListener(end); // logging in or out stops any running routine
    WidgetsBinding.instance.addObserver(this); // 2026-12-22
  }
  final AuthProvider _auth;
  final RoutineLogProvider _log; // 2026-12-19
  final StorageService _storage; // 2026-12-30
  String _owner = 'guest'; // 2026-12-19: whose routine this is, fixed when it is loaded

  Routine? routine; // the routine that is loaded (null = nothing loaded)
  List<RunStep> steps = []; // every block of every round, in order
  int index = 0; // which step we are on
  bool running = false; // true only while a timed block is counting down
  bool finished = false;
  DateTime? _endsAt; // when the current block ends (used while running)
  Duration _left = Duration.zero; // time left in the current block (used while paused)
  Timer? _ticker;
  int awayBlocks = 0; // 2026-12-30: work blocks waiting for your answer (0 = nothing to ask)
  DateTime? _awayEndsAt; // 2026-12-30: when the current block would have ended if you kept going
  bool Function()? focusIsRunning; // 2026-12-20: set in main.dart. True while a Focus session is running.
  // 2026-12-30: set in main.dart. Schedules an alert for every coming block (an empty list removes them).
  void Function(String title, List<({DateTime at, String body})> alerts)? scheduleAlerts;
  bool get loaded => routine != null;

  // 2026-12-20: true while a timed block counts down, or while a Reps block waits for Done.
  // (A routine that is only paused does not count, so Focus may run then.)
  bool get busy =>
      running || (loaded && !finished && started && (current?.isReps ?? false));
  RunStep? get current => (loaded && !finished && steps.isNotEmpty) ? steps[index] : null;
  RunStep? get next =>
      (loaded && !finished && index + 1 < steps.length) ? steps[index + 1] : null;

  int get remainingSeconds {
    final ms = running ? _endsAt!.difference(DateTime.now()).inMilliseconds : _left.inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  // how far through the current block, 0 to 1 (a Reps block has no timer, so it stays 0)
  double get progress {
    final c = current;
    if (c == null || c.seconds == 0) return finished ? 1 : 0;
    return 1 - remainingSeconds / c.seconds;
  }

  // how far through the whole routine, 0 to 1 (a reps set counts as 30 s, see RunStep.weight)
  double get overallProgress {
    if (!loaded || steps.isEmpty) return 0;
    if (finished) return 1;
    final total = steps.fold<int>(0, (sum, s) => sum + s.weight);
    var done = 0;
    for (var i = 0; i < index; i++) {
      done += steps[i].weight;
    }
    final c = steps[index];
    if (!c.isReps) done += c.seconds - remainingSeconds;
    return total == 0 ? 0 : done / total;
  }

  // true once anything has happened (so leaving should ask first)
  bool get started =>
      loaded &&
      steps.isNotEmpty &&
      (running ||
          finished ||
          index > 0 ||
          (!steps[index].isReps && remainingSeconds < steps[index].seconds));

  // 2026-12-30: writes down where the routine is. Not started or finished = the saved copy is removed.
  void _save() {
    final r = routine;
    _storage.saveTimer(
        'routine',
        r == null || finished || !started
            ? null
            : {
                'owner': _owner,
                'routine': r.toJson(),
                'index': index,
                'endsAt': running ? _endsAt!.toIso8601String() : null,
                'leftMs': _left.inMilliseconds,
              });
  }

  // 2026-12-30: puts the routine back after the app was closed or killed
  void _restore() {
    final d = _storage.loadTimer('routine');
    if (d == null) return;
    if (d['owner'] != _auth.ownerKey) {
      _storage.saveTimer('routine', null);
      return;
    }
    final r = Routine.fromJson(d['routine'] as Map<String, dynamic>);
    final saved = d['index'] as int;
    if (saved >= r.steps.length) {
      _storage.saveTimer('routine', null);
      return;
    }
    routine = r;
    steps = r.steps;
    index = saved;
    _owner = _auth.ownerKey;
    final endsAt = d['endsAt'] as String?;
    if (endsAt == null) {
      _left = Duration(milliseconds: d['leftMs'] as int); // paused, or waiting on reps
      return;
    }
    _endsAt = DateTime.parse(endsAt);
    running = true;
    _catchUp();
  }

  // 2026-12-30: works out what happened while you were away.
  // The block you left running counts. If more work blocks ended after it, you are asked first.
  void _catchUp() {
    if (!running) return;
    final now = DateTime.now();
    var t = _endsAt!;
    var extra = 0;
    for (var i = index + 1; i < steps.length && !steps[i].isReps; i++) {
      t = t.add(Duration(seconds: steps[i].seconds));
      if (t.isAfter(now)) break;
      if (!steps[i].isRest) extra++;
    }
    if (extra == 0) {
      _startTicker();
      _tick(); // nothing to ask: carry on by the clock
      return;
    }
    final end = _endsAt!;
    _logDone(steps[index], end);
    index++;
    running = false;
    _endsAt = null;
    _ticker?.cancel();
    _left = Duration(seconds: steps[index].seconds);
    _awayEndsAt = end.add(_left);
    awayBlocks = extra;
    _save();
    notifyListeners();
  }

  // 2026-12-30: "did you do them?" Yes = count them and jump to where the clock is. No = wait here.
  void answerAway(bool didThem) {
    final end = _awayEndsAt;
    _clearAway();
    if (didThem && end != null) {
      _endsAt = end;
      running = true;
      _startTicker();
      _tick();
    }
    _save();
    notifyListeners();
  }

  void _clearAway() {
    awayBlocks = 0;
    _awayEndsAt = null;
  }

  // Gets a routine ready. It does not start: only the Start button starts a timer.
  void load(Routine r) {
    _ticker?.cancel();
    _clearAway(); // 2026-12-30
    routine = r;
    steps = r.steps;
    index = 0;
    running = false;
    finished = false;
    _endsAt = null;
    _owner = _auth.ownerKey; // 2026-12-19
    _left = Duration(seconds: steps.isEmpty ? 0 : steps.first.seconds);
    _save(); // 2026-12-30
    notifyListeners();
  }

  void toggle() => running ? pause() : start();

  void start() {
    if (!loaded || finished || running || steps.isEmpty) return;
    if (steps[index].isReps) return;
    // 2026-12-19: a Reps block has no timer, it waits for Done
    // 2026-12-20: Focus and routines never run together
    if (focusIsRunning?.call() ?? false) {
      messengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('A Focus session is running. Pause it first.')));
      return;
    }
    _clearAway(); // 2026-12-30
    _endsAt = DateTime.now().add(_left);
    running = true;
    _startTicker();
    _save(); // 2026-12-30
    notifyListeners();
  }

  void pause() {
    if (!running) return;
    _left = _endsAt!.difference(DateTime.now());
    if (_left.isNegative) _left = Duration.zero;
    running = false;
    _ticker?.cancel();
    _cancelAlerts();
    _save(); // 2026-12-30
    notifyListeners();
  }

  // 2026-12-30: one alert per coming block, stopping at a Reps block (it waits for you)
  List<({DateTime at, String body})> _alerts() {
    final out = <({DateTime at, String body})>[];
    var t = _endsAt!;
    for (var i = index; i < steps.length; i++) {
      if (i > index) t = t.add(Duration(seconds: steps[i].seconds));
      final after = i + 1 < steps.length ? steps[i + 1] : null;
      out.add((
        at: t,
        body: after == null
            ? 'Routine complete. Nice work.'
            : '${steps[i].block.title} done. Next: ${after.block.title}',
      ));
      if (after == null || after.isReps) break;
    }
    return out;
  }

  void _cancelAlerts() => scheduleAlerts?.call('', const []);

  // 2026-12-22: going to the background sets notifications; coming back removes them
  // 2026-12-30: the ticker stops in the background, so it can't cancel them early
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && running && _endsAt != null && routine != null) {
      _ticker?.cancel();
      scheduleAlerts?.call(routine!.name, _alerts());
    } else if (state == AppLifecycleState.resumed) {
      _cancelAlerts();
      _catchUp();
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
  }

  void _tick() {
    final now = DateTime.now();
    final before = index; // 2026-12-30
    // Move forward until we are inside a block that is still running, or at a Reps block.
    while (running && !now.isBefore(_endsAt!)) {
      _logDone(steps[index], _endsAt); // 2026-12-19: the block that just ended counts
      if (index + 1 >= steps.length) {
        _finish();
        break;
      }
      index++;
      HapticFeedback.mediumImpact(); // a small buzz, since there is no sound yet
      if (steps[index].isReps) {
        _waitForReps(); // 2026-12-19: stop here until you tap Done
        break;
      }
      _endsAt = _endsAt!.add(Duration(seconds: steps[index].seconds));
    }
    if (index != before || finished) _save(); // 2026-12-30: only when something changed
    notifyListeners();
  }

  // 2026-12-19: the timer stops and the routine waits for you to do your reps
  void _waitForReps() {
    _ticker?.cancel();
    running = false;
    _endsAt = null;
    _left = Duration.zero;
  }

  // 2026-12-19: the Done button on a Reps block. Counts the reps, then moves on.
  // If the next block is timed it starts straight away, because the routine is already under way.
  void completeReps() {
    final c = current;
    if (c == null || !c.isReps) return;
    HapticFeedback.lightImpact();
    _logDone(c);
    if (index + 1 >= steps.length) {
      _finish();
      _save(); // 2026-12-30
      notifyListeners();
      return;
    }
    index++;
    if (!steps[index].isReps) {
      _left = Duration(seconds: steps[index].seconds);
      _endsAt = DateTime.now().add(_left);
      running = true;
      _startTicker();
    }
    _save(); // 2026-12-30
    notifyListeners();
  }

  // 2026-12-19: saves a finished step for the Progress tab (work blocks and reps count, rests do not)
  // 2026-12-30: `at` is when the block really ended
  void _logDone(RunStep s, [DateTime? at]) {
    if (routine == null) return;
    final when = at ?? DateTime.now();
    if (s.isReps) {
      _log.add(_owner, RoutineEntry(at: when, routineId: routine!.id, reps: s.block.reps));
    } else if (!s.isRest && s.seconds > 0) {
      _log.add(_owner, RoutineEntry(at: when, routineId: routine!.id, seconds: s.seconds));
    }
  }

  void _finish() {
    _ticker?.cancel();
    running = false;
    finished = true;
    _endsAt = null;
    _left = Duration.zero;
    HapticFeedback.heavyImpact();
    // 2026-12-19: the whole routine counts as finished
    if (routine != null) {
      _log.add(_owner,
          RoutineEntry(at: DateTime.now(), routineId: routine!.id, finished: true));
    }
  }

  // Only rest blocks can be skipped (work done is work done)
  void skip() {
    final c = current;
    if (c == null || !c.isRest) return;
    _clearAway(); // 2026-12-30
    if (index + 1 >= steps.length) {
      _finish();
    } else {
      index++;
      if (steps[index].isReps) {
        _waitForReps(); // 2026-12-19
      } else if (running) {
        _endsAt = DateTime.now().add(Duration(seconds: steps[index].seconds));
      } else {
        _left = Duration(seconds: steps[index].seconds);
      }
    }
    _save(); // 2026-12-30
    notifyListeners();
  }

  // Stops everything and unloads the routine
  void end() {
    // 2026-12-19: work done is work done. If you stop part-way through a work block, the time you did still counts.
    final c = current;
    if (routine != null && c != null && !c.isReps && !c.isRest) {
      final done = c.seconds - remainingSeconds;
      if (done > 0) {
        _log.add(_owner, RoutineEntry(at: DateTime.now(), routineId: routine!.id, seconds: done));
      }
    }
    _ticker?.cancel();
    _cancelAlerts();
    _clearAway(); // 2026-12-30
    running = false;
    finished = false;
    routine = null;
    steps = [];
    index = 0;
    _endsAt = null;
    _left = Duration.zero;
    _save(); // 2026-12-30
    notifyListeners();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this); // 2026-12-22
    _auth.removeListener(end);
    _ticker?.cancel();
    super.dispose();
  }
}