import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // 2026-12-10
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart'; // 2026-12-10
import '../auth/auth_screen.dart';
import '../shell/main_shell.dart'; // 2026-12-10

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      // 2026-12-10: a remembered user skips the login screen
      final loggedIn = !context.read<AuthProvider>().isGuest;
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) => loggedIn ? const MainShell() : const AuthScreen()));
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.spa, size: 72, color: AppColors.primary),
            SizedBox(height: 16),
            Text('Nexora', style: heading),
          ]),
        ),
      );
}