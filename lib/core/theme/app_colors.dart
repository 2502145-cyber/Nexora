import 'package:flutter/material.dart';

class AppColors {
  static const bg = Color(0xFFF5F9F7);
  static const surface = Colors.white;
  static const primary = Color(0xFF15803D);
  static const blue = Color(0xFF0284C7);
  static const skyTint = Color(0xFFE0F2FE);
  static const mint = Color(0xFFDCFCE7);
  static const done = Color(0xFF16A34A);
  static const text = Color(0xFF111C18);
  static const muted = Color(0xFF52665E);
  static const line = Color(0xFFDCE7E1);

  // 2026-12-14: the empty tick circle on a task (darker than `line`, so it is easy to see)
  static const outline = Color(0xFF7C938A);

  // 2026-12-14: soft red for swipe-to-delete (gentle, not alarming)
  static const danger = Color(0xFFB91C1C);
  static const dangerTint = Color(0xFFFEE2E2);

  // 2026-12-14: the icon's blue-to-green gradient (kept for later, no longer used on buttons)
  static const brand = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [blue, done],
  );

  // 2026-12-19: routines are violet, so they feel different from the green Focus and To Do screens.
  // To try deep sea blue instead, change only these three colours.
  static const routine = Color(0xFF6D28D9); // main violet (buttons, icons, work blocks)
  static const routineTint = Color(0xFFEDE9FE); // pale violet (backgrounds, badges)
  static const routineSoft = Color(0xFF8B5CF6); // lighter violet (second colour of the ring)
}