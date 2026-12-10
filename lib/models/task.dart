class Task {
  // 2026-12-10: all fields can be passed in, so a saved task can be rebuilt
  Task(
    this.id,
    this.title, {
    this.target = 0, // 2026-11-21: optional Pomodoro target
    this.completed = 0,
    this.done = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final String title;
  int target; // 2026-11-21: Pomodoros assigned to this task (0 = none)
  int completed; // 2026-11-21: Pomodoros finished on this task
  bool done;
  final DateTime createdAt;

  // 2026-12-10: convert to and from JSON for saving
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'target': target,
        'completed': completed,
        'done': done,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Task.fromJson(Map<String, dynamic> j) => Task(
        j['id'] as String,
        j['title'] as String,
        target: j['target'] as int,
        completed: j['completed'] as int,
        done: j['done'] as bool,
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}