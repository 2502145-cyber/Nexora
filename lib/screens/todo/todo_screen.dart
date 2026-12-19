import 'dart:math' as math; // 2026-12-19
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // 2026-12-14: for the small vibration when a task is ticked
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/motion.dart'; // 2026-12-19
import '../../models/task.dart'; // 2026-11-22
import '../../providers/pomodoro_provider.dart';
import '../../providers/task_provider.dart';
import '../../widgets/draw_check.dart'; // 2026-12-19
import '../../widgets/empty_state.dart'; // 2026-12-14
import '../../widgets/free_banner.dart';
import '../../widgets/odometer.dart'; // 2026-12-19

class TodoScreen extends StatelessWidget {
  const TodoScreen({super.key});

  void _add(BuildContext context) {
    final c = TextEditingController();
    int target = 0;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        void submit() {
          if (c.text.trim().isNotEmpty) {
            context.read<TaskProvider>().add(c.text.trim(), target: target);
          }
          Navigator.pop(ctx);
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('New task', style: heading), // 2026-12-14
                const SizedBox(height: 12),
                TextField(
                  controller: c,
                  autofocus: true,
                  decoration: const InputDecoration(hintText: 'What do you want to get done?'),
                  onSubmitted: (_) => submit(),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  const Text('Pomodoros', style: TextStyle(color: AppColors.muted)),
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

  // 2026-12-14: deletes a task and offers Undo, which puts it back in the same place
  void _delete(BuildContext context, Task t, TaskProvider tasks) {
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

  @override
  Widget build(BuildContext context) {
    final tasks = context.watch<TaskProvider>();
    final pomo = context.watch<PomodoroProvider>();
    final list = tasks.list;
    final left = list.where((t) => !t.done).length; // 2026-12-14
    final allDone = list.isNotEmpty && list.every((t) => t.done);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
          tooltip: 'New task',
          onPressed: () => _add(context),
          child: const Icon(Icons.add_rounded)),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 96), children: [
          const Text('Today', style: heading),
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
                        style: const TextStyle(color: AppColors.muted)),
                  ),
          ),
          const SizedBox(height: 16),
          // 2026-12-19: the "You're free" banner grows and fades in (its tick then draws itself)
          AnimatedSize(
            duration: Motion.of(context),
            curve: Motion.curve,
            child: AnimatedSwitcher(
              duration: Motion.of(context),
              child: allDone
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
          for (final t in list)
            _TaskTile(
              key: ValueKey(t.id), // 2026-12-19: keeps each card's own state when a neighbour is deleted
              task: t,
              isActive: pomo.activeTaskId == t.id,
              onCheck: () {
                if (!t.done) HapticFeedback.lightImpact(); // only when ticking, not un-ticking
                tasks.toggle(t);
              },
              // 2026-11-22: marks the task for the timer, does not start it
              onSelect: () => pomo.toggleActive(t.id),
              onDelete: () => _delete(context, t, tasks),
            ),
          // 2026-12-14: tells people the swipe exists
          if (list.isNotEmpty)
            const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Center(
                    child: Text('Swipe a task left to delete it',
                        style: TextStyle(color: AppColors.muted, fontSize: 12)))),
        ]),
      ),
    );
  }
}

// 2026-12-19: the task card is now its own widget (was the _tile method), so it can
// remember how far it is being swiped for the bin icon animation.
class _TaskTile extends StatefulWidget {
  const _TaskTile({
    super.key,
    required this.task,
    required this.isActive,
    required this.onCheck,
    required this.onSelect,
    required this.onDelete,
  });
  final Task task;
  final bool isActive;
  final VoidCallback onCheck;
  final VoidCallback onSelect;
  final VoidCallback onDelete;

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
            child: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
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
                if (t.target > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: t.target > 8
                        ? Text('${t.completed}/${t.target} Pomodoros',
                            style: const TextStyle(color: AppColors.muted))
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