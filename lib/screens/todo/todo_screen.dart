import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../models/task.dart'; // 2026-11-22
import '../../providers/pomodoro_provider.dart';
import '../../providers/task_provider.dart';
import '../../widgets/free_banner.dart';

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
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: c,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'New task'),
              onSubmitted: (_) => submit(),
            ),
            const SizedBox(height: 12),
            Row(children: [
              const Text('Pomodoros:'),
              IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: target > 0 ? () => setS(() => target--) : null),
              Text(target == 0 ? 'None' : '$target'),
              IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: target < 12 ? () => setS(() => target++) : null),
              const Spacer(),
              FilledButton(onPressed: submit, child: const Text('Add')),
            ]),
          ]),
        );
      }),
    );
  }

  // 2026-11-22: tile moved into its own method so it can use local variables
  Widget _tile(BuildContext context, Task t, TaskProvider tasks, PomodoroProvider pomo) {
    final isActive = pomo.activeTaskId == t.id;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: isActive
          ? cardBox().copyWith(border: Border.all(color: AppColors.blue, width: 1.5))
          : cardBox(),
      child: ListTile(
        leading: Checkbox(
            value: t.done,
            activeColor: AppColors.done,
            onChanged: (_) => tasks.toggle(t)),
        title: Text(t.title,
            style: TextStyle(
                decoration: t.done ? TextDecoration.lineThrough : null,
                color: t.done ? AppColors.muted : AppColors.text)),
        subtitle: t.target == 0
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 6),
                child: t.target > 8
                    ? Text('${t.completed}/${t.target} Pomodoros',
                        style: const TextStyle(color: AppColors.muted))
                    : Wrap(spacing: 4, children: [
                        for (var i = 0; i < t.target; i++)
                          Icon(i < t.completed ? Icons.circle : Icons.circle_outlined,
                              size: 14,
                              color: i < t.completed ? AppColors.blue : AppColors.muted),
                      ]),
              ),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (!t.done)
  IconButton(
      // 2026-11-22: back to select-only. Marks the task for the timer, does not start it
      icon: Icon(isActive ? Icons.play_circle_filled : Icons.play_circle_outline,
          color: isActive ? AppColors.blue : AppColors.muted),
      onPressed: () => pomo.toggleActive(t.id)),
          IconButton(
              icon: const Icon(Icons.close, size: 18),
              onPressed: () => tasks.remove(t)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasks = context.watch<TaskProvider>();
    final pomo = context.watch<PomodoroProvider>();
    final list = tasks.list;
    return Scaffold(
      floatingActionButton:
          FloatingActionButton(onPressed: () => _add(context), child: const Icon(Icons.add)),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 90), children: [
          const Text('Today', style: heading),
          const SizedBox(height: 12),
          if (list.isNotEmpty && list.every((t) => t.done)) const FreeBanner(),
          if (list.isEmpty)
            const Text('No tasks yet. Tap + to add one.',
                style: TextStyle(color: AppColors.muted)),
          for (final t in list) _tile(context, t, tasks, pomo), // 2026-11-22: was the inline Container
        ]),
      ),
    );
  }
}