class Task {
  // 2026-12-10: all fields can be passed in, so a saved task can be rebuilt
  Task(
    this.id,
    this.title, {
    this.target = 0, // 2026-11-21: optional Pomodoro target
    this.completed = 0,
    this.done = false,
    DateTime? createdAt,
    this.due, // 2026-12-19: the deadline (null = no deadline)
    this.hasTime = false, // 2026-12-19: false = only the day matters
    this.start, // 2026-12-28: when you plan to work on it (Day Plan)
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  String title; // 2026-12-23: no longer final, so a task can be renamed (edit by tapping it)
  int target; // 2026-11-21: Pomodoros assigned to this task (0 = none)
  int completed; // 2026-11-21: Pomodoros finished on this task
  bool done;
  final DateTime createdAt;
  DateTime? due; // 2026-12-19: the day, and the time too if hasTime is true (otherwise it is midnight)
  bool hasTime; // 2026-12-19
  DateTime? start; // 2026-12-28: planned start in Day Plan. Moving it never changes the deadline.

  // 2026-12-10: convert to and from JSON for saving
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'target': target,
        'completed': completed,
        'done': done,
        'createdAt': createdAt.toIso8601String(),
        'due': due?.toIso8601String(), // 2026-12-19
        'hasTime': hasTime, // 2026-12-19
        'start': start?.toIso8601String(), // 2026-12-28
      };

  factory Task.fromJson(Map<String, dynamic> j) => Task(
        j['id'] as String,
        j['title'] as String,
        target: j['target'] as int,
        completed: j['completed'] as int,
        done: j['done'] as bool,
        createdAt: DateTime.parse(j['createdAt'] as String),
        // 2026-12-19: tasks saved before deadlines existed have no 'due', so they load with no deadline
        due: j['due'] == null ? null : DateTime.parse(j['due'] as String),
        hasTime: (j['hasTime'] as bool?) ?? false,
        start: j['start'] == null ? null : DateTime.parse(j['start'] as String), // 2026-12-28
      );
}