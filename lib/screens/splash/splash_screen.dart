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
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          // 2026-12-14: the logo fades and grows in gently
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOut,
            builder: (context, v, child) => Opacity(
              opacity: v,
              child: Transform.scale(scale: 0.92 + 0.08 * v, child: child),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              // 2026-12-14: the app icon's symbol replaces the plain leaf icon
              Image.asset('assets/icon/nexora_symbol.png',
                  width: 120, height: 120, semanticLabel: 'Nexora logo'),
              const SizedBox(height: 16),
              const Text('Nexora', style: heading),
              const SizedBox(height: 4),
              const Text('Focus, tasks and progress',
                  style: TextStyle(color: AppColors.muted)),
            ]),
          ),
        ),
      );
}