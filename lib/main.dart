import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'core/services/storage_service.dart'; // 2026-12-10
import 'core/services/notification_service.dart'; // 2026-12-20
import 'core/utils/messenger.dart'; // 2026-12-10
import 'providers/auth_provider.dart';
import 'providers/pomodoro_provider.dart';
import 'providers/reminder_provider.dart'; // 2026-12-20
import 'providers/routine_log_provider.dart'; // 2026-12-19
import 'providers/routine_provider.dart'; // 2026-12-19
import 'providers/routine_run_provider.dart'; // 2026-12-19
import 'providers/task_provider.dart';

// 2026-12-10: async, because saved data must load before the app starts
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); // 2026-12-10: needed before using plugins
  final storage = await StorageService.create(); // 2026-12-10
  final auth = AuthProvider(storage); // 2026-12-10: now gets storage
  final tasks = TaskProvider(auth, storage); // 2026-12-10: now gets storage
  final routines = RoutineProvider(auth, storage); // 2026-12-19: saved routines
  final routineLog = RoutineLogProvider(auth, storage); // 2026-12-19: what you did in routines
  // 2026-12-20: schedules a phone notification for each deadline
  final reminders = ReminderProvider(auth, tasks, storage, NotificationService());

  // 2026-12-10: on any account change, remove banners so task titles don't leak to the next person
  auth.addListener(() {
    messengerKey.currentState
      ?..clearMaterialBanners()
      ..clearSnackBars();
  });

  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: tasks), // 2026-11-21: was ChangeNotifierProvider(create: ...)
      ChangeNotifierProvider(
          create: (_) => PomodoroProvider(auth, tasks, storage)), // 2026-12-10: now gets storage
      ChangeNotifierProvider.value(value: routines), // 2026-12-19
      ChangeNotifierProvider.value(value: routineLog), // 2026-12-19
      ChangeNotifierProvider.value(value: reminders), // 2026-12-20
      // 2026-12-19: the routine timer engine now also writes to the routine log
      ChangeNotifierProvider(create: (_) => RoutineRunProvider(auth, routineLog)),
    ],
    child: const NexoraApp(),
  ));
}