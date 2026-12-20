import 'package:flutter/material.dart';

// 2026-12-20: every colour is now a getter that checks `dark`, so the whole app can switch to a dark palette.
// Screens still write AppColors.text, AppColors.line and so on, exactly as before.
// ThemeProvider sets `dark` and then rebuilds the screens. (Because these are no longer constants,
// a widget that uses them cannot be `const`.)
class AppColors {
  static bool dark = false; // 2026-12-20: set only by ThemeProvider

  static Color get bg => dark ? const Color(0xFF0E1511) : const Color(0xFFF5F9F7);
  static Color get surface => dark ? const Color(0xFF17211C) : Colors.white;
  static Color get primary => dark ? const Color(0xFF1FA35A) : const Color(0xFF15803D);
  static Color get blue => dark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
  static Color get skyTint => dark ? const Color(0xFF12303F) : const Color(0xFFE0F2FE);
  static Color get mint => dark ? const Color(0xFF173A28) : const Color(0xFFDCFCE7);
  static Color get done => dark ? const Color(0xFF22C55E) : const Color(0xFF16A34A);
  static Color get text => dark ? const Color(0xFFE6EFEA) : const Color(0xFF111C18);
  static Color get muted => dark ? const Color(0xFF93A8A0) : const Color(0xFF52665E);
  static Color get line => dark ? const Color(0xFF2A3A33) : const Color(0xFFDCE7E1);

  // 2026-12-14: the empty tick circle on a task (darker than `line`, so it is easy to see)
  static Color get outline => dark ? const Color(0xFF5E7A6E) : const Color(0xFF7C938A);

  // 2026-12-14: soft red for swipe-to-delete (gentle, not alarming)
  static Color get danger => dark ? const Color(0xFFF87171) : const Color(0xFFB91C1C);
  static Color get dangerTint => dark ? const Color(0xFF3B1D1D) : const Color(0xFFFEE2E2);

  // 2026-12-20: card shadow (stronger in dark mode, where a pale shadow would not show)
  static Color get shadow => dark ? const Color(0x59000000) : const Color(0x0F111C18);

  // 2026-12-20: the floating message (snackbar) is dark in light mode and a lighter grey-green in dark mode
  static Color get snack => dark ? const Color(0xFF2B3B34) : const Color(0xFF111C18);

  // 2026-12-14: the icon's blue-to-green gradient (kept for later, no longer used on buttons)
  static LinearGradient get brand => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [blue, done],
      );

  // 2026-12-19: routines are violet, so they feel different from the green Focus and To Do screens.
  // To try deep sea blue instead, change only these colours.
  static Color get routine => dark ? const Color(0xFF8B5CF6) : const Color(0xFF6D28D9); // main violet (buttons, icons, work blocks)
  static Color get routineTint => dark ? const Color(0xFF2E2350) : const Color(0xFFEDE9FE); // pale violet (backgrounds, badges)
  static Color get routineSoft => dark ? const Color(0xFFA78BFA) : const Color(0xFF8B5CF6); // lighter violet (second colour of the ring)
}