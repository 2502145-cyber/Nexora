// 2026-12-19: new file. Build a routine by tapping block widgets.
// Tap a block at the bottom and it is added to your routine above. Tap a block to edit it, drag the handle to reorder.
// 2026-12-20: `const` removed from widgets that use AppColors or heading (their colours change in dark mode).
// 2026-12-20: a "reminder" row opens a popup for the routine's time and days.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/motion.dart';
import '../../models/routine.dart';
import '../../models/routine_schedule.dart'; // 2026-12-20
import '../../providers/routine_provider.dart';
import '../../widgets/number_stepper.dart';
import '../../widgets/schedule_picker.dart'; // 2026-12-20

class RoutineBuilderScreen extends StatefulWidget {
  const RoutineBuilderScreen({super.key, this.initial, this.isNew = true});
  final Routine? initial; // a saved routine to edit, or a preset to start from (null = blank)
  final bool isNew; // false only when editing a routine that is already saved

  @override
  State<RoutineBuilderScreen> createState() => _RoutineBuilderScreenState();
}

class _RoutineBuilderScreenState extends State<RoutineBuilderScreen> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late final List<Block> _blocks = List.of(widget.initial?.blocks ?? <Block>[]);
  late int _rounds = widget.initial?.rounds ?? 1;
  late RoutineSchedule? _schedule = widget.initial?.schedule; // 2026-12-20
  final _scroll = ScrollController();

  @override
  void dispose() {
    _name.dispose();
    _scroll.dispose();
    super.dispose();
  }

  int get _total => _blocks.fold<int>(0, (sum, b) => sum + b.seconds) * _rounds;

  // 2026-12-19: Reps blocks have no length, so the total says "+ reps" when there are any
  String get _totalText {
    final hasReps = _blocks.any((b) => b.isReps);
    if (!hasReps) return durationText(_total);
    return _total == 0 ? 'reps only' : '${durationText(_total)} + reps';
  }

  void _say(String message) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  // Tapping a block widget adds it to the end of the routine
  void _add(BlockType type) {
    HapticFeedback.lightImpact();
    setState(() => _blocks.add(Block.fromType(type)));
    // slide the list down so the new block is visible
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.maxScrollExtent,
          duration: Motion.of(context), curve: Motion.curve);
    });
    if (type == BlockType.custom) _edit(_blocks.length - 1); // a custom block needs a name
  }

  Future<void> _edit(int i) async {
    final changed = await showModalBottomSheet<Block>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _BlockSheet(block: _blocks[i]),
    );
    if (changed != null && mounted) setState(() => _blocks[i] = changed);
  }

  void _remove(int i) => setState(() => _blocks.removeAt(i));

  void _reorder(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1; // Flutter counts the new place before the item is removed
    setState(() {
      final b = _blocks.removeAt(oldIndex);
      _blocks.insert(newIndex, b);
    });
  }

  // 2026-12-20: a small popup for the routine's reminder time and days
  Future<void> _editSchedule() async {
    var s = _schedule;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Reminder', style: heading),
                const SizedBox(height: 12),
                SchedulePicker(schedule: s, onChanged: (v) => setS(() => s = v)),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: FilledButton.styleFrom(backgroundColor: AppColors.routine),
                    child: const Text('Done'),
                  ),
                ),
              ]),
        ),
      ),
    );
    if (mounted) setState(() => _schedule = s);
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) return _say('Give your routine a name');
    if (_blocks.isEmpty) return _say('Add at least one block');
    context.read<RoutineProvider>().save(Routine(
          id: widget.initial?.id ?? newId(), // same id = replaces the old version
          name: name,
          blocks: List.of(_blocks),
          rounds: _rounds,
          schedule: _schedule, // 2026-12-20
        ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.bg,
          surfaceTintColor: Colors.transparent,
          title: Text(widget.isNew ? 'New routine' : 'Edit routine',
              style: const TextStyle(
                  fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w700, fontSize: 20)),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton(
                onPressed: _save,
                style: TextButton.styleFrom(foregroundColor: AppColors.routine),
                child: const Text('Save'),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(hintText: 'Routine name, e.g. Morning study'),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Text('Repeat', style: TextStyle(color: AppColors.muted)),
                  const Spacer(),
                  NumberStepper(
                    value: _rounds,
                    min: 1,
                    max: 20,
                    unit: _rounds == 1 ? ' round' : ' rounds',
                    width: 84,
                    onChanged: (v) => setState(() => _rounds = v),
                  ),
                ]),
                // 2026-12-20: tap to set a reminder time and days
                InkWell(
                  onTap: _editSchedule,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(children: [
                      Icon(Icons.alarm_rounded,
                          size: 20,
                          color: _schedule == null ? AppColors.muted : AppColors.routine),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(_schedule?.text ?? 'No reminder',
                              style: TextStyle(
                                  color: _schedule == null ? AppColors.muted : AppColors.routine,
                                  fontWeight: FontWeight.w600))),
                      Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                    ]),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                      color: AppColors.routineTint, borderRadius: BorderRadius.circular(20)),
                  child: Text('Total $_totalText', // 2026-12-19: was durationText(_total)
                      style: TextStyle(
                          color: AppColors.routine, fontWeight: FontWeight.w600)),
                ),
              ]),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: Motion.of(context),
                child: _blocks.isEmpty
                    ? Center(
                        key: ValueKey('hint'),
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Text('Your routine is empty.\nTap a block below to add it.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.muted)),
                        ),
                      )
                    : ReorderableListView.builder(
                        key: const ValueKey('blocks'),
                        scrollController: _scroll,
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                        buildDefaultDragHandles: false, // we show our own handle on each card
                        itemCount: _blocks.length,
                        onReorder: _reorder,
                        itemBuilder: (context, i) => _BlockCard(
                          key: ValueKey(_blocks[i].id),
                          index: i,
                          block: _blocks[i],
                          onTap: () => _edit(i),
                          onRemove: () => _remove(i),
                        ),
                      ),
              ),
            ),
            // The block widgets. Tap one to add it.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 12, 0, 16),
              decoration: BoxDecoration(
                color: AppColors.surface, // 2026-12-20: was Colors.white
                border: Border(top: BorderSide(color: AppColors.line)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Tap a block to add it',
                    style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (final t in BlockType.values)
                      _PaletteItem(type: t, onTap: () => _add(t)),
                    const SizedBox(width: 10),
                  ]),
                ),
              ]),
            ),
          ]),
        ),
      );
}

