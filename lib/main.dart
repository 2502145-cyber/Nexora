import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'core/services/storage_service.dart'; // 2026-12-10
import 'core/utils/messenger.dart'; // 2026-12-10
import 'providers/auth_provider.dart';
import 'providers/pomodoro_provider.dart';
import 'providers/task_provider.dart';

// 2026-12-10: async, because saved data must load before the app starts
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); // 2026-12-10: needed before using plugins
  final storage = await StorageService.create(); // 2026-12-10
  final auth = AuthProvider(storage); // 2026-12-10: now gets storage
  final tasks = TaskProvider(auth, storage); // 2026-12-10: now gets storage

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
    ],
    child: const NexoraApp(),
  ));
}