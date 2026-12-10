class PomodoroSession {
  const PomodoroSession(this.at, this.minutes, [this.taskId]); // 2026-11-21: remembers the task
  final DateTime at;
  final int minutes;
  final String? taskId; // 2026-11-21
}