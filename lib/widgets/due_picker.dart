// 2026-12-20: new file. Chips for choosing a deadline: Today, Tomorrow, Pick date, Add time.
// It holds no state of its own. The screen keeps due/hasTime and gets every change through onChanged.
// 2026-12-28: when you are viewing another day, "Tomorrow" becomes "Next day" (the day after that one).
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/due_format.dart';
import '../core/utils/motion.dart';

class DuePicker extends StatelessWidget {
  const DuePicker({
    super.key,
    required this.due,
    required this.hasTime,
    required this.onChanged,
    this.viewing,
  });
  final DateTime? due; // null = no deadline
  final bool hasTime; // false = only the day matters
  final void Function(DateTime? due, bool hasTime) onChanged;
  final DateTime? viewing; // 2026-12-28: the day picked in the week strip (null = none)

  // The chosen day with the current time of day (or midnight if no time is set)
  DateTime _combine(DateTime day) => hasTime && due != null
      ? DateTime(day.year, day.month, day.day, due!.hour, due!.minute)
      : DateTime(day.year, day.month, day.day);

  // Tapping a day that is already chosen clears the deadline
  void _day(DateTime day) {
    final d = due;
    if (d != null && sameDay(d, day)) {
      onChanged(null, false);
    } else {
      onChanged(_combine(day), hasTime && d != null);
    }
  }

  Future<void> _pickDate(BuildContext context) async {
    final today = dateOnly(DateTime.now());
    final current = due == null ? null : dateOnly(due!);
    // an old (past) deadline must stay inside the allowed range, so the picker does not crash
    final first = current != null && current.isBefore(today) ? current : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? today,
      firstDate: first,
      lastDate: DateTime(today.year + 5, today.month, today.day),
    );
    if (picked == null || !context.mounted) return;
    onChanged(_combine(picked), hasTime && due != null);
  }

  Future<void> _pickTime(BuildContext context) async {
    final d = due;
    final picked = await showTimePicker(
      context: context,
      initialTime: hasTime && d != null
          ? TimeOfDay.fromDateTime(d)
          : const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked == null || !context.mounted) return;
    final day = d ?? DateTime.now(); // a time with no day means today
    onChanged(DateTime(day.year, day.month, day.day, picked.hour, picked.minute), true);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final d = due;
    final isToday = d != null && daysBetween(now, d) == 0;
    // 2026-12-28: "tomorrow" is counted from the day you are viewing
    final base = viewing ?? now;
    final next = DateTime(base.year, base.month, base.day + 1);
    final ahead = viewing != null && !sameDay(viewing!, now);
    final isTomorrow = d != null && sameDay(d, next);
    final isOther = d != null && !isToday && !isTomorrow;
    return Wrap(spacing: 8, runSpacing: 8, children: [
      _Chip(label: 'Today', selected: isToday, onTap: () => _day(now)),
      _Chip(
          label: ahead ? 'Next day' : 'Tomorrow',
          selected: isTomorrow,
          onTap: () => _day(next)),
      _Chip(
          label: isOther ? dayLabel(d) : 'Pick date',
          icon: Icons.calendar_today_rounded,
          selected: isOther,
          onTap: () => _pickDate(context)),
      _Chip(
          label: hasTime && d != null ? timeLabel(d) : 'Add time',
          icon: Icons.schedule_rounded,
          selected: hasTime,
          onTap: () => _pickTime(context),
          // the small x removes only the time and keeps the day
          onClear: hasTime && d != null ? () => onChanged(dateOnly(d), false) : null),
    ]);
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.onClear,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.blue : AppColors.muted;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: Motion.of(context),
        curve: Motion.curve,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.skyTint : AppColors.surface, // 2026-12-20: was Colors.white
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? AppColors.blue : AppColors.line),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 16, color: color), const SizedBox(width: 6)],
          Text(label,
              style: TextStyle(
                  color: selected ? AppColors.blue : AppColors.text,
                  fontWeight: FontWeight.w500)),
          if (onClear != null) ...[
            const SizedBox(width: 6),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onClear,
              child: Icon(Icons.close_rounded, size: 18, color: color),
            ),
          ],
        ]),
      ),
    );
  }
}