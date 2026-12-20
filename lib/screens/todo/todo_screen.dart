import 'dart:math' as math; // 2026-12-19
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // 2026-12-14: for the small vibration when a task is ticked
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/services/calendar_service.dart'; // 2026-12-20: for "Add to calendar"
import '../../core/theme/app_theme.dart';
import '../../core/utils/due_format.dart'; // 2026-12-20
import '../../core/utils/motion.dart'; // 2026-12-19
import '../../models/task.dart'; // 2026-11-22
import '../../providers/auth_provider.dart'; // 2026-12-20
import '../../providers/pomodoro_provider.dart';
import '../../providers/task_provider.dart';
import '../../widgets/draw_check.dart'; // 2026-12-19
import '../../widgets/due_picker.dart'; // 2026-12-20
import '../../widgets/empty_state.dart'; // 2026-12-14
import '../../widgets/free_banner.dart';
import '../../widgets/odometer.dart'; // 2026-12-19
import '../../widgets/week_strip.dart'; // 2026-12-20

// 2026-12-20: now a StatefulWidget, because it remembers which day is picked in the week strip
class TodoScreen extends StatefulWidget {
  const TodoScreen({super.key});

  @override
  State<TodoScreen> createState() => _TodoScreenState();
}

// 2026-12-20: one group of tasks under a heading (the heading is skipped when label is null)
class _Section {
  const _Section(this.label, this.tasks, {this.carried = false});
  final String? label;
  final List<Task> tasks;
  final bool carried; // the "Carried over" group gets a "Move to today" button
}

class _TodoScreenState extends State<TodoScreen> {
  DateTime? _selected; // 2026-12-20: the day filtered by the week strip (null = show all)

