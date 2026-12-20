// 2026-12-19: new file. The small violet circle that stands for a routine.
// It is also the Hero: it flies from the routine card on the Plan tab to the top of the run screen.
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

class RoutineBadge extends StatelessWidget {
  const RoutineBadge({super.key, this.size = 44, this.icon = Icons.layers_rounded});
  final double size;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        // 2026-12-20: not const any more (the violet changes in dark mode)
        decoration:
            BoxDecoration(color: AppColors.routineTint, shape: BoxShape.circle),
        child: Icon(icon, size: size * 0.5, color: AppColors.routine),
      );
}