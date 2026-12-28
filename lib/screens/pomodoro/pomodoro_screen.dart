import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/motion.dart'; // 2026-12-19
import '../../models/routine.dart'; // 2026-12-20
import '../../providers/pomodoro_provider.dart';
import '../../providers/routine_run_provider.dart'; // 2026-12-20
import '../plan/routine_run_screen.dart'; // 2026-12-20
import '../../widgets/today_card.dart'; // 2026-12-20
import '../../widgets/odometer.dart'; // 2026-12-19
import '../../widgets/timer_ring.dart';

class PomodoroScreen extends StatelessWidget {
  const PomodoroScreen({super.key});

  // 2026-12-20: opens a routine from the Today card. It does not start it: only the Start button does.
  void _openRoutine(BuildContext context, Routine r) {
    final run = context.read<RoutineRunProvider>();
    final underWay = run.started && !run.finished;
    if (underWay && run.routine?.id != r.id) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('End the current routine first.')));
      return;
    }
    if (!underWay) run.load(r); // a routine that is already under way is just opened again
    Navigator.push(context, MaterialPageRoute(builder: (_) => const RoutineRunScreen()));
  }

  // 2026-12-25: Reset is a risky action, so it asks first
  Future<void> _confirmReset(BuildContext context) async {
    final p = context.read<PomodoroProvider>();
    final worked = p.workedMinutes;
    final message = !p.isFocus
        ? 'The break will start over.'
        : worked < 1
            ? 'Less than a minute done, so nothing is saved.'
            : 'The $worked min you worked stays in Progress.';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(p.isFocus ? 'Reset this session?' : 'Reset this break?'),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reset')),
        ],
      ),
    );
    if (ok == true) p.reset();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PomodoroProvider>();
    final m = (p.remaining ~/ 60).toString().padLeft(2, '0');
    final s = (p.remaining % 60).toString().padLeft(2, '0');
    final task = p.activeTask;
    // 2026-12-19: paused = a session is under way but the timer is stopped
    final paused = !p.running && p.remaining < p.total;
    return SafeArea(
      // 2026-12-14: the screen scrolls if it is too short (landscape) instead of overflowing.
      // On a normal phone everything stays centred.
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  // 2026-12-20: today's deadlines and quick routines (hidden for Guests and when empty)
                  TodayCard(onOpenRoutine: (r) => _openRoutine(context, r)),
                  // 2026-12-19: the title fades between Focus and Break
                  AnimatedSwitcher(
                    duration: Motion.of(context),
                    child: Text(p.isFocus ? 'Focus' : 'Break',
                        key: ValueKey(p.isFocus), style: heading),
                  ),
                  const SizedBox(height: 12),
                  // 2026-12-19: the task chip (or the hint) fades and the space grows or shrinks smoothly
                  AnimatedSize(
                    duration: Motion.of(context),
                    curve: Motion.curve,
                    child: AnimatedSwitcher(
                      duration: Motion.of(context),
                      child: task == null
                          // 2026-12-20: const removed on this Text and the ones below (dark mode colours)
                          ? Text('No task selected. Tap play on a task in To Do.',
                              key: const ValueKey('no-task'),
                              style: TextStyle(color: AppColors.muted),
                              textAlign: TextAlign.center)
                          : Container(
                              key: ValueKey(task.id),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                  color: AppColors.skyTint,
                                  borderRadius: BorderRadius.circular(24)),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                Icon(Icons.task_alt, size: 16, color: AppColors.blue),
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
                                    child: Icon(Icons.close,
                                        size: 16, color: AppColors.muted)),
                              ]),
                            ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  TimerRing(
                      progress: p.progress,
                      finishedCount: p.totalCount, // 2026-12-19: the ring pulses when this goes up by one
                      // 2026-12-14: focus fades blue to green, break stays in greens
                      colors: p.isFocus
                          ? [AppColors.blue, AppColors.done]
                          : [AppColors.primary, const Color(0xFF4ADE80)],
                      // 2026-12-19: the digits dim a little while the timer is paused
                      child: AnimatedOpacity(
                        opacity: paused ? 0.55 : 1,
                        duration: Motion.of(context),
                        child: Text('$m:$s',
                            // 2026-12-14: lighter digits (Regular weight, was SemiBold)
                            style: digits.copyWith(fontSize: 56, fontWeight: FontWeight.w400)),
                      )),
                  const SizedBox(height: 32),
                  // 2026-12-14: flat rounded-rectangle button. Only this button starts the timer.
                  _StartButton(running: p.running, onTap: p.toggle),
                  // 2026-12-25: Reset shows in Relaxed mode only (greyed out until a session is under way)
                  AnimatedSize(
                    duration: Motion.of(context),
                    curve: Motion.curve,
                    child: !p.relaxed
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: OutlinedButton.icon(
                              onPressed: p.underWay ? () => _confirmReset(context) : null,
                              style: OutlinedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16))),
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Reset'),
                            ),
                          ),
                  ),
                  // 2026-11-22: Skip only appears during breaks
                  // 2026-12-19: it fades and grows in and out instead of popping
                  AnimatedSize(
                    duration: Motion.of(context),
                    curve: Motion.curve,
                    child: AnimatedSwitcher(
                      duration: Motion.of(context),
                      child: p.isFocus
                          ? const SizedBox.shrink(key: ValueKey('no-skip'))
                          : Padding(
                              key: const ValueKey('skip'),
                              padding: const EdgeInsets.only(top: 12),
                              child: OutlinedButton.icon(
                                onPressed: p.skip,
                                // 2026-12-14: same corner shape as the Start button
                                style: OutlinedButton.styleFrom(
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16))),
                                icon: const Icon(Icons.skip_next_rounded),
                                label: const Text('Skip break'),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // 2026-12-19: the number rolls when a session finishes
                  Odometer(
                    value: p.todayCount,
                    prefix: 'Today: ',
                    suffix: p.todayCount == 1 ? ' Pomodoro' : ' Pomodoros',
                    style: TextStyle(color: AppColors.muted),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// 2026-12-14: rounded-rectangle Start/Pause button: flat green, no gradient or shadow.
// Material + InkWell gives the ripple when you tap it.
class _StartButton extends StatelessWidget {
  const _StartButton({required this.running, required this.onTap});
  final bool running;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 180,
            height: 56,
            child: Center(
              // 2026-12-19: the label cross-fades between Start and Pause
              child: AnimatedSwitcher(
                duration: Motion.of(context, Motion.fast),
                child: Text(running ? 'Pause' : 'Start',
                    key: ValueKey(running),
                    style: const TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: Colors.white)),
              ),
            ),
          ),
        ),
      );
}