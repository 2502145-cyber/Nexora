// 2026-12-19: new file. Runs a routine: one ring for the current block, then the next block, and so on.
// 2026-12-19: a Reps block shows the number of reps in the ring and a Done button instead of a timer.
// 2026-12-20: `const` removed from widgets that use AppColors or heading (their colours change in dark mode).
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/motion.dart';
import '../../models/routine.dart';
import '../../providers/routine_run_provider.dart';
import '../../widgets/draw_check.dart';
import '../../widgets/routine_badge.dart';
import '../../widgets/timer_ring.dart';
import '../../widgets/away_question.dart'; // 2026-12-30
class RoutineRunScreen extends StatelessWidget {
  const RoutineRunScreen({super.key});

  // Leaving stops the routine. If it is under way we ask first (risky resets ask for confirmation).
  Future<void> _leave(BuildContext context) async {
    final run = context.read<RoutineRunProvider>();
    if (run.started && !run.finished) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surface, // 2026-12-20: was Colors.white
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('End this routine?'),
          // 2026-12-19: says that what you did so far is kept
          content: const Text('The timer will stop and you will go back to Plan. What you finished so far still counts.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep going')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: AppColors.routine),
              child: const Text('End routine'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    if (!context.mounted) return;
    Navigator.pop(context);
    run.end();
  }

  @override
  Widget build(BuildContext context) {
    final run = context.watch<RoutineRunProvider>();
    final r = run.routine;
    if (r == null) return const Scaffold(); // the routine was ended and this screen is closing

    final step = run.current;
    final rem = run.remainingSeconds;
    final mm = (rem ~/ 60).toString().padLeft(2, '0');
    final ss = (rem % 60).toString().padLeft(2, '0');
    final paused = !run.running && run.started; // a block is under way but the timer is stopped
    final next = run.next;

    return PopScope(
      canPop: false, // the system back button goes through _leave, so it can ask first
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(context);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
              child: Row(children: [
                IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => _leave(context)),
                // the other end of the Hero from the Plan tab
                Hero(tag: 'routine-${r.id}', child: const RoutineBadge(size: 40)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(r.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: heading.copyWith(fontSize: 20)),
                ),
              ]),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: (run.finished || step == null)
                            ? _Finished(routine: r, onDone: () => _leave(context))
                            : Column(mainAxisSize: MainAxisSize.min, children: [
                                if (step.rounds > 1)
                                  Text('Round ${step.round} of ${step.rounds}',
                                      style: TextStyle(color: AppColors.muted)),
                                // the block name fades when the next block begins
                                AnimatedSwitcher(
                                  duration: Motion.of(context),
                                  child: Text(step.block.name, // 2026-12-19: the reps count is shown in the ring
                                      key: ValueKey(run.index),
                                      textAlign: TextAlign.center,
                                      style: heading),
                                ),
                                const SizedBox(height: 20),
                                TimerRing(
                                  progress: run.progress,
                                  finishedCount: run.index, // the ring pulses each time a block ends
                                  // violet for work blocks, green for rest blocks
                                  colors: step.isRest
                                      ? [AppColors.primary, const Color(0xFF4ADE80)]
                                      : [AppColors.routine, AppColors.routineSoft],
                                  // 2026-12-19: a Reps block shows the number of reps, the others show the time
                                  child: step.isReps
                                      ? Column(mainAxisSize: MainAxisSize.min, children: [
                                          Text('${step.block.reps}',
                                              style: digits.copyWith(
                                                  fontSize: 56, fontWeight: FontWeight.w400)),
                                          Text(step.block.reps == 1 ? 'rep' : 'reps',
                                              style: TextStyle(color: AppColors.muted)),
                                        ])
                                      : AnimatedOpacity(
                                          opacity: paused ? 0.55 : 1,
                                          duration: Motion.of(context),
                                          child: Text('$mm:$ss',
                                              style: digits.copyWith(
                                                  fontSize: 56, fontWeight: FontWeight.w400)),
                                        ),
                                ),
                                const SizedBox(height: 20),
                                // how far through the whole routine
                                SizedBox(
                                  width: 220,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: run.overallProgress,
                                      minHeight: 6,
                                      backgroundColor: AppColors.routineTint,
                                      color: AppColors.routine,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                    next == null
                                        ? 'Last block'
                                        : 'Up next: ${next.block.title} · ${next.detail}', // 2026-12-19: detail says "tap Done" for reps
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: AppColors.muted)),
                                const SizedBox(height: 24),
                                // 2026-12-19: Start/Pause for timed blocks, Done for a Reps block.
                                // Only Start starts a timer. Done just confirms you did the reps.
                                // 2026-12-30: first answer about blocks that ended while you were away
                                if (run.awayBlocks > 0)
                                  AwayQuestion(blocks: run.awayBlocks, onAnswer: run.answerAway)
                                else
                                  _RunButton(
                                    label: step.isReps ? 'Done' : (run.running ? 'Pause' : 'Start'),
                                    onTap: step.isReps ? run.completeReps : run.toggle,
                                  ),
                                // Skip is only for rest blocks (work done is work done)
                                AnimatedSize(
                                  duration: Motion.of(context),
                                  curve: Motion.curve,
                                  child: AnimatedSwitcher(
                                    duration: Motion.of(context),
                                    child: step.isRest
                                        ? Padding(
                                            key: const ValueKey('skip'),
                                            padding: const EdgeInsets.only(top: 12),
                                            child: OutlinedButton.icon(
                                              onPressed: run.skip,
                                              style: OutlinedButton.styleFrom(
                                                  shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(16))),
                                              icon: const Icon(Icons.skip_next_rounded),
                                              label: const Text('Skip rest'),
                                            ),
                                          )
                                        : const SizedBox.shrink(key: ValueKey('no-skip')),
                                  ),
                                ),
                              ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// Shown when the last block ends
class _Finished extends StatelessWidget {
  const _Finished({required this.routine, required this.onDone});
  final Routine routine;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        const DrawCheck(done: true, size: 72, playOnStart: true), // the tick draws itself
        const SizedBox(height: 16),
        Text('Routine complete', style: heading),
        const SizedBox(height: 4),
        Text('${routine.name} · ${routine.timeText}', // 2026-12-19: was durationText(totalSeconds)
            style: TextStyle(color: AppColors.muted)),
        const SizedBox(height: 32),
        SizedBox(
          width: 180,
          child: FilledButton(
            onPressed: onDone,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.routine,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: const Text('Done'),
          ),
        ),
      ]);
}

// Same flat rounded-rectangle button as the Focus screen, in violet
// 2026-12-19: takes its label (Start, Pause or Done) instead of a running flag
class _RunButton extends StatelessWidget {
  const _RunButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.routine,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 180,
            height: 56,
            child: Center(
              child: AnimatedSwitcher(
                duration: Motion.of(context, Motion.fast),
                child: Text(label,
                    key: ValueKey(label),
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