  void _add() {
    final c = TextEditingController();
    int target = 0;
    DateTime? due; // 2026-12-20
    bool hasTime = false; // 2026-12-20
    final canDue = context.read<AuthProvider>().canUseDeadlines; // 2026-12-20
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        void submit() {
          if (c.text.trim().isNotEmpty) {
            context
                .read<TaskProvider>()
                .add(c.text.trim(), target: target, due: due, hasTime: hasTime);
          }
          Navigator.pop(ctx);
        }

        // 2026-12-20: scrolls, so the taller sheet still fits above the keyboard
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('New task', style: heading), // 2026-12-14 (2026-12-20: no const, heading follows dark mode)
                const SizedBox(height: 12),
                TextField(
                  controller: c,
                  autofocus: true,
                  decoration: const InputDecoration(hintText: 'What do you want to get done?'),
                  onSubmitted: (_) => submit(),
                ),
                const SizedBox(height: 12),
                // 2026-12-20: deadline chips for accounts, a quiet locked line for Guests
                if (canDue) ...[
                  Text('Deadline', style: TextStyle(color: AppColors.muted)),
                  const SizedBox(height: 8),
                  DuePicker(
                      due: due,
                      hasTime: hasTime,
                      onChanged: (d, h) => setS(() {
                            due = d;
                            hasTime = h;
                          })),
                ] else
                  Row(children: [
                    Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.muted),
                    const SizedBox(width: 8),
                    Text('Deadlines · Not available in Guest mode',
                        style: TextStyle(color: AppColors.muted)),
                  ]),
                const SizedBox(height: 12),
                Row(children: [
                  Text('Pomodoros', style: TextStyle(color: AppColors.muted)),
                  const Spacer(),
                  IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: target > 0 ? () => setS(() => target--) : null),
                  SizedBox(
                      width: 44,
                      child: Text(target == 0 ? 'None' : '$target', textAlign: TextAlign.center)),
                  IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: target < 12 ? () => setS(() => target++) : null),
                ]),
                const SizedBox(height: 8),
                // 2026-12-14: the Add button now gets its own full-width row
                SizedBox(
                    width: double.infinity,
                    child: FilledButton(onPressed: submit, child: const Text('Add task'))),
              ]),
        );
      }),
    );
  }

  // 2026-12-20: tap a due pill to change or clear that task's deadline
  void _reschedule(Task t) {
    DateTime? due = t.due;
    bool hasTime = t.hasTime;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Deadline', style: heading),
                const SizedBox(height: 4),
                Text(t.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.muted)),
                const SizedBox(height: 12),
                DuePicker(
                    due: due,
                    hasTime: hasTime,
                    onChanged: (d, h) => setS(() {
                          due = d;
                          hasTime = h;
                        })),
                // 2026-12-20: opens the phone's calendar with this deadline filled in (Android only)
                if (CalendarService.supported && due != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: TextButton.icon(
                      icon: const Icon(Icons.event_available_rounded, size: 20),
                      label: const Text('Add to calendar'),
                      onPressed: () async {
                        final ok = await CalendarService.addDeadline(
                            title: t.title, due: due!, hasTime: hasTime);
                        if (!ok && mounted) {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                                const SnackBar(content: Text('No calendar app found.')));
                        }
                      },
                    ),
                  ),
                const SizedBox(height: 12),
                SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                        onPressed: () {
                          context.read<TaskProvider>().setDue(t, due, hasTime);
                          Navigator.pop(ctx);
                        },
                        child: const Text('Save'))),
              ]),
        );
      }),
    );
  }

  // 2026-12-14: deletes a task and offers Undo, which puts it back in the same place
  void _delete(Task t, TaskProvider tasks) {
    final index = tasks.list.indexOf(t); // must be read before the task is removed
    tasks.remove(t);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('"${t.title}" deleted'),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(label: 'Undo', onPressed: () => tasks.restore(t, index)),
      ));
  }

  // 2026-12-20: earliest deadline first (ties keep the order the tasks were added)
  static int _byDue(Task a, Task b) {
    final c = a.due!.compareTo(b.due!);
    return c != 0 ? c : a.createdAt.compareTo(b.createdAt);
  }

  // 2026-12-20: splits the list into groups: Carried over, Today, each upcoming day, No date, Done earlier
  List<_Section> _sections(List<Task> list, DateTime today) {
    DateTime? dayOf(Task t) => t.due == null ? null : dateOnly(t.due!);
    final hasDates = list.any((t) => t.due != null);

    // a day picked in the week strip shows only that day
    if (_selected != null) {
      final day = _selected!;
      final only = list.where((t) => t.due != null && sameDay(t.due!, day)).toList()
        ..sort(_byDue);
      return [_Section(null, only)];
    }
    // nobody has a deadline yet (or a Guest): the plain list, as before
    if (!hasDates) return [_Section(null, list)];

    final carried = <Task>[];
    final todayList = <Task>[];
    final future = <Task>[];
    final noDate = <Task>[];
    final doneEarlier = <Task>[];
    for (final t in list) {
      final d = dayOf(t);
      if (d == null) {
        noDate.add(t);
      } else if (d.isBefore(today)) {
        (t.done ? doneEarlier : carried).add(t);
      } else if (d.isAfter(today)) {
        future.add(t);
      } else {
        todayList.add(t);
      }
    }
    carried.sort(_byDue);
    todayList.sort(_byDue);
    future.sort(_byDue);
    doneEarlier.sort(_byDue);

    final out = <_Section>[
      _Section('Carried over', carried, carried: true),
      _Section('Today', todayList),
    ];
    // one heading per upcoming day ("Tomorrow", "Mon, 21 Dec", ...)
    DateTime? current;
    List<Task> group = [];
    for (final t in future) {
      final d = dayOf(t)!;
      if (current == null || !sameDay(current, d)) {
        if (current != null) out.add(_Section(dayLabel(current), group));
        current = d;
        group = [];
      }
      group.add(t);
    }
    if (current != null) out.add(_Section(dayLabel(current), group));
    out.add(_Section('No date', noDate));
    out.add(_Section('Done earlier', doneEarlier));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final tasks = context.watch<TaskProvider>();
    final pomo = context.watch<PomodoroProvider>();
    final canDue = context.watch<AuthProvider>().canUseDeadlines; // 2026-12-20
    final list = tasks.list;
    final now = DateTime.now();
    final today = dateOnly(now);

    // 2026-12-20: tasks due in the future do not count towards "N left" or the "You're free" banner
    final actionable = list.where((t) => t.due == null || !dateOnly(t.due!).isAfter(today)).toList();
    final left = actionable.where((t) => !t.done).length;
    final allDone = actionable.isNotEmpty && actionable.every((t) => t.done);

    final hasDates = canDue && list.any((t) => t.due != null);
    // 2026-12-20: open tasks per day for the week strip
    final counts = [
      for (var i = 0; i < 7; i++)
        list
            .where((t) =>
                !t.done &&
                t.due != null &&
                sameDay(t.due!, DateTime(now.year, now.month, now.day + i)))
            .length
    ];
    final sections = _sections(list, today);
    final filtered = _selected != null;

    final children = <Widget>[];
    for (final s in sections) {
      if (s.tasks.isEmpty) continue;
      if (s.label != null) {
        children.add(_SectionHeader(
          label: s.label!,
          actionLabel: s.carried ? 'Move to today' : null,
          onAction: s.carried
              ? () => tasks.moveToToday(s.tasks.where((t) => !t.done).toList())
              : null,
        ));
      }
      for (final t in s.tasks) {
        children.add(_TaskTile(
          key: ValueKey(t.id), // 2026-12-19: keeps each card's own state when a neighbour is deleted
          task: t,
          isActive: pomo.activeTaskId == t.id,
          carried: !t.done && t.due != null && dateOnly(t.due!).isBefore(today),
          onCheck: () {
            if (!t.done) HapticFeedback.lightImpact(); // only when ticking, not un-ticking
            tasks.toggle(t);
          },
          // 2026-11-22: marks the task for the timer, does not start it
          onSelect: () => pomo.toggleActive(t.id),
          onDelete: () => _delete(t, tasks),
          onReschedule: canDue ? () => _reschedule(t) : null, // 2026-12-20
        ));
      }
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton(
          tooltip: 'New task', onPressed: _add, child: const Icon(Icons.add_rounded)),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 96), children: [
          Text('To Do', style: heading), // 2026-12-20: was "Today", now that tasks can have other days
          // 2026-12-19: "N left" rolls like an odometer, and the line grows in when the first task is added
          AnimatedSize(
            duration: Motion.of(context),
            curve: Motion.curve,
            child: list.isEmpty
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Odometer(
                        value: left,
                        suffix: ' left',
                        style: TextStyle(color: AppColors.muted)),
                  ),
          ),
          const SizedBox(height: 16),
          // 2026-12-20: the week strip appears once any task has a deadline
          AnimatedSize(
            duration: Motion.of(context),
            curve: Motion.curve,
            child: hasDates
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(children: [
                      WeekStrip(
                        counts: counts,
                        selected: _selected,
                        onTap: (day) => setState(
                            () => _selected = _selected != null && sameDay(_selected!, day)
                                ? null
                                : day),
                      ),
                      if (filtered)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(children: [
                            Text('Showing ${dayLabel(_selected!)}',
                                style: TextStyle(color: AppColors.muted)),
                            const Spacer(),
                            TextButton(
                                onPressed: () => setState(() => _selected = null),
                                child: const Text('Show all')),
                          ]),
                        ),
                    ]),
                  )
                : const SizedBox(width: double.infinity),
          ),
          // 2026-12-19: the "You're free" banner grows and fades in (its tick then draws itself)
          AnimatedSize(
            duration: Motion.of(context),
            curve: Motion.curve,
            child: AnimatedSwitcher(
              duration: Motion.of(context),
              child: allDone && !filtered
                  ? const FreeBanner(key: ValueKey('free'))
                  : const SizedBox(key: ValueKey('busy'), width: double.infinity),
            ),
          ),
          // 2026-12-19: the empty screen fades away when the first task arrives (and back if all are deleted)
          AnimatedSize(
            duration: Motion.of(context),
            curve: Motion.curve,
            child: AnimatedSwitcher(
              duration: Motion.of(context),
              child: list.isEmpty
                  ? const EmptyState(
                      key: ValueKey('empty'),
                      title: 'A clear day',
                      message: 'Tap + to add your first task.')
                  : const SizedBox(key: ValueKey('has-tasks'), width: double.infinity),
            ),
          ),
          // 2026-12-20: a picked day with nothing due
          if (filtered && children.isEmpty)
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                    child: Text('Nothing due this day.',
                        style: TextStyle(color: AppColors.muted)))),
          ...children,
          // 2026-12-14: tells people the swipe exists
          if (list.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Center(
                    child: Text('Swipe a task left to delete it',
                        style: TextStyle(color: AppColors.muted, fontSize: 12)))),
        ]),
      ),
    );
  }
}

