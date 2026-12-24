// 2026-12-19: new file. The Plan tab: your routines, plus presets to start from.
// 2026-12-20: each routine card shows its reminder (time and days) when it has one.
// 2026-12-24: hold a routine and drag it up or down to reorder (same lift as the To Do tasks).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // 2026-12-24: the small vibration when a drag starts
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/motion.dart'; // 2026-12-24
import '../../models/routine.dart';
import '../../providers/auth_provider.dart';
import '../../providers/routine_provider.dart';
import '../../providers/routine_run_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/locked_feature_card.dart';
import '../../widgets/routine_badge.dart';
import 'routine_builder_screen.dart';
import 'routine_run_screen.dart';

class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  // isNew = true for a blank routine or a preset (nothing saved yet), false when editing a saved one
  void _open(BuildContext context, {Routine? routine, bool isNew = true}) => Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => RoutineBuilderScreen(initial: routine, isNew: isNew)));

  // Loads the routine into the engine and opens the run screen. It does not start the timer.
  void _start(BuildContext context, Routine r) {
    context.read<RoutineRunProvider>().load(r);
    Navigator.push(context, MaterialPageRoute(builder: (_) => const RoutineRunScreen()));
  }

  // Same idea as deleting a task: swipe, then Undo puts it back where it was
  void _delete(BuildContext context, Routine r, RoutineProvider routines) {
    final index = routines.list.indexWhere((x) => x.id == r.id); // read before removing
    routines.remove(r);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('"${r.name}" deleted'),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(label: 'Undo', onPressed: () => routines.restore(r, index)),
      ));
  }

  // 2026-12-24: how a routine looks while it is dragged: it lifts a little and gets a soft shadow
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
    final auth = context.watch<AuthProvider>();
    // Guests see the same locked card as the Progress tab
    if (!auth.canUseRoutines) {
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Plan', style: heading),
            LockedCard('Not available in Guest mode'),
          ]),
        ),
      );
    }
    final routines = context.watch<RoutineProvider>();
    final list = routines.list;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.routine,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        onPressed: () => _open(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New routine'),
      ),
      // 2026-12-24: slivers instead of a ListView, so a dragged routine can scroll the page near the edges
      body: SafeArea(
        child: CustomScrollView(slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Text('Plan', style: heading),
                const SizedBox(height: 16),
                Text('Start from a preset',
                    style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final p in RoutinePreset.all)
                    _PresetChip(preset: p, onTap: () => _open(context, routine: p.toRoutine())),
                ]),
                const SizedBox(height: 20),
                if (list.isEmpty)
                  EmptyState(
                    icon: Icons.layers_rounded,
                    color: AppColors.routine,
                    tint: AppColors.routineTint,
                    title: 'No routines yet',
                    message: 'Pick a preset above or tap New routine.',
                  ),
              ]),
            ),
          ),
          // hold a card, then drag it up or down. The others slide out of the way.
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverReorderableList(
              itemCount: list.length,
              itemBuilder: (context, i) {
                final r = list[i];
                return ReorderableDelayedDragStartListener(
                  key: ValueKey('drag-${r.id}'),
                  index: i,
                  child: _RoutineCard(
                    key: ValueKey(r.id),
                    routine: r,
                    onOpen: () => _open(context, routine: r, isNew: false),
                    onStart: () => _start(context, r),
                    onDelete: () => _delete(context, r, routines),
                  ),
                );
              },
              proxyDecorator: _lift,
              onReorderStart: (_) => HapticFeedback.selectionClick(),
              onReorder: (oldI, newI) {
                if (newI > oldI) newI -= 1; // Flutter counts the new place before the card was lifted out
                routines.reorder(oldI, newI);
              },
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
            sliver: SliverToBoxAdapter(
              child: list.isEmpty
                  ? const SizedBox.shrink()
                  : Center(
                      child: Text('Swipe left to delete · hold and drag to reorder',
                          style: TextStyle(color: AppColors.muted, fontSize: 12))),
            ),
          ),
        ]),
      ),
    );
  }
}

// A preset as a small tappable widget: icon, name and its length
class _PresetChip extends StatelessWidget {
  const _PresetChip({required this.preset, required this.onTap});
  final RoutinePreset preset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.routineTint,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(preset.icon, size: 20, color: AppColors.routine),
              const SizedBox(width: 8),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(preset.name,
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: AppColors.routine)),
                // 2026-12-19: was durationText(preset.totalSeconds); a Reps block has no length, so it says "+ reps"
                Text(preset.timeText,
                    style: TextStyle(color: AppColors.muted, fontSize: 12)),
              ]),
            ]),
          ),
        ),
      );
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({
    super.key,
    required this.routine,
    required this.onOpen,
    required this.onStart,
    required this.onDelete,
  });
  final Routine routine;
  final VoidCallback onOpen;
  final VoidCallback onStart;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final r = routine;
    final summary = [
      '${r.blocks.length} ${r.blocks.length == 1 ? 'block' : 'blocks'}',
      if (r.rounds > 1) '${r.rounds} rounds',
      r.timeText, // 2026-12-19: was durationText(r.totalSeconds)
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Dismissible(
        key: ValueKey(r.id),
        direction: DismissDirection.endToStart,
        dismissThresholds: const {DismissDirection.endToStart: 0.4},
        background: Container(
          decoration: BoxDecoration(
              color: AppColors.dangerTint, borderRadius: BorderRadius.circular(22)),
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          child: Icon(Icons.delete_outline_rounded, color: AppColors.danger),
        ),
        onDismissed: (_) => onDelete(),
        child: Container(
          decoration: cardBox(),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  // the badge flies to the top of the run screen (Hero)
                  Hero(tag: 'routine-${r.id}', child: const RoutineBadge(size: 44)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(r.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                      const SizedBox(height: 2),
                      Text(summary, style: TextStyle(color: AppColors.muted)),
                      // 2026-12-20: when it reminds you
                      if (r.schedule != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.alarm_rounded, size: 14, color: AppColors.routine),
                            const SizedBox(width: 6),
                            Flexible(
                                child: Text(r.schedule!.text,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.routine))),
                          ]),
                        ),
                      const SizedBox(height: 8),
                      // a tiny picture of the routine: violet = work, green = rest
                      Wrap(spacing: 4, runSpacing: 4, children: [
                        for (final b in r.blocks.take(16))
                          Container(
                            width: 16,
                            height: 6,
                            decoration: BoxDecoration(
                                color: b.isRest ? AppColors.done : AppColors.routine,
                                borderRadius: BorderRadius.circular(3)),
                          ),
                      ]),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: onStart,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.routine,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Start'),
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