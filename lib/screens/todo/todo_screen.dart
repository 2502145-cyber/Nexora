import 'dart:async'; // 2026-12-28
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
import '../../widgets/glide.dart'; // 2026-12-28
import '../../widgets/number_stepper.dart'; // 2026-12-23
import '../../widgets/odometer.dart'; // 2026-12-19
import '../../widgets/week_strip.dart'; // 2026-12-20

// 2026-12-20: now a StatefulWidget, because it remembers which day is picked in the week strip
// 2026-12-23: tap a task to edit it, hold and drag to reorder, one sheet for add and edit.
// 2026-12-28: headings open and close, ticked tasks slide down, "Clear for today" screen.
class TodoScreen extends StatefulWidget {
  const TodoScreen({super.key});

  @override
  State<TodoScreen> createState() => _TodoScreenState();
}

// 2026-12-20: one group of tasks under a heading (the heading is skipped when label is null)
class _Section {
  const _Section(this.label, this.tasks, {this.carried = false, this.reorder = false});
  final String? label;
  final List<Task> tasks;
  final bool carried; // the "Carried over" group gets a "Move to today" button
  final bool reorder; // 2026-12-23: tasks in this group can be dragged up and down
}

class _TodoScreenState extends State<TodoScreen> {
  DateTime? _selected; // 2026-12-20: the day filtered by the week strip (null = show all)
  // 2026-12-28: which headings you opened (false) or closed (true). Static, so it survives switching tabs.
  static final Map<String, bool> _closed = {};

  // 2026-12-28: a just-ticked task stays put for a moment, so you see the tick before it moves
  final _glide = GlideMemory();
  final Map<String, bool> _holding = {}; // task id -> done or not before the tap
  final Map<String, Timer> _waits = {};

  bool _sortsAsDone(Task t) => _holding[t.id] ?? t.done;

  // 2026-12-28: open tasks first, ticked ones at the bottom. Each half keeps your own order.
  List<Task> _openFirst(List<Task> tasks) => [
        ...tasks.where((t) => !_sortsAsDone(t)),
        ...tasks.where(_sortsAsDone),
      ];

