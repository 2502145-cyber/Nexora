// 2026-12-19: new file. A route that fades in instead of sliding.
// Used for splash -> login -> tabs. Plan routes (builder, runner) keep the default route so their Hero still flies.
import 'package:flutter/material.dart';
import 'motion.dart';

// Use it like: Navigator.pushReplacement(context, fadeRoute(context, const MainShell()));
// Hero widgets still fly on this route. With "reduce motion" on, it switches instantly.
Route<T> fadeRoute<T>(BuildContext context, Widget page) => PageRouteBuilder<T>(
      pageBuilder: (_, __, ___) => page,
      transitionDuration: Motion.of(context, Motion.slow),
      reverseTransitionDuration: Motion.of(context, Motion.slow),
      transitionsBuilder: (_, animation, __, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Motion.curve),
        child: child,
      ),
    );