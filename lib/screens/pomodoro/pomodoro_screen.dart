import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/pomodoro_provider.dart';
import '../../widgets/timer_ring.dart';

class PomodoroScreen extends StatelessWidget {
  const PomodoroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PomodoroProvider>();
    final m = (p.remaining ~/ 60).toString().padLeft(2, '0');
    final s = (p.remaining % 60).toString().padLeft(2, '0');
    final task = p.activeTask;
    return SafeArea(
      child: Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(p.isFocus ? 'Focus' : 'Break', style: heading),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: task == null
                ? const Text('No task selected. Tap play on a task in To Do.',
                    style: TextStyle(color: AppColors.muted), textAlign: TextAlign.center)
                : Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                        color: AppColors.skyTint, borderRadius: BorderRadius.circular(20)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.task_alt, size: 16, color: AppColors.blue),
                      const SizedBox(width: 6),
                      Flexible(
                          child: Text(
                              task.target > 0
                                  ? '${task.title}  ${task.completed}/${task.target}'
                                  : task.title,
                              overflow: TextOverflow.ellipsis)),
                      const SizedBox(width: 6),
                      InkWell(
                          onTap: p.clearActive,
                          child: const Icon(Icons.close, size: 16, color: AppColors.muted)),
                    ]),
                  ),
          ),
          const SizedBox(height: 20),
          TimerRing(
              progress: p.progress,
              color: p.isFocus ? AppColors.blue : AppColors.primary,
              child: Text('$m:$s', style: digits)),
          const SizedBox(height: 28),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            FilledButton(onPressed: p.toggle, child: Text(p.running ? 'Pause' : 'Start')),
            // 2026-11-22: Skip only appears during breaks
            if (!p.isFocus) ...[
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: p.skip,
                icon: const Icon(Icons.skip_next),
                label: const Text('Skip break'),
              ),
            ],
          ]),
          const SizedBox(height: 20),
          Text('Today: ${p.todayCount} Pomodoros',
              style: const TextStyle(color: AppColors.muted)),
        ]),
      ),
    );
  }
}