// One block in your routine. Tap to edit, drag the handle to reorder, x to remove.
class _BlockCard extends StatelessWidget {
  const _BlockCard({
    super.key,
    required this.index,
    required this.block,
    required this.onTap,
    required this.onRemove,
  });
  final int index;
  final Block block;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final rest = block.isRest;
    // the card fades and grows in a little when it is added
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Motion.of(context),
      curve: Motion.curve,
      builder: (context, v, child) =>
          Opacity(opacity: v, child: Transform.scale(scale: 0.96 + 0.04 * v, child: child)),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Container(
          decoration: cardBox(),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                child: Row(children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: rest ? AppColors.mint : AppColors.routineTint),
                    child: Icon(block.type.icon,
                        size: 20, color: rest ? AppColors.primary : AppColors.routine),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(block.title, // 2026-12-19: for a Reps block this is "12 reps"
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                      // 2026-12-19: a Reps block has no length, it waits for Done
                      Text(block.isReps ? 'Tap Done when finished' : durationText(block.seconds),
                          style: TextStyle(color: AppColors.muted)),
                    ]),
                  ),
                  IconButton(
                      tooltip: 'Remove',
                      icon: Icon(Icons.close_rounded, color: AppColors.muted),
                      onPressed: onRemove),
                  ReorderableDragStartListener(
                    index: index,
                    child: Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.drag_indicator_rounded, color: AppColors.outline),
                    ),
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

// One block widget in the bar at the bottom
class _PaletteItem extends StatelessWidget {
  const _PaletteItem({required this.type, required this.onTap});
  final BlockType type;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = type.isRest ? AppColors.primary : AppColors.routine;
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Material(
        color: type.isRest ? AppColors.mint : AppColors.routineTint,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 92,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(type.icon, color: color),
                const SizedBox(height: 6),
                Text(type.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: color)),
                // 2026-12-19: Reps shows its default count instead of "0 s"
                Text(
                    type == BlockType.custom
                        ? 'Name it'
                        : (type.hasReps ? '${type.defaultReps} reps' : durationText(type.defaultSeconds)),
                    style: TextStyle(color: AppColors.muted, fontSize: 12)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// The popup for changing a block's name and length. Closes with the new block, or null if dismissed.
class _BlockSheet extends StatefulWidget {
  const _BlockSheet({required this.block});
  final Block block;

  @override
  State<_BlockSheet> createState() => _BlockSheetState();
}

class _BlockSheetState extends State<_BlockSheet> {
  late final _name = TextEditingController(text: widget.block.name);
  late int _min = widget.block.seconds ~/ 60;
  late int _sec = widget.block.seconds % 60;
  late int _reps = widget.block.reps; // 2026-12-19

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _done() {
    final name = _name.text.trim();
    Navigator.pop(
        context,
        widget.block.copyWith(
          name: name.isEmpty ? widget.block.name : name,
          seconds: widget.block.isReps ? 0 : _min * 60 + _sec, // 2026-12-19: a Reps block never has a length
          reps: _reps,
        ));
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.of(context).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Edit block', style: heading),
            const SizedBox(height: 12),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Block name'),
            ),
            const SizedBox(height: 12),
            // 2026-12-19: a Reps block is edited by its count, every other block by its length
            if (widget.block.isReps)
              Row(children: [
                Text('Reps', style: TextStyle(color: AppColors.muted)),
                const Spacer(),
                NumberStepper(
                    value: _reps,
                    min: 1,
                    max: 200,
                    onChanged: (v) => setState(() => _reps = v)),
              ])
            else ...[
              // a block can never be shorter than 5 seconds
              Row(children: [
                Text('Minutes', style: TextStyle(color: AppColors.muted)),
                const Spacer(),
                NumberStepper(
                    value: _min,
                    min: _sec == 0 ? 1 : 0,
                    max: 180,
                    onChanged: (v) => setState(() => _min = v)),
              ]),
              Row(children: [
                Text('Seconds', style: TextStyle(color: AppColors.muted)),
                const Spacer(),
                NumberStepper(
                    value: _sec,
                    min: _min == 0 ? 5 : 0,
                    max: 55,
                    step: 5,
                    onChanged: (v) => setState(() => _sec = v)),
              ]),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _done,
                style: FilledButton.styleFrom(backgroundColor: AppColors.routine),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      );
}