  void _check(Task t, TaskProvider tasks) {
    if (!t.done) HapticFeedback.lightImpact(); // only when ticking, not un-ticking
    _holding.putIfAbsent(t.id, () => t.done);
    // ticking a task of today lets the Today heading close by itself again
    if (t.due != null && sameDay(t.due!, DateTime.now())) _closed.remove('Today');
    tasks.toggle(t);
    _waits[t.id]?.cancel();
    _waits[t.id] = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      _glide.capture(); // remember where the cards are, then let them move
      setState(() => _holding.remove(t.id));
    });
  }

  @override
  void dispose() {
    for (final w in _waits.values) {
      w.cancel();
    }
    super.dispose();
  }

  // 2026-12-23: one sheet for both adding a task and editing one (tap a task to edit it)
  void _add() => _sheet();

  void _sheet({Task? edit}) {
    final c = TextEditingController(text: edit?.title ?? '');
    c.selection = TextSelection.collapsed(offset: c.text.length); // cursor at the end
    int target = edit?.target ?? 0;
    final canDue = context.read<AuthProvider>().canUseDeadlines; // 2026-12-20
    final viewing = _selected; // 2026-12-28: a new task starts on the day you are viewing
    DateTime? due = edit != null ? edit.due : (canDue ? viewing : null);
    bool hasTime = edit?.hasTime ?? false; // 2026-12-20
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        void submit() {
          final text = c.text.trim();
          final tasks = context.read<TaskProvider>();
          if (edit != null) {
            // an empty title keeps the old one, the other changes are still saved
            tasks.update(edit,
                title: text.isEmpty ? edit.title : text,
                target: target,
                setDeadline: canDue,
                due: due,
                hasTime: hasTime);
          } else if (text.isNotEmpty) {
            tasks.add(text, target: target, due: due, hasTime: hasTime);
            // 2026-12-28: say where it went if it is not on the day you are looking at
            final day = due;
            if (viewing != null && (day == null || !sameDay(day, viewing))) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(
                    content: Text(day == null
                        ? 'Added without a date'
                        : 'Added to ${dayLabel(day)}')));
            }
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
                Text(edit == null ? 'New task' : 'Edit task', style: heading), // 2026-12-14 (2026-12-20: no const, heading follows dark mode)
                const SizedBox(height: 12),
                TextField(
                  controller: c,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences, // 2026-12-23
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
                      viewing: viewing, // 2026-12-28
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
                // 2026-12-23: now the shared stepper, so you can tap the number and type it
                Row(children: [
                  Text('Pomodoros', style: TextStyle(color: AppColors.muted)),
                  const Spacer(),
                  NumberStepper(
                      value: target,
                      min: 0,
                      max: 12,
                      zeroLabel: 'None',
                      onChanged: (v) => setS(() => target = v)),
                ]),
                const SizedBox(height: 8),
                // 2026-12-14: the Add button now gets its own full-width row
                SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                        onPressed: submit,
                        child: Text(edit == null ? 'Add task' : 'Save'))),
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
                    viewing: _selected, // 2026-12-28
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
  // 2026-12-23: inside a day the tasks keep the order you gave them (drag to change it).
  List<_Section> _sections(List<Task> list, DateTime today) {
    DateTime? dayOf(Task t) => t.due == null ? null : dateOnly(t.due!);
    final hasDates = list.any((t) => t.due != null);

    // a day picked in the week strip shows only that day
    if (_selected != null) {
      final day = _selected!;
      final only = [for (final t in list) if (t.due != null && sameDay(t.due!, day)) t];
      return [_Section(dayLabel(day), only, reorder: true)]; // 2026-12-28: has a heading to close
    }
    // nobody has a deadline yet (or a Guest): the plain list, as before
    if (!hasDates) return [_Section(null, List.of(list), reorder: true)];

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
        (_sortsAsDone(t) ? doneEarlier : carried).add(t);
      } else if (d.isAfter(today)) {
        future.add(t);
      } else {
        todayList.add(t);
      }
    }
    // these two groups span several days under one heading, so they stay sorted by deadline
    carried.sort(_byDue);
    doneEarlier.sort(_byDue);

    final out = <_Section>[
      _Section('Carried over', carried, carried: true),
      _Section('Today', todayList, reorder: true),
    ];
    // one heading per upcoming day ("Tomorrow", "Mon, 21 Dec", ...), the days in date order
    final days = <DateTime, List<Task>>{};
    for (final t in future) {
      (days[dayOf(t)!] ??= []).add(t);
    }
    final dayKeys = days.keys.toList()..sort();
    for (final d in dayKeys) {
      out.add(_Section(dayLabel(d), days[d]!, reorder: true));
    }
    out.add(_Section('No date', noDate, reorder: true));
    out.add(_Section('Done earlier', doneEarlier));
    return out;
  }

  // 2026-12-23: how a task looks while it is being dragged: it lifts a little and gets a soft shadow
  Widget _lift(Widget child, int index, Animation<double> animation) => AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, c) {
          final k = Motion.reduced(context) ? 0.0 : Curves.easeOut.transform(animation.value);
          return Transform.scale(
            scale: 1 + 0.03 * k,
            child: Material(
              color: Colors.transparent,
              elevation: 8 * k,
              shadowColor: Colors.black38,
              borderRadius: BorderRadius.circular(22),
              child: c,
            ),
          );
        },
      );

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
    final filtered = _selected != null;
    // 2026-12-28: every group shows ticked tasks at the bottom
    final sections = [
      for (final s in _sections(list, today))
        _Section(s.label, _openFirst(s.tasks), carried: s.carried, reorder: s.reorder),
    ];
    // 2026-12-28: "Clear for today" looks at today's tasks. With none due today, it works as before.
    final dueToday = list.where((t) => t.due != null && sameDay(t.due!, today)).toList();
    final clear = dueToday.isEmpty ? allDone : dueToday.every((t) => t.done);
    // wait until the last ticked card has had its moment
    final settling = dueToday.isEmpty
        ? _holding.isNotEmpty
        : dueToday.any((t) => _holding.containsKey(t.id));
    // the screen shows on the full list, and when today is picked in the week strip
    final showClear = clear &&
        !settling &&
        (!filtered || (sameDay(_selected!, today) && dueToday.isNotEmpty));

    // 2026-12-23: one task card (used by both the plain and the draggable lists)
    Widget tile(Task t) => Glide(
          key: ValueKey(t.id), // 2026-12-19: keeps each card's own state when a neighbour is deleted
          id: t.id, // 2026-12-28: so the card can slide when it moves
          memory: _glide,
          child: _TaskTile(
            task: t,
            isActive: pomo.activeTaskId == t.id,
            carried: !t.done && t.due != null && dateOnly(t.due!).isBefore(today),
            onCheck: () => _check(t, tasks),
            // 2026-11-22: marks the task for the timer, does not start it
            onSelect: () => pomo.toggleActive(t.id),
            onDelete: () => _delete(t, tasks),
            onReschedule: canDue ? () => _reschedule(t) : null, // 2026-12-20
            onEdit: () => _sheet(edit: t), // 2026-12-23: tap the card to edit it
          ),
        );

    const sidePad = EdgeInsets.symmetric(horizontal: 20);

    // 2026-12-23: the screen is now made of slivers, so a dragged task can scroll the page near the edges
    final slivers = <Widget>[
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        sliver: SliverList(
          delegate: SliverChildListDelegate([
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
              child: hasDates || filtered // 2026-12-28: stays while a day is picked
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
            // 2026-12-28: the "Clear for today" screen grows and fades in (it replaces the small banner)
            AnimatedSize(
              duration: Motion.of(context),
              curve: Motion.curve,
              child: AnimatedSwitcher(
                duration: Motion.of(context),
                child: showClear
                    ? EmptyState(
                        key: const ValueKey('free'),
                        icon: Icons.check_rounded,
                        title: 'Clear for today',
                        message: left == 0
                            ? 'Everything for today is done.'
                            : 'Today is done. $left other ${left == 1 ? 'task' : 'tasks'} can wait.')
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
            if (filtered && sections.every((s) => s.tasks.isEmpty))
              Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                      child: Text('Nothing due this day.',
                          style: TextStyle(color: AppColors.muted)))),
          ]),
        ),
      ),
    ];

    for (final s in sections) {
      if (s.tasks.isEmpty) continue;
      // 2026-12-28: a heading can be closed. "Today" closes by itself once it is clear.
      var closed = false;
      if (s.label != null) {
        final name = s.label!;
        closed = _closed[name] ?? (name == 'Today' && showClear);
        slivers.add(SliverPadding(
          key: ValueKey('head-$name'),
          padding: sidePad,
          sliver: SliverToBoxAdapter(
            child: _SectionHeader(
              label: name,
              count: s.tasks.length,
              closed: closed,
              onToggle: () => setState(() => _closed[name] = !closed),
              actionLabel: s.carried ? 'Move to today' : null,
              onAction: s.carried
                  ? () => tasks.moveToToday(s.tasks.where((t) => !t.done).toList())
                  : null,
            ),
          ),
        ));
      }
      if (closed) continue; // 2026-12-28: hidden until you open it again
      if (s.reorder) {
        // 2026-12-23: hold a card, then drag it up or down. The others slide out of the way.
        slivers.add(SliverPadding(
          key: ValueKey('list-${s.label}'), // 2026-12-28: keeps each list with its own heading
          padding: sidePad,
          sliver: SliverReorderableList(
            itemCount: s.tasks.length,
            itemBuilder: (context, i) => ReorderableDelayedDragStartListener(
              key: ValueKey('drag-${s.tasks[i].id}'),
              index: i,
              child: tile(s.tasks[i]),
            ),
            proxyDecorator: _lift,
            onReorderStart: (_) => HapticFeedback.selectionClick(),
            onReorder: (oldI, newI) {
              if (newI > oldI) newI -= 1; // Flutter counts the new place before the task was lifted out
              tasks.reorder(s.tasks, oldI, newI);
            },
          ),
        ));
      } else {
        slivers.add(SliverPadding(
          key: ValueKey('list-${s.label}'),
          padding: sidePad,
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, i) => tile(s.tasks[i]),
              childCount: s.tasks.length,
            ),
          ),
        ));
      }
    }

    // 2026-12-14: tells people the gestures exist (2026-12-23: and the drag)
    slivers.add(SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
      sliver: SliverToBoxAdapter(
        child: list.isEmpty
            ? const SizedBox.shrink()
            : Center(
                child: Text('Swipe left to delete · hold and drag to reorder',
                    style: TextStyle(color: AppColors.muted, fontSize: 12))),
      ),
    ));

    return Scaffold(
      floatingActionButton: FloatingActionButton(
          tooltip: 'New task', onPressed: _add, child: const Icon(Icons.add_rounded)),
      body: SafeArea(child: CustomScrollView(slivers: slivers)),
    );
  }
}

