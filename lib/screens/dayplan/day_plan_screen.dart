// 2026-12-28: new file. Day Plan: your day hour by hour.
// 2026-12-29: add from the tray, tap to edit, tick, hold to move, drop on the bin to delete.
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/due_format.dart';
import '../../core/utils/motion.dart';
import '../../models/plan_block.dart';
import '../../models/routine.dart';
import '../../models/routine_schedule.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pomodoro_provider.dart';
import '../../providers/routine_provider.dart';
import '../../providers/task_provider.dart';
import '../../widgets/task_sheet.dart';
import '../../widgets/week_strip.dart';
import '../plan/routine_builder_screen.dart';

const double _hour = 72; // height of one hour
const double _left = 56; // room for the hour labels
const _newTask = 'task'; // what is dragged from the "Task" widget

class DayPlanScreen extends StatefulWidget {
  const DayPlanScreen({super.key, this.day});
  final DateTime? day; // null = today

  // slides up from the bottom, like the swipe that opens it
  static Route<void> route(BuildContext context, DateTime? day) => PageRouteBuilder<void>(
        pageBuilder: (_, __, ___) => DayPlanScreen(day: day),
        transitionDuration: Motion.of(context, Motion.slow),
        reverseTransitionDuration: Motion.of(context, Motion.slow),
        transitionsBuilder: (_, animation, __, child) => SlideTransition(
          position: Tween(begin: const Offset(0, 1), end: Offset.zero)
              .animate(CurvedAnimation(parent: animation, curve: Motion.curve)),
          child: child,
        ),
      );

  @override
  State<DayPlanScreen> createState() => _DayPlanScreenState();
}

class _DayPlanScreenState extends State<DayPlanScreen> {
  late DateTime _day = dateOnly(widget.day ?? DateTime.now());
  final _scroll = ScrollController(
      initialScrollOffset: math.max(0, DateTime.now().hour - 1) * _hour);
  final _area = GlobalKey(); // the visible part of the hours
  final _sheetKey = GlobalKey(); // the whole 24 hours
  final _bottom = GlobalKey(); // the tray, which turns into the bin

  // the block being moved
  PlanBlock? _drag;
  int _dragStart = 0;
  Offset _finger = Offset.zero;
  double _fingerFrom = 0;
  double _scrollFrom = 0;
  bool _overBin = false;
  Timer? _edge; // scrolls while you hold near the top or bottom

