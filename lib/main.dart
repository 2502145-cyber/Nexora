import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'providers/auth_provider.dart';
import 'providers/pomodoro_provider.dart';
import 'providers/task_provider.dart';

void main() {
  final auth = AuthProvider();
  final tasks = TaskProvider(auth); // 2026-11-21: created here so the Pomodoro provider can use it
  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: tasks), // 2026-11-21: was ChangeNotifierProvider(create: ...)
      ChangeNotifierProvider(create: (_) => PomodoroProvider(auth, tasks)), // 2026-11-21: now gets tasks
    ],
    child: const NexoraApp(),
  ));
}