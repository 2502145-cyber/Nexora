// 2026-12-20: new file. Today and the next 6 days in a row. A dot means open tasks are due that day.
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/due_format.dart';
import '../core/utils/motion.dart';

class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.counts,
    required this.selected,
    required this.onTap,
  });
  final List<int> counts; // 7 numbers: open tasks due today, tomorrow, ...
  final DateTime? selected; // the day being filtered (null = all)
  final void Function(DateTime day) onTap;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Row(children: [
      for (var i = 0; i < 7; i++)
        Expanded(
          child: _Cell(
            letter: _letters[DateTime(now.year, now.month, now.day + i).weekday - 1],
            number: DateTime(now.year, now.month, now.day + i).day,
            hasTasks: i < counts.length && counts[i] > 0,
            isToday: i == 0,
            selected: selected != null &&
                sameDay(selected!, DateTime(now.year, now.month, now.day + i)),
            onTap: () => onTap(DateTime(now.year, now.month, now.day + i)),
          ),
        ),
    ]);
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.letter,
    required this.number,
    required this.hasTasks,
    required this.isToday,
    required this.selected,
    required this.onTap,
  });
  final String letter;
  final int number;
  final bool hasTasks;
  final bool isToday;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = selected ? AppColors.skyTint : (isToday ? AppColors.mint : Colors.transparent);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: Motion.of(context),
        curve: Motion.curve,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? AppColors.blue : Colors.transparent),
        ),
        child: Column(children: [
          // 2026-12-20: const removed from the TextStyle below (dark mode colours)
          Text(letter, style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 4),
          Text('$number',
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: selected ? AppColors.blue : AppColors.text)),
          const SizedBox(height: 6),
          AnimatedContainer(
            duration: Motion.of(context),
            width: 6,
            height: 6,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasTasks ? AppColors.blue : Colors.transparent),
          ),
        ]),
      ),
    );
  }
}