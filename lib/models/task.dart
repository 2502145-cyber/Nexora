class Task {
  Task(this.id, this.title, {this.target = 0}); // 2026-11-21: optional Pomodoro target
  final String id;
  final String title;
  int target; // 2026-11-21: Pomodoros assigned to this task (0 = none)
  int completed = 0; // 2026-11-21: Pomodoros finished on this task
  bool done = false;
  final DateTime createdAt = DateTime.now();
}