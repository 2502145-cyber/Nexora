// 2026-12-20: new file. One notification that is waiting to be shown at a set time.
class Reminder {
  const Reminder({required this.id, required this.at, required this.title, required this.body});
  final int id; // the phone needs a number to tell notifications apart
  final DateTime at; // when it should pop up (local time)
  final String title; // "Due in 10 min"
  final String body; // the task's title
}