import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'core/services/storage_service.dart'; // 2026-12-10
import 'core/services/notification_service.dart'; // 2026-12-20
import 'core/utils/messenger.dart'; // 2026-12-10
import 'core/utils/routine_launch.dart'; // 2026-12-20
import 'providers/auth_provider.dart';
import 'providers/pomodoro_provider.dart';
import 'providers/reminder_provider.dart'; // 2026-12-20
import 'providers/routine_log_provider.dart'; // 2026-12-19
import 'providers/routine_provider.dart'; // 2026-12-19
import 'providers/routine_run_provider.dart'; // 2026-12-19
import 'providers/task_provider.dart';
import 'providers/theme_provider.dart'; // 2026-12-20

// 2026-12-10: async, because saved data must load before the app starts
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); // 2026-12-10: needed before using plugins
  final storage = await StorageService.create(); // 2026-12-10
  final theme = ThemeProvider(storage); // 2026-12-20: first, so the right colours are set before any screen is built
  final auth = AuthProvider(storage); // 2026-12-10: now gets storage
  final tasks = TaskProvider(auth, storage); // 2026-12-10: now gets storage
  final routines = RoutineProvider(auth, storage); // 2026-12-19: saved routines
  final routineLog = RoutineLogProvider(auth, storage); // 2026-12-19: what you did in routines
  // 2026-12-20: schedules a phone notification for each deadline and each scheduled routine
  final notifications = NotificationService()..onTap = RoutineLaunch.open; // 2026-12-20: a tap opens the routine
  final reminders = ReminderProvider(auth, tasks, routines, storage, notifications);

  // 2026-12-20: Focus and routine timers block each other, so each one needs to ask the other
  final pomodoro = PomodoroProvider(auth, tasks, storage);
  final runner = RoutineRunProvider(auth, routineLog, storage); // 2026-12-30: now gets storage
  // 2026-12-30: a routine was under way when the app closed, so open it again
  final resumed = runner.routine;
  if (resumed != null) RoutineLaunch.open(resumed.id);
  pomodoro.routineIsBusy = () => runner.busy;
  runner.focusIsRunning = () => pomodoro.running;
  // 2026-12-22: when the app is in the background, a phone notification tells you a Pomodoro or routine block ended
  pomodoro.scheduleEnd = (at, title, body) {
    notifications.scheduleOnce(NotificationService.focusEndId, at, title, body);
  };
  pomodoro.cancelEnd = () => notifications.cancel(NotificationService.focusEndId);
  runner.scheduleEnd = (at, title, body) {
    notifications.scheduleOnce(NotificationService.routineEndId, at, title, body);
  };
  runner.cancelEnd = () => notifications.cancel(NotificationService.routineEndId);

  // 2026-12-10: on any account change, remove banners so task titles don't leak to the next person
  auth.addListener(() {
    messengerKey.currentState
      ?..clearMaterialBanners()
      ..clearSnackBars();
  });

  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: theme), // 2026-12-20
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: tasks), // 2026-11-21: was ChangeNotifierProvider(create: ...)
      ChangeNotifierProvider.value(value: pomodoro), // 2026-12-20: created above so it can be wired to the routine timer
      ChangeNotifierProvider.value(value: routines), // 2026-12-19
      ChangeNotifierProvider.value(value: routineLog), // 2026-12-19
      ChangeNotifierProvider.value(value: reminders), // 2026-12-20
      // 2026-12-19: the routine timer engine now also writes to the routine log
      ChangeNotifierProvider.value(value: runner), // 2026-12-20: created above
    ],
    child: const NexoraApp(),
  ));
}