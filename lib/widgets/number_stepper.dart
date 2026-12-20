// 2026-12-19: new file. A  -  7  +  control. The number rolls (Odometer) when it changes.
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import 'odometer.dart';

class NumberStepper extends StatelessWidget {
  const NumberStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 99,
    this.step = 1,
    this.unit = '', // text after the number, e.g. ' rounds'
    this.width = 64, // room for the number and its unit
  });
  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;
  final int step;
  final String unit;
  final double width;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          tooltip: 'Less',
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: value - step >= min ? () => onChanged(value - step) : null,
        ),
        SizedBox(
          width: width,
          child: Center(
            child: Odometer(
              value: value,
              suffix: unit,
              // 2026-12-20: not const any more (AppColors.text changes in dark mode)
              style: TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 16, color: AppColors.text),
            ),
          ),
        ),
        IconButton(
          tooltip: 'More',
          icon: const Icon(Icons.add_circle_outline),
          onPressed: value + step <= max ? () => onChanged(value + step) : null,
        ),
      ]);
}