  @override
  void dispose() {
    _edge?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _say(String text, {VoidCallback? undo}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(text),
          action: undo == null ? null : SnackBarAction(label: 'Undo', onPressed: undo)));
  }

  // nearest quarter hour, kept inside the day
  int _snap(double minutes) =>
      math.min<int>(math.max<int>((minutes / 15).round() * 15, 0), 24 * 60 - 15);

  void _setRoutine(Routine r, RoutineSchedule s) => context.read<RoutineProvider>().save(
      Routine(id: r.id, name: r.name, blocks: r.blocks, rounds: r.rounds, schedule: s));

  // puts a saved routine on the day being shown
  void _placeRoutine(Routine r, int minutes) {
    final s = r.schedule;
    _setRoutine(
        r,
        s == null
            ? RoutineSchedule(minutes: minutes, date: _day)
            : s.movedTo(_day, minutes));
  }

  Future<void> _pickRoutineTime(Routine r) async {
    final t = await showTimePicker(
        context: context, initialTime: const TimeOfDay(hour: 9, minute: 0));
    if (t == null || !mounted) return;
    _placeRoutine(r, t.hour * 60 + t.minute);
  }

  Future<void> _openBuilder([Routine? r]) async {
    final routines = context.read<RoutineProvider>();
    final before = {for (final x in routines.list) x.id};
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => RoutineBuilderScreen(initial: r, isNew: r == null)));
    if (!mounted || r != null) return;
    // a new routine with no time set: ask where it goes on this day
    for (final x in routines.list) {
      if (!before.contains(x.id) && x.schedule == null) {
        await _pickRoutineTime(x);
        return;
      }
    }
  }

  // ---- moving a block ----

  void _lift(PlanBlock b, LongPressStartDetails d) {
    HapticFeedback.mediumImpact();
    setState(() {
      _drag = b;
      _dragStart = b.start;
      _finger = d.globalPosition;
      _fingerFrom = d.globalPosition.dy;
      _scrollFrom = _scroll.offset;
      _overBin = false;
    });
    _edge = Timer.periodic(const Duration(milliseconds: 16), (_) => _autoScroll());
  }

  void _move(Offset finger) {
    final b = _drag;
    if (b == null) return;
    _finger = finger;
    final bin = _bottom.currentContext?.findRenderObject() as RenderBox?;
    final overBin = bin != null && finger.dy > bin.localToGlobal(Offset.zero).dy;
    final dy = finger.dy - _fingerFrom + _scroll.offset - _scrollFrom;
    final start = _snap(b.start + dy * 60 / _hour);
    if (start != _dragStart) HapticFeedback.selectionClick();
    setState(() {
      _dragStart = start;
      _overBin = overBin;
    });
  }

  void _autoScroll() {
    final box = _area.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !_scroll.hasClients || _overBin) return;
    final top = box.localToGlobal(Offset.zero).dy;
    var step = 0.0;
    if (_finger.dy < top + 60) step = -8;
    if (_finger.dy > top + box.size.height - 60) step = 8;
    if (step == 0) return;
    final to = math.min<double>(
        math.max<double>(_scroll.offset + step, 0), _scroll.position.maxScrollExtent);
    if (to == _scroll.offset) return;
    _scroll.jumpTo(to);
    _move(_finger);
  }

  Future<void> _drop() async {
    _edge?.cancel();
    final b = _drag;
    if (b == null) return;
    if (_overBin) {
      await _delete(b);
    } else if (_dragStart != b.start) {
      await _moveTo(b, _dragStart);
    }
    if (mounted) {
      setState(() {
        _drag = null;
        _overBin = false;
      });
    }
  }

  Future<void> _moveTo(PlanBlock b, int start) async {
    final t = b.task;
    if (t != null) {
      context.read<TaskProvider>().setDue(
          t, DateTime(_day.year, _day.month, _day.day, start ~/ 60, start % 60), true);
      return;
    }
    final r = b.routine!;
    final s = r.schedule!;
    var every = false;
    if (s.repeatsOn(_day)) {
      final choice = await _ask('Move "${r.name}"', 'Just this day', 'Every time');
      if (choice == null || !mounted) return;
      every = choice;
    }
    _setRoutine(r, s.movedTo(_day, start, every: every));
  }

  // false = first button, true = second button, null = cancelled
  Future<bool?> _ask(String title, String first, String second) => showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(title: Text(title), actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(first)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(second)),
        ]),
      );

  Future<void> _delete(PlanBlock b) async {
    final t = b.task;
    if (t != null) {
      final tasks = context.read<TaskProvider>();
      final index = tasks.list.indexOf(t);
      tasks.remove(t);
      _say('"${t.title}" deleted', undo: () => tasks.restore(t, index));
      return;
    }
    final r = b.routine!;
    final routines = context.read<RoutineProvider>();
    final everywhere = await _ask('Remove "${r.name}"', 'Off this day', 'Delete routine');
    if (everywhere == null || !mounted) return;
    if (everywhere) {
      final index = routines.list.indexOf(r);
      routines.remove(r);
      _say('"${r.name}" deleted', undo: () => routines.restore(r, index));
    } else {
      _setRoutine(r, r.schedule!.skip(_day));
      _say('"${r.name}" taken off this day', undo: () => routines.save(r));
    }
  }

  // something from the tray was dropped on the hours
  void _accept(DragTargetDetails<Object> d) {
    final box = _sheetKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final start = _snap((box.globalToLocal(d.offset).dy - 8) * 60 / _hour);
    final item = d.data;
    if (item is Routine) {
      _placeRoutine(item, start);
    } else {
      showTaskSheet(context,
          viewing: _day,
          startAt: DateTime(_day.year, _day.month, _day.day, start ~/ 60, start % 60));
    }
  }

  @override
  Widget build(BuildContext context) {
    final allowed = context.watch<AuthProvider>().canUseDeadlines;
    final tasks = context.watch<TaskProvider>().list;
    final routines = context.watch<RoutineProvider>().list;
    // only these two, so the screen does not rebuild every second of the timer
    final focus = context.select<PomodoroProvider, int>((p) => p.focusMin);
    final rest = context.select<PomodoroProvider, int>((p) => p.breakMin);

    final now = DateTime.now();
    final blocks = PlanBlock.forDay(tasks, routines, _day, focus, rest);
    final counts = [
      for (var i = 0; i < 7; i++)
        PlanBlock.forDay(
                tasks, routines, DateTime(now.year, now.month, now.day + i), focus, rest)
            .length
    ];

    return Scaffold(
      appBar: AppBar(title: Text('Day Plan · ${dayLabel(_day)}')),
      body: !allowed
          ? Center(
              child: Text('Day Plan · Not available in Guest mode',
                  style: TextStyle(color: AppColors.muted)))
          : SafeArea(
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: WeekStrip(
                      counts: counts,
                      selected: _day,
                      onTap: (d) => setState(() => _day = d)),
                ),
                Expanded(
                  child: DragTarget<Object>(
                    key: _area,
                    onAcceptWithDetails: _accept,
                    builder: (context, coming, _) => SingleChildScrollView(
                      controller: _scroll,
                      child: SizedBox(
                        key: _sheetKey,
                        height: 24 * _hour + 16,
                        child: LayoutBuilder(
                          builder: (context, box) => Stack(children: [
                            for (var h = 0; h < 24; h++) ..._hourLine(h),
                            for (final b in blocks) _block(b, box.maxWidth - _left - 16),
                            if (sameDay(_day, now))
                              Positioned(
                                top: (now.hour * 60 + now.minute) * _hour / 60 + 8,
                                left: _left - 6,
                                right: 16,
                                child: IgnorePointer(
                                    child: Container(height: 2, color: AppColors.danger)),
                              ),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
                AnimatedSwitcher(
                  key: _bottom,
                  duration: Motion.of(context),
                  child: _drag == null ? _tray(routines) : _bin(),
                ),
              ]),
            ),
    );
  }

  // the widgets at the bottom: tap one, or hold and drag it onto an hour
  Widget _tray(List<Routine> routines) => SizedBox(
        key: const ValueKey('tray'),
        height: 92,
        child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            children: [
              _widget('Task', Icons.add_task_rounded, AppColors.blue, AppColors.skyTint,
                  data: _newTask, onTap: () => showTaskSheet(context, viewing: _day)),
              _widget('New routine', Icons.add_rounded, AppColors.routine,
                  AppColors.routineTint,
                  onTap: () => _openBuilder()),
              for (final r in routines)
                _widget(r.name, Icons.layers_rounded, AppColors.routine, AppColors.routineTint,
                    data: r, onTap: () => _pickRoutineTime(r)),
            ]),
      );

  Widget _widget(String label, IconData icon, Color color, Color tint,
      {Object? data, required VoidCallback onTap}) {
    final card = Material(
      color: tint,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 92,
          height: 72,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: color),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: data == null
          ? card
          : LongPressDraggable<Object>(
              data: data,
              dragAnchorStrategy: pointerDragAnchorStrategy,
              feedback: Opacity(opacity: 0.9, child: card),
              childWhenDragging: Opacity(opacity: 0.4, child: card),
              child: card),
    );
  }

  Widget _bin() => Container(
        key: const ValueKey('bin'),
        height: 92,
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
            color: AppColors.dangerTint,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
                color: _overBin ? AppColors.danger : Colors.transparent, width: 2)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedScale(
              scale: _overBin ? 1.3 : 1,
              duration: Motion.of(context, Motion.fast),
              child: Icon(Icons.delete_outline_rounded, color: AppColors.danger)),
          const SizedBox(height: 4),
          Text('Drop here to delete', style: TextStyle(color: AppColors.danger, fontSize: 12)),
        ]),
      );

  List<Widget> _hourLine(int h) => [
        Positioned(
          top: h * _hour,
          left: 8,
          child: Text('${h % 12 == 0 ? 12 : h % 12} ${h < 12 ? 'AM' : 'PM'}',
              style: TextStyle(color: AppColors.muted, fontSize: 11)),
        ),
        Positioned(
          top: h * _hour + 8,
          left: _left,
          right: 16,
          child: Container(height: 1, color: AppColors.line),
        ),
      ];

  // Tasks are blue, routines violet, ticked tasks grey
  Widget _block(PlanBlock b, double width) {
    final t = b.task;
    final done = t?.done ?? false;
    final lifted = _drag?.id == b.id;
    final start = lifted ? _dragStart : b.start;
    final color =
        done ? AppColors.muted : (t == null ? AppColors.routine : AppColors.blue);
    final tint =
        done ? AppColors.line : (t == null ? AppColors.routineTint : AppColors.skyTint);
    final shown =
        math.min<int>(math.max<int>(b.minutes, PlanBlock.shortest), 24 * 60 - start);
    final w = width / b.columns;
    final from = DateTime(2000, 1, 1, start ~/ 60, start % 60);
    final when = b.auto && !lifted ? 'No time set' : timeLabel(from);
    return AnimatedPositioned(
      key: ValueKey(b.id),
      duration: Motion.of(context, lifted ? Motion.fast : Motion.normal),
      curve: Motion.curve,
      top: start * _hour / 60 + 8,
      left: _left + b.column * w,
      width: w - 4,
      height: math.max<double>(shown * _hour / 60 - 2, 30),
      child: GestureDetector(
        onTap: () => t != null
            ? showTaskSheet(context, edit: t, viewing: _day)
            : _openBuilder(b.routine),
        onLongPressStart: (d) => _lift(b, d),
        onLongPressMoveUpdate: (d) => _move(d.globalPosition),
        onLongPressEnd: (_) => _drop(),
        onLongPressCancel: () {
          _edge?.cancel();
        },
        child: AnimatedScale(
          scale: lifted ? 1.03 : 1,
          duration: Motion.of(context, Motion.fast),
          child: Container(
            clipBehavior: Clip.hardEdge,
            padding: const EdgeInsets.fromLTRB(6, 4, 8, 4),
            decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: color, width: lifted ? 2 : 1),
                boxShadow: lifted
                    ? [BoxShadow(color: AppColors.shadow, blurRadius: 16, spreadRadius: 4)]
                    : const []),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (t != null)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => context.read<TaskProvider>().toggle(t),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                        done ? Icons.check_circle_rounded : Icons.circle_outlined,
                        size: 22,
                        color: done ? AppColors.done : AppColors.outline),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(Icons.layers_rounded, size: 20, color: color),
                ),
              const SizedBox(width: 4),
              Expanded(
                child: SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(b.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            decoration: done ? TextDecoration.lineThrough : null)),
                    Text('$when · ${b.minutes} min',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: color, fontSize: 12)),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}