// 2026-12-20: a small heading above a group of tasks, with an optional text button on the right
// 2026-12-28: tap it (or its arrow) to show or hide the tasks under it
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.label,
    required this.count,
    required this.closed,
    required this.onToggle,
    this.actionLabel,
    this.onAction,
  });
  final String label;
  final int count;
  final bool closed;
  final VoidCallback onToggle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 4),
        child: SizedBox(
          height: 40,
          child: Row(children: [
            Expanded(
              child: InkWell(
                onTap: onToggle,
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 40,
                  child: Row(children: [
                    // the arrow points down when open, right when closed
                    AnimatedRotation(
                      turns: closed ? -0.25 : 0,
                      duration: Motion.of(context),
                      curve: Motion.curve,
                      child: Icon(Icons.keyboard_arrow_down_rounded,
                          size: 22, color: AppColors.muted),
                    ),
                    const SizedBox(width: 4),
                    Text(closed ? '$label · $count' : label,
                        style: TextStyle(
                            color: AppColors.muted, fontWeight: FontWeight.w600, fontSize: 13)),
                  ]),
                ),
              ),
            ),
            if (actionLabel != null) TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ]),
        ),
      );
}

// 2026-12-19: the task card is now its own widget (was the _tile method), so it can
// remember how far it is being swiped for the bin icon animation.
class _TaskTile extends StatefulWidget {
  const _TaskTile({
    required this.task,
    required this.isActive,
    required this.carried,
    required this.onCheck,
    required this.onSelect,
    required this.onDelete,
    this.onReschedule,
    required this.onEdit,
  });
  final Task task;
  final bool isActive;
  final bool carried; // 2026-12-20: open and its day has passed (shown in soft colours)
  final VoidCallback onCheck;
  final VoidCallback onSelect;
  final VoidCallback onDelete;
  final VoidCallback? onReschedule; // 2026-12-20: null for Guests
  final VoidCallback onEdit; // 2026-12-23: tapping the card opens it for editing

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
        // 2026-12-23: tapping the card (not the tick, the play button or the deadline pill) edits the task
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onEdit,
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