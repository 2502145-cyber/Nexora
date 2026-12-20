import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // 2026-12-10
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/fade_route.dart'; // 2026-12-19
import '../../core/utils/motion.dart'; // 2026-12-19
import '../../providers/auth_provider.dart'; // 2026-12-10
import '../auth/auth_screen.dart';
import '../shell/main_shell.dart'; // 2026-12-10

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

// 2026-12-19: needs a ticker now, because the entrance is a sequence (logo, then name, then tagline)
class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  // each piece uses its own slice of the 900 ms, so they overlap and arrive one after another
  late final Animation<double> _logo =
      CurvedAnimation(parent: _c, curve: const Interval(0.0, 0.5, curve: Curves.easeOut));
  late final Animation<double> _name =
      CurvedAnimation(parent: _c, curve: const Interval(0.25, 0.75, curve: Curves.easeOut));
  late final Animation<double> _tagline =
      CurvedAnimation(parent: _c, curve: const Interval(0.5, 1.0, curve: Curves.easeOut));

  @override
  void initState() {
    super.initState();
    // wait one frame so the context can be read for the reduce-motion setting
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (Motion.reduced(context)) {
        _c.value = 1; // everything shows at once
      } else {
        _c.forward();
      }
    });
    // 2026-12-19: a little longer than before (was 1500 ms) so the entrance can finish first
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      // 2026-12-10: a remembered user skips the login screen
      final loggedIn = !context.read<AuthProvider>().isGuest;
      // 2026-12-19: fades to the next screen (was MaterialPageRoute); the logo Hero flies to the login screen
      Navigator.pushReplacement(
          context, fadeRoute(context, loggedIn ? const MainShell() : const AuthScreen()));
    });
  }

  @override
  void dispose() {
    _c.dispose(); // always free a controller we created
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // 2026-12-14: the app icon's symbol replaces the plain leaf icon
            // 2026-12-19: fades and grows in first. The Hero is inside the fade, so its flight to login is not dimmed.
            FadeTransition(
              opacity: _logo,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.92, end: 1).animate(_logo),
                child: Hero(
                  tag: 'nexora-logo',
                  child: Image.asset('assets/icon/nexora_symbol.png',
                      width: 120, height: 120, semanticLabel: 'Nexora logo'),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // 2026-12-20: const removed on the two Texts below (dark mode colours)
            FadeTransition(opacity: _name, child: Text('Nexora', style: heading)),
            const SizedBox(height: 4),
            FadeTransition(
              opacity: _tagline,
              child: Text('Focus, tasks and progress',
                  style: TextStyle(color: AppColors.muted)),
            ),
          ]),
        ),
      );
}