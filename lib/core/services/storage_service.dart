// 2026-12-10: new file. The only place that reads or writes saved data.
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/app_user.dart';
import '../../models/pomodoro_session.dart'; // 2026-12-10
import '../../models/routine.dart'; // 2026-12-19
import '../../models/routine_entry.dart'; // 2026-12-19
import '../../models/task.dart'; // 2026-12-10

class StorageService {
  StorageService(this._prefs);
  final SharedPreferences _prefs;

  static const _usersKey = 'users';
  static const _sessionKey = 'session';
  static const _tasksKey = 'tasks'; // 2026-12-10
  static const _historyKey = 'history'; // 2026-12-10
  static const _durationsKey = 'durations'; // 2026-12-10
  static const _routinesKey = 'routines'; // 2026-12-19
  static const _routineLogKey = 'routineLog'; // 2026-12-19
  static const _remindOnKey = 'remindOn'; // 2026-12-20
  static const _remindLeadKey = 'remindLead'; // 2026-12-20
  static const _remindAskedKey = 'remindAsked'; // 2026-12-20
  static const _themeKey = 'themeMode'; // 2026-12-20
  static const _relaxedKey = 'relaxedMode'; // 2026-12-25

  static Future<StorageService> create() async =>
      StorageService(await SharedPreferences.getInstance());

  // ---------- accounts ----------

  List<AppUser> loadUsers() {
    final text = _prefs.getString(_usersKey);
    if (text == null) return [];
    return (jsonDecode(text) as List)
        .map((j) => AppUser.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveUsers(List<AppUser> users) =>
      _prefs.setString(_usersKey, jsonEncode(users.map((u) => u.toJson()).toList()));

  // The username of whoever is logged in (null = nobody)
  String? loadSession() => _prefs.getString(_sessionKey);

  Future<void> saveSession(String? username) => username == null
      ? _prefs.remove(_sessionKey)
      : _prefs.setString(_sessionKey, username);

  // ---------- 2026-12-10: tasks and history, grouped by owner ----------

  Map<String, List<Task>> loadTasks() => _loadLists(_tasksKey, Task.fromJson);

  Future<void> saveTasks(Map<String, List<Task>> data) =>
      _saveLists(_tasksKey, data, (t) => t.toJson());

  Map<String, List<PomodoroSession>> loadHistory() =>
      _loadLists(_historyKey, PomodoroSession.fromJson);

  Future<void> saveHistory(Map<String, List<PomodoroSession>> data) =>
      _saveLists(_historyKey, data, (s) => s.toJson());

  // ---------- 2026-12-19: routines, grouped by owner ----------

  Map<String, List<Routine>> loadRoutines() => _loadLists(_routinesKey, Routine.fromJson);

  Future<void> saveRoutines(Map<String, List<Routine>> data) =>
      _saveLists(_routinesKey, data, (r) => r.toJson());

  // ---------- 2026-12-19: what you did in routines (for the Progress tab) ----------

  Map<String, List<RoutineEntry>> loadRoutineLog() =>
      _loadLists(_routineLogKey, RoutineEntry.fromJson);

  Future<void> saveRoutineLog(Map<String, List<RoutineEntry>> data) =>
      _saveLists(_routineLogKey, data, (e) => e.toJson());

  // ---------- 2026-12-25: timer mode (false = Focus, true = Relaxed) ----------

  bool loadRelaxed() => _prefs.getBool(_relaxedKey) ?? false;
  Future<void> saveRelaxed(bool v) => _prefs.setBool(_relaxedKey, v);

  // ---------- 2026-12-20: appearance ('system', 'light' or 'dark') ----------

  String? loadThemeMode() => _prefs.getString(_themeKey);
  Future<void> saveThemeMode(String mode) => _prefs.setString(_themeKey, mode);

  // ---------- 2026-12-20: deadline reminder settings (one set for this device) ----------

  bool loadRemindOn() => _prefs.getBool(_remindOnKey) ?? true; // on by default
  Future<void> saveRemindOn(bool v) => _prefs.setBool(_remindOnKey, v);

  // minutes before a timed deadline (0 = at the time). Starts at 10.
  int loadRemindLead() => _prefs.getInt(_remindLeadKey) ?? 10;
  Future<void> saveRemindLead(int minutes) => _prefs.setInt(_remindLeadKey, minutes);

  // has the Android "allow notifications" question been asked already?
  bool loadRemindAsked() => _prefs.getBool(_remindAskedKey) ?? false;
  Future<void> saveRemindAsked(bool v) => _prefs.setBool(_remindAskedKey, v);

  // ---------- 2026-12-10: timer lengths, one pair per owner ----------

  ({int focus, int rest})? loadDurations(String owner) {
    final d = _loadMap(_durationsKey)[owner];
    if (d == null) return null;
    return (focus: d['focus'] as int, rest: d['rest'] as int);
  }

  Future<void> saveDurations(String owner, int focus, int rest) {
    final all = _loadMap(_durationsKey);
    all[owner] = {'focus': focus, 'rest': rest};
    return _prefs.setString(_durationsKey, jsonEncode(all));
  }

  // used when a guest registers
  Future<void> moveDurations(String from, String to) async {
    final all = _loadMap(_durationsKey);
    final moved = all.remove(from);
    if (moved == null) return;
    all[to] = moved;
    await _prefs.setString(_durationsKey, jsonEncode(all));
  }
  // ---------- 2026-12-30: running or paused timers, so they survive the app being killed ----------

  Map<String, dynamic>? loadTimer(String name) {
    final text = _prefs.getString('timer_$name');
    return text == null ? null : jsonDecode(text) as Map<String, dynamic>;
  }

  Future<void> saveTimer(String name, Map<String, dynamic>? data) => data == null
      ? _prefs.remove('timer_$name')
      : _prefs.setString('timer_$name', jsonEncode(data));
  // ---------- 2026-12-10: shared helpers ----------

  Map<String, dynamic> _loadMap(String key) {
    final text = _prefs.getString(key);
    return text == null ? {} : jsonDecode(text) as Map<String, dynamic>;
  }

  // JSON text -> {owner: [objects]}
  Map<String, List<T>> _loadLists<T>(
          String key, T Function(Map<String, dynamic>) fromJson) =>
      _loadMap(key).map((owner, list) => MapEntry(owner,
          (list as List).map((j) => fromJson(j as Map<String, dynamic>)).toList()));

  // {owner: [objects]} -> JSON text
  Future<void> _saveLists<T>(String key, Map<String, List<T>> data,
          Map<String, dynamic> Function(T) toJson) =>
      _prefs.setString(
          key,
          jsonEncode(data.map(
              (owner, list) => MapEntry(owner, list.map(toJson).toList()))));
}