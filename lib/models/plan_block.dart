// 2026-12-28: new file. One block on the Day Plan: a task or a routine, where it starts and how long it takes.
// 2026-12-29: tasks now come from their due day and time, so Day Plan and To Do are one thing.
import 'dart:math' as math;
import '../core/utils/due_format.dart';
import 'routine.dart';
import 'task.dart';

class PlanBlock {
  PlanBlock(
      {required this.start, required this.minutes, this.task, this.routine, this.auto = false});
  final int start; // minutes after midnight
  final int minutes;
  final Task? task;
  final Routine? routine;
  final bool auto; // the task has a day but no time, so it was put in a free hour
  int column = 0; // place among blocks that overlap
  int columns = 1;

  static const shortest = 60; // drawn at least one hour tall

  String get id => task?.id ?? routine!.id;
  String get title => task?.title ?? routine!.name;

  // Focus sessions plus the breaks between them. A task with no Pomodoros counts as 30 minutes.
  static int taskMinutes(Task t, int focus, int rest) =>
      t.target == 0 ? 30 : t.target * focus + (t.target - 1) * rest;

  // Every block in every round. A Reps block has no timer, so it counts as 1 minute.
  static int routineMinutes(Routine r) {
    final seconds = r.blocks.fold<int>(0, (sum, b) => sum + (b.isReps ? 60 : b.seconds));
    return (seconds * r.rounds / 60).ceil();
  }

  static List<PlanBlock> forDay(
      List<Task> tasks, List<Routine> routines, DateTime day, int focus, int rest) {
    final out = <PlanBlock>[];
    final waiting = <Task>[]; // has this day, but no time
    for (final t in tasks) {
      final due = t.due;
      if (due == null || !sameDay(due, day)) continue;
      if (t.hasTime) {
        out.add(PlanBlock(
            start: due.hour * 60 + due.minute, minutes: taskMinutes(t, focus, rest), task: t));
      } else {
        waiting.add(t);
      }
    }
    for (final r in routines) {
      final at = r.schedule?.minutesOn(day);
      if (at != null) {
        out.add(PlanBlock(start: at, minutes: routineMinutes(r), routine: r));
      }
    }

    // tasks without a time take the next free hour, from 9 AM (or from the next hour today)
    final now = DateTime.now();
    var from = 9 * 60;
    if (sameDay(day, now)) from = math.min<int>(math.max<int>(from, (now.hour + 1) * 60), 23 * 60);
    for (final t in waiting) {
      final length = math.max<int>(taskMinutes(t, focus, rest), shortest);
      bool taken(int s) => out.any((b) =>
          s < b.start + math.max<int>(b.minutes, shortest) && b.start < s + length);
      var s = from;
      while (s < 23 * 60 && taken(s)) {
        s += 60;
      }
      out.add(PlanBlock(start: s, minutes: taskMinutes(t, focus, rest), task: t, auto: true));
    }

    out.sort((a, b) => a.start.compareTo(b.start));
    _sideBySide(out);
    return out;
  }

  // Blocks that overlap share the width, each in its own column
  static void _sideBySide(List<PlanBlock> blocks) {
    var group = <PlanBlock>[];
    var ends = <int>[]; // where each column is free again
    void close() {
      for (final b in group) {
        b.columns = ends.length;
      }
      group = [];
      ends = [];
    }

    for (final b in blocks) {
      if (ends.isNotEmpty && ends.every((e) => e <= b.start)) close();
      var c = ends.indexWhere((e) => e <= b.start);
      final end = b.start + math.max<int>(b.minutes, shortest);
      if (c == -1) {
        c = ends.length;
        ends.add(end);
      } else {
        ends[c] = end;
      }
      b.column = c;
      group.add(b);
    }
    close();
  }
}