import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // 2026-12-20
import 'package:provider/provider.dart'; // 2026-12-20
import 'providers/theme_provider.dart'; // 2026-12-20
import 'core/theme/app_colors.dart'; // 2026-12-20
import 'core/theme/app_theme.dart';
import 'core/utils/messenger.dart'; // 2026-11-21
import 'screens/splash/splash_screen.dart';

class NexoraApp extends StatelessWidget {
  const NexoraApp({super.key});
  @override
  Widget build(BuildContext context) {
    context.watch<ThemeProvider>(); // 2026-12-20: build the theme again when light/dark changes
    return MaterialApp(
      title: 'Nexora',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messengerKey, // 2026-11-21
      theme: buildTheme(), // 2026-12-20: reads AppColors.dark, so it is the light or the dark theme
      // 2026-12-20: phone status bar icons are dark on light screens and light on dark ones
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: AppColors.dark ? Brightness.light : Brightness.dark,
          systemNavigationBarColor: AppColors.surface,
          systemNavigationBarIconBrightness: AppColors.dark ? Brightness.light : Brightness.dark,
        ),
        child: child!,
      ),
      home: const SplashScreen(),
    );
  }
}