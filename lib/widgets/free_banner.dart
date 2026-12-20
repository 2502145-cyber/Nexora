import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import 'draw_check.dart'; // 2026-12-19

class FreeBanner extends StatelessWidget {
  const FreeBanner({super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        // 2026-12-20: not const any more, because AppColors.mint changes in dark mode
        decoration: BoxDecoration(
            color: AppColors.mint, borderRadius: BorderRadius.all(Radius.circular(22))), // 2026-12-14: rounder
        // 2026-12-19: the leaf icon is now a tick that draws itself when the banner appears
        child: Row(children: [
          DrawCheck(done: true, size: 28, playOnStart: true),
          SizedBox(width: 12),
          Expanded(
            child: Text("You're free! Everything for today is done.",
                style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w600)),
          ),
        ]),
      );
}