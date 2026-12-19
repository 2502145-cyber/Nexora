// 2026-12-19: new file. Remembers what you did in routines, so the Progress tab can show it.
// Work done is work done: a block you finished counts even if you leave the routine later.
import 'package:flutter/foundation.dart';
import '../core/services/storage_service.dart';
import '../models/routine_entry.dart';
import 'auth_provider.dart';

class RoutineLogProvider extends ChangeNotifier {
  RoutineLogProvider(this._auth, this._storage) {
    _data.addAll(_storage.loadRoutineLog());
    _auth.addListener(notifyListeners); // refresh when the account changes
  }
  final AuthProvider _auth;
  final StorageService _storage;
  final Map<String, List<RoutineEntry>> _data = {};

  List<RoutineEntry> get _mine => _data[_auth.ownerKey] ?? [];

  // The routine engine passes the owner it started with, so a log never lands in the wrong account
  void add(String owner, RoutineEntry e) {
    (_data[owner] ??= []).add(e);
    _storage.saveRoutineLog(_data);
    notifyListeners();
  }

  bool get isEmpty => _mine.isEmpty;
  int get finishedCount => _mine.where((e) => e.finished).length;
  int get totalSeconds => _mine.fold<int>(0, (sum, e) => sum + e.seconds);
  int get totalReps => _mine.fold<int>(0, (sum, e) => sum + e.reps);

  int _secondsOn(DateTime d) => _mine
      .where((e) => e.at.year == d.year && e.at.month == d.month && e.at.day == d.day)
      .fold<int>(0, (sum, e) => sum + e.seconds);

  // active seconds for each of the last 7 days, oldest first (same order as the Pomodoro chart)
  List<int> last7Seconds() =>
      List.generate(7, (i) => _secondsOn(DateTime.now().subtract(Duration(days: 6 - i))));

  @override
  void dispose() {
    _auth.removeListener(notifyListeners);
    super.dispose();
  }
}