// 2026-12-19: new file. One place for animation speeds and the "reduce motion" rule.
import 'package:flutter/material.dart';

class Motion {
  // Short and calm: nothing in the app animates for longer than this (except the timer ring)
  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 400);
  static const curve = Curves.easeOutCubic;

  // True when the phone's "reduce motion" / "remove animations" setting is on
  static bool reduced(BuildContext context) => MediaQuery.of(context).disableAnimations;

  // Pass one of the speeds above. Returns zero (so no animation) if reduce motion is on.
  static Duration of(BuildContext context, [Duration d = normal]) =>
      reduced(context) ? Duration.zero : d;
}