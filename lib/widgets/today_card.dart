// 2026-12-20: new file. The "Due today" card at the top of the Focus screen:
// today's open tasks (tap one to select it for focus), a link to carried-over tasks, and quick routine chips.
// It shows nothing for Guests, and nothing when there is nothing to show.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/due_format.dart';
import '../core/utils/motion.dart';
import '../core/utils/tab_nav.dart';
import '../models/routine.dart';
import '../models/task.dart';
import '../providers/auth_provider.dart';
import '../providers/pomodoro_provider.dart';
import '../providers/routine_provider.dart';
import '../providers/task_provider.dart';

class TodayCard extends StatelessWidget {
  const TodayCard({super.key, required this.onOpenRoutine});
  final void Function(Routine routine) onOpenRoutine;

  static const _maxRows = 3;

  @override
  Widget build(BuildContext context) {
    final canUse = context.watch<AuthProvider>().canUseDeadlines;
    final tasks = context.watch<TaskProvider>().list;
    final routines = context.watch<RoutineProvider>().list;
    // only rebuilds when the selected task changes (not every second of the timer)
    final activeId = context.select<PomodoroProvider, String?>((p) => p.activeTaskId);

    final now = DateTime.now();
    final today = dateOnly(now);
    final dueToday = tasks
        .where((t) => !t.done && t.due != null && sameDay(t.due!, now))
        .toList()
      ..sort((a, b) {
        final c = a.due!.compareTo(b.due!);
        return c != 0 ? c : a.createdAt.compareTo(b.createdAt);
      });
    final carried =
        tasks.where((t) => !t.done && t.due != null && dateOnly(t.due!).isBefore(today)).length;
    final show = canUse && (dueToday.isNotEmpty || carried > 0 || routines.isNotEmpty);

    return AnimatedSize(
      duration: Motion.of(context),
      curve: Motion.curve,
      alignment: Alignment.topCenter,
      child: !show
          ? const SizedBox(width: double.infinity)
          : Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: cardBox(),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (dueToday.isNotEmpty || carried > 0) ...[
                  Text(dueToday.isEmpty ? 'Nothing due today' : 'Due today · ${dueToday.length}',
                      style: TextStyle(
                          color: AppColors.muted, fontWeight: FontWeight.w600, fontSize: 13)),
                  for (final t in dueToday.take(_maxRows))
                    _Row(task: t, selected: t.id == activeId, now: now),
                  if (dueToday.length > _maxRows)
                    _Link(label: '+${dueToday.length - _maxRows} more', onTap: () => TabNav.go(1)),
                  if (carried > 0)
                    _Link(label: '$carried carried over', onTap: () => TabNav.go(1)),
                ],
                if (routines.isNotEmpty) ...[
                  if (dueToday.isNotEmpty || carried > 0) const SizedBox(height: 10),
                  Text('Routines',
                      style: TextStyle(
                          color: AppColors.muted, fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final r in routines.take(4))
                      _RoutineChip(routine: r, onTap: () => onOpenRoutine(r)),
                  ]),
                ],
              ]),
            ),
    );
  }
}

// One task: tap to select it for the timer (it does not start the timer)
class _Row extends StatelessWidget {
  const _Row({required this.task, required this.selected, required this.now});
  final Task task;
  final bool selected;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final t = task;
    // a timed task whose time has come shows "Due now"
    final isNow = t.hasTime && !t.due!.isAfter(now);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => context.read<PomodoroProvider>().toggleActive(t.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Icon(selected ? Icons.play_circle_filled : Icons.play_circle_outline,
              size: 24, color: selected ? AppColors.blue : AppColors.muted),
          const SizedBox(width: 10),
          Expanded(child: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (t.hasTime) ...[
            const SizedBox(width: 8),
            Text(isNow ? 'Due now' : timeLabel(t.due!),
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: isNow ? FontWeight.w600 : FontWeight.w500,
                    color: isNow ? AppColors.blue : AppColors.muted)),
          ],
        ]),
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(label, style: TextStyle(color: AppColors.blue, fontSize: 13)),
        ),
      );
}

class _RoutineChip extends StatelessWidget {
  const _RoutineChip({required this.routine, required this.onTap});
  final Routine routine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.routineTint,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.layers_rounded, size: 16, color: AppColors.routine),
              const SizedBox(width: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(routine.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.routine, fontWeight: FontWeight.w600)),
              ),
            ]),
          ),
        ),
      );
}