// 2026-12-19: new file. One thing you did in a routine, saved so the Progress tab can count it.
// Three kinds, all in one class:
//   - a work block you finished (or part of one): seconds > 0
//   - a Reps block you ticked Done: reps > 0
//   - a whole routine finished: finished = true
class RoutineEntry {
  const RoutineEntry({
    required this.at,
    required this.routineId,
    this.seconds = 0,
    this.reps = 0,
    this.finished = false,
  });
  final DateTime at;
  final String routineId;
  final int seconds;
  final int reps;
  final bool finished;

  Map<String, dynamic> toJson() => {
        'at': at.toIso8601String(),
        'routineId': routineId,
        'seconds': seconds,
        'reps': reps,
        'finished': finished,
      };

  factory RoutineEntry.fromJson(Map<String, dynamic> j) => RoutineEntry(
        at: DateTime.parse(j['at'] as String),
        routineId: j['routineId'] as String,
        seconds: j['seconds'] as int,
        reps: j['reps'] as int,
        finished: j['finished'] as bool,
      );
}