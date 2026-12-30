// 2026-12-20: new file. One notification that is waiting to be shown at a set time.
// 2026-12-30: each one now has a kind, which decides how it looks.
enum NoticeKind { task, routine, focusDone, breakOver }

class Reminder {
  const Reminder({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.kind,
    this.routineId, // set for routine reminders, so a tap can open that routine
  });
  final int id; // the phone needs a number to tell notifications apart
  final DateTime at; // when it should pop up (local time)
  final String title; // the task or routine name
  final String body; // "Due in 10 min · 3:00 PM"
  final NoticeKind kind;
  final String? routineId;
}