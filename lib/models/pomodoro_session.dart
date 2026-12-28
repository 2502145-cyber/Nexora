class PomodoroSession {
  // 2026-12-25: counted is false for time kept after a reset (it is time, not a Pomodoro)
  const PomodoroSession(this.at, this.minutes, [this.taskId, this.counted = true]); // 2026-11-21: remembers the task
  final DateTime at;
  final int minutes;
  final String? taskId; // 2026-11-21
  final bool counted; // 2026-12-25

  // 2026-12-10: convert to and from JSON for saving
  Map<String, dynamic> toJson() => {
        'at': at.toIso8601String(),
        'minutes': minutes,
        'taskId': taskId,
        'counted': counted, // 2026-12-25
      };

  factory PomodoroSession.fromJson(Map<String, dynamic> j) => PomodoroSession(
        DateTime.parse(j['at'] as String),
        j['minutes'] as int,
        j['taskId'] as String?,
        (j['counted'] as bool?) ?? true, // 2026-12-25: old saved sessions all count
      );
}