// 2026-12-20: a small heading above a group of tasks, with an optional text button on the right
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, this.actionLabel, this.onAction});
  final String label;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 4),
        child: SizedBox(
          height: 40,
          child: Row(children: [
            Text(label,
                style: TextStyle(
                    color: AppColors.muted, fontWeight: FontWeight.w600, fontSize: 13)),
            const Spacer(),
            if (actionLabel != null) TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ]),
        ),
      );
}

// 2026-12-19: the task card is now its own widget (was the _tile method), so it can
// remember how far it is being swiped for the bin icon animation.
class _TaskTile extends StatefulWidget {
  const _TaskTile({
    super.key,
    required this.task,
    required this.isActive,
    required this.carried,
    required this.onCheck,
    required this.onSelect,
    required this.onDelete,
    this.onReschedule,
  });
  final Task task;
  final bool isActive;
  final bool carried; // 2026-12-20: open and its day has passed (shown in soft colours)
  final VoidCallback onCheck;
  final VoidCallback onSelect;
  final VoidCallback onDelete;
  final VoidCallback? onReschedule; // 2026-12-20: null for Guests

  @override
  State<_TaskTile> createState() => _TaskTileState();
}

class _TaskTileState extends State<_TaskTile> {
  // how far the card has been dragged, from 0 (not at all) to 1 (fully off screen)
  final _swipe = ValueNotifier<double>(0);

