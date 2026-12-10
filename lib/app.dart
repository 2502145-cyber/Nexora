import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/messenger.dart'; // 2026-11-21
import 'screens/splash/splash_screen.dart';

class NexoraApp extends StatelessWidget {
  const NexoraApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Nexora',
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: messengerKey, // 2026-11-21
        theme: buildTheme(),
        home: const SplashScreen(),
      );
}