// 2026-12-19: new file. The timer engine for routines.
// It is clock-based: it stores WHEN the current block ends, not a count of ticks.
// So if the phone sleeps or the app is in the background, the time is still right when you come back.
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/routine.dart';
import 'auth_provider.dart';

class RoutineRunProvider extends ChangeNotifier {
  RoutineRunProvider(this._auth) {
    _auth.addListener(end); // logging in or out stops any running routine
  }
  final AuthProvider _auth;

  Routine? routine; // the routine that is loaded (null = nothing loaded)
  List<RunStep> steps = []; // every block of every round, in order
  int index = 0; // which step we are on
  bool running = false;
  bool finished = false;
  DateTime? _endsAt; // when the current block ends (used while running)
  Duration _left = Duration.zero; // time left in the current block (used while paused)
  Timer? _ticker;

  bool get loaded => routine != null;
  RunStep? get current => (loaded && !finished && steps.isNotEmpty) ? steps[index] : null;
  RunStep? get next =>
      (loaded && !finished && index + 1 < steps.length) ? steps[index + 1] : null;

  int get remainingSeconds {
    final ms = running ? _endsAt!.difference(DateTime.now()).inMilliseconds : _left.inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  // how far through the current block, 0 to 1
  double get progress {
    final c = current;
    if (c == null || c.seconds == 0) return finished ? 1 : 0;
    return 1 - remainingSeconds / c.seconds;
  }

  // how far through the whole routine, 0 to 1
  double get overallProgress {
    if (!loaded || steps.isEmpty) return 0;
    if (finished) return 1;
    final total = steps.fold<int>(0, (sum, s) => sum + s.seconds);
    var done = 0;
    for (var i = 0; i < index; i++) {
      done += steps[i].seconds;
    }
    done += steps[index].seconds - remainingSeconds;
    return total == 0 ? 0 : done / total;
  }

  // true once anything has happened (so leaving should ask first)
  bool get started =>
      loaded &&
      steps.isNotEmpty &&
      (running || finished || index > 0 || remainingSeconds < steps[index].seconds);

  // Gets a routine ready. It does not start: only the Start button starts the timer.
  void load(Routine r) {
    _ticker?.cancel();
    routine = r;
    steps = r.steps;
    index = 0;
    running = false;
    finished = false;
    _endsAt = null;
    _left = Duration(seconds: steps.isEmpty ? 0 : steps.first.seconds);
    notifyListeners();
  }

  void toggle() => running ? pause() : start();

  void start() {
    if (!loaded || finished || running || steps.isEmpty) return;
    _endsAt = DateTime.now().add(_left);
    running = true;
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
    notifyListeners();
  }

  void pause() {
    if (!running) return;
    _left = _endsAt!.difference(DateTime.now());
    if (_left.isNegative) _left = Duration.zero;
    running = false;
    _ticker?.cancel();
    notifyListeners();
  }

  void _tick() {
    final now = DateTime.now();
    // If the phone was asleep, several blocks may have ended meanwhile.
    // Move forward until we are inside a block that is still running.
    while (running && !now.isBefore(_endsAt!)) {
      if (index + 1 >= steps.length) {
        _finish();
        break;
      }
      index++;
      _endsAt = _endsAt!.add(Duration(seconds: steps[index].seconds));
      HapticFeedback.mediumImpact(); // a small buzz, since there is no sound yet
    }
    notifyListeners();
  }

  void _finish() {
    _ticker?.cancel();
    running = false;
    finished = true;
    _endsAt = null;
    _left = Duration.zero;
    HapticFeedback.heavyImpact();
  }

  // Only rest blocks can be skipped (work done is work done)
  void skip() {
    final c = current;
    if (c == null || !c.isRest) return;
    if (index + 1 >= steps.length) {
      _finish();
    } else {
      index++;
      if (running) {
        _endsAt = DateTime.now().add(Duration(seconds: steps[index].seconds));
      } else {
        _left = Duration(seconds: steps[index].seconds);
      }
    }
    notifyListeners();
  }

  // Stops everything and unloads the routine
  void end() {
    _ticker?.cancel();
    running = false;
    finished = false;
    routine = null;
    steps = [];
    index = 0;
    _endsAt = null;
    _left = Duration.zero;
    notifyListeners();
  }

  @override
  void dispose() {
    _auth.removeListener(end);
    _ticker?.cancel();
    super.dispose();
  }
}