  @override
  void dispose() {
    _swipe.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.task;
    final isActive = widget.isActive;
    // 2026-12-14: swipe left to delete (this replaces the small x button)
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Dismissible(
        key: ValueKey(t.id),
        direction: DismissDirection.endToStart,
        dismissThresholds: const {DismissDirection.endToStart: 0.4},
        onUpdate: (details) => _swipe.value = details.progress, // 2026-12-19
        background: Container(
          decoration: BoxDecoration(
              color: AppColors.dangerTint, borderRadius: BorderRadius.circular(22)),
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          // 2026-12-19: the bin grows and becomes clearer as you drag towards the delete point (40%)
          child: ValueListenableBuilder<double>(
            valueListenable: _swipe,
            builder: (context, v, child) {
              final k = math.min(1.0, v / 0.4);
              return Opacity(
                opacity: math.min(1.0, 0.3 + k),
                child: Transform.scale(scale: 0.6 + 0.5 * k, child: child),
              );
            },
            child: Icon(Icons.delete_outline_rounded, color: AppColors.danger),
          ),
        ),
        onDismissed: (_) => widget.onDelete(),
        // 2026-12-19: AnimatedContainer, so the blue border fades in and out when the task is selected
        child: AnimatedContainer(
          duration: Motion.of(context),
          curve: Motion.curve,
          // 2026-12-14: roomier card (was a ListTile)
          padding: const EdgeInsets.fromLTRB(8, 12, 4, 12),
          decoration: cardBox().copyWith(
              border: Border.all(
                  color: isActive ? AppColors.blue : AppColors.line,
                  width: isActive ? 1.5 : 1)),
          child: Row(children: [
            _RoundCheck(done: t.done, onTap: widget.onCheck),
            const SizedBox(width: 4),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // 2026-12-19: the title colour fades to grey when done.
                // (The strikethrough line switches on halfway through. Flutter cannot fade it.)
                AnimatedDefaultTextStyle(
                  duration: Motion.of(context),
                  curve: Motion.curve,
                  style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      decoration: t.done ? TextDecoration.lineThrough : null,
                      color: t.done ? AppColors.muted : AppColors.text),
                  child: Text(t.title),
                ),
                // 2026-12-20: the deadline pill. Tap it to change the deadline.
                if (t.due != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _DuePill(
                        text: dueText(t.due!, t.hasTime),
                        soft: widget.carried || t.done,
                        onTap: widget.onReschedule),
                  ),
                if (t.target > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: t.target > 8
                        ? Text('${t.completed}/${t.target} Pomodoros',
                            style: TextStyle(color: AppColors.muted))
                        : Wrap(spacing: 4, runSpacing: 4, children: [
                            for (var i = 0; i < t.target; i++) _Dot(filled: i < t.completed),
                          ]),
                  ),
              ]),
            ),
            if (!t.done)
              IconButton(
                  // 2026-11-22: back to select-only. Marks the task for the timer, does not start it
                  tooltip: isActive ? 'Selected for focus' : 'Select for focus',
                  icon: Icon(isActive ? Icons.play_circle_filled : Icons.play_circle_outline,
                      size: 30, color: isActive ? AppColors.blue : AppColors.muted),
                  onPressed: widget.onSelect),
          ]),
        ),
      ),
    );
  }
}

// 2026-12-20: the small rounded label with a task's deadline. Soft grey when carried over or done.
class _DuePill extends StatelessWidget {
  const _DuePill({required this.text, required this.soft, this.onTap});
  final String text;
  final bool soft;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: Motion.of(context),
          curve: Motion.curve,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
              color: soft ? AppColors.line : AppColors.skyTint,
              borderRadius: BorderRadius.circular(14)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.event_rounded, size: 14, color: soft ? AppColors.muted : AppColors.blue),
            const SizedBox(width: 6),
            Text(text,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: soft ? AppColors.muted : AppColors.blue)),
          ]),
        ),
      );
}

// 2026-12-19: one Pomodoro dot. When it fills, the new dot pops in with a little overshoot.
class _Dot extends StatelessWidget {
  const _Dot({required this.filled});
  final bool filled;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: Motion.of(context),
        switchInCurve: Curves.easeOutBack,
        // clipBehavior none, so the overshoot of the pop is not cut off at the edge
        layoutBuilder: (current, previous) => Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [...previous, if (current != null) current]),
        transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
        child: Icon(filled ? Icons.circle : Icons.circle_outlined,
            key: ValueKey(filled),
            size: 13,
            color: filled ? AppColors.blue : AppColors.muted),
      );
}

// 2026-12-19: the round tick circle now uses DrawCheck (the tick draws itself).
// This was an AnimatedContainer with a scale pop.
class _RoundCheck extends StatelessWidget {
  const _RoundCheck({required this.done, required this.onTap});
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        checked: done,
        label: 'Mark task done',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10), // makes the tap area 48 x 48
            child: DrawCheck(done: done, size: 28),
          ),
        ),
      );
}