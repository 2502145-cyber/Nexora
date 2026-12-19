class PomodoroSession {
  const PomodoroSession(this.at, this.minutes, [this.taskId]); // 2026-11-21: remembers the task
  final DateTime at;
  final int minutes;
  final String? taskId; // 2026-11-21

  // 2026-12-10: convert to and from JSON for saving
  Map<String, dynamic> toJson() => {
        'at': at.toIso8601String(),
        'minutes': minutes,
        'taskId': taskId,
      };

  factory PomodoroSession.fromJson(Map<String, dynamic> j) => PomodoroSession(
        DateTime.parse(j['at'] as String),
        j['minutes'] as int,
        j['taskId'] as String?,
      );
}