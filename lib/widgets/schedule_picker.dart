// 2026-12-20: new file. Chips for a routine's reminder: a switch, a time, and which days.
// It holds no state of its own. The screen keeps the schedule and gets every change through onChanged.
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/motion.dart';
import '../models/routine_schedule.dart';

class SchedulePicker extends StatelessWidget {
  const SchedulePicker({super.key, required this.schedule, required this.onChanged});
  final RoutineSchedule? schedule; // null = no reminder
  final ValueChanged<RoutineSchedule?> onChanged;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _all = {1, 2, 3, 4, 5, 6, 7};
  static const _weekdays = {1, 2, 3, 4, 5};

  Future<void> _pickTime(BuildContext context, RoutineSchedule s) async {
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay(hour: s.minutes ~/ 60, minute: s.minutes % 60));
    if (t == null) return;
    onChanged(s.copyWith(minutes: t.hour * 60 + t.minute));
  }

  Future<void> _pickDate(BuildContext context, RoutineSchedule s) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: s.date != null && !s.date!.isBefore(today) ? s.date! : today,
      firstDate: today,
      lastDate: DateTime(today.year + 5, today.month, today.day),
    );
    if (picked == null) return;
    onChanged(RoutineSchedule(minutes: s.minutes, date: picked));
  }

  // Tapping a day adds or removes it. At least one day always stays.
    // Tapping a day adds or removes it. At least one day always stays.
  // 2026-12-31: changing days keeps the one-day moves made in Day Plan
  void _toggle(RoutineSchedule s, int day) {
    if (s.once) {
      return onChanged(RoutineSchedule(minutes: s.minutes, days: {day}, moved: s.moved));
    }
    final days = Set<int>.of(s.days);
    if (days.contains(day)) {
      if (days.length == 1) return;
      days.remove(day);
    } else {
      days.add(day);
    }
    onChanged(RoutineSchedule(minutes: s.minutes, days: days, moved: s.moved));
  }

  void _set(RoutineSchedule s, Set<int> days) =>
      onChanged(RoutineSchedule(minutes: s.minutes, days: days, moved: s.moved));

  @override
  Widget build(BuildContext context) {
    final s = schedule;
    return AnimatedSize(
      duration: Motion.of(context),
      curve: Motion.curve,
      alignment: Alignment.topCenter,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(
              child: Text('Remind me to do this', style: TextStyle(fontWeight: FontWeight.w600))),
          Switch(
            value: s != null,
            // on = 9:00 AM every day, which you can change right away
            onChanged: (v) =>
                onChanged(v ? const RoutineSchedule(minutes: 9 * 60, days: _all) : null),
          ),
        ]),
        if (s != null) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _Chip(
                label: s.timeText,
                icon: Icons.alarm_rounded,
                selected: true,
                onTap: () => _pickTime(context, s)),
            _Chip(
                label: 'Every day',
                selected: !s.once && s.days.length == 7,
                onTap: () => _set(s, _all)),
            _Chip(
                label: 'Weekdays',
                selected: !s.once && s.days.length == 5 && !s.days.contains(6) && !s.days.contains(7),
                onTap: () => _set(s, _weekdays)),
            _Chip(
                label: s.once ? s.dayText : 'Once',
                icon: Icons.calendar_today_rounded,
                selected: s.once,
                onTap: () => _pickDate(context, s)),
          ]),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            for (var i = 0; i < 7; i++)
              _Day(
                  letter: _letters[i],
                  selected: !s.once && s.days.contains(i + 1),
                  onTap: () => _toggle(s, i + 1)),
          ]),
          const SizedBox(height: 8),
          Text('Reminders are planned 4 weeks ahead each time you open Nexora.',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
        ],
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap, this.icon});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.routineTint : AppColors.line,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: selected ? AppColors.routine : AppColors.muted),
                const SizedBox(width: 6),
              ],
              Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: selected ? AppColors.routine : AppColors.muted)),
            ]),
          ),
        ),
      );
}

class _Day extends StatelessWidget {
  const _Day({required this.letter, required this.selected, required this.onTap});
  final String letter;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.routine : AppColors.routineTint,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
                child: Text(letter,
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : AppColors.muted))),
          ),
        ),
      );
}