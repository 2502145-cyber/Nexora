import 'dart:math' as math; // 2026-12-19: for the shake
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/fade_route.dart'; // 2026-12-19
import '../../core/utils/motion.dart'; // 2026-12-19
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pomodoro_provider.dart';
import '../../providers/task_provider.dart';
import '../../widgets/auth_pill.dart'; // 2026-12-19
import '../shell/main_shell.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

// 2026-12-19: needs a ticker now, for the shake
class _AuthScreenState extends State<AuthScreen> with SingleTickerProviderStateMixin {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(); // 2026-12-10
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController(); // 2026-12-10
  bool _login = true;
  bool _busy = false; // 2026-12-10: true while hashing, blocks double taps
  bool _showPass = false; // 2026-12-22: the eye icon on the password fields

  // 2026-12-19: one quick side-to-side shake when login or register fails
  late final AnimationController _shake =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 400));

  // 2026-12-10: free the controllers when the screen closes
  @override
  void dispose() {
    _shake.dispose(); // 2026-12-19
    _name.dispose();
    _user.dispose();
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  // 2026-12-19: fades into the tabs (was MaterialPageRoute)
  void _go() => Navigator.pushReplacement(context, fadeRoute(context, const MainShell()));

  // 2026-12-10: async, because hashing takes a moment
  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    // read providers before the await
    final auth = context.read<AuthProvider>();
    final tasks = context.read<TaskProvider>();
    final pomo = context.read<PomodoroProvider>();
    final registering = !_login;
    setState(() => _busy = true);
    final err = registering
        ? await auth.register(_name.text, _user.text, _pass.text)
        : await auth.login(_user.text, _pass.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      if (!Motion.reduced(context)) _shake.forward(from: 0); // 2026-12-19
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    if (registering) {
      // 2026-12-10: ownerKey is the cleaned (lowercase) username
      tasks.transfer('guest', auth.ownerKey);
      pomo.transfer('guest', auth.ownerKey);
    }
    _go();
  }

  // 2026-12-19: Full name and Confirm password grow in and fade when you switch to Register,
  // and shrink away when you switch back. (They used to pop in.)
  Widget _extra(Key key, Widget field) => AnimatedSize(
        duration: Motion.of(context),
        curve: Motion.curve,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: Motion.of(context),
          child: _login
              ? const SizedBox(key: ValueKey('hidden'), width: double.infinity)
              : Padding(
                  key: key,
                  padding: const EdgeInsets.only(bottom: 12),
                  child: field,
                ),
        ),
      );

  // 2026-12-22: the show / hide password icon
  Widget _eye() => IconButton(
        tooltip: _showPass ? 'Hide password' : 'Show password',
        icon: Icon(_showPass ? Icons.visibility_off_rounded : Icons.visibility_rounded),
        onPressed: () => setState(() => _showPass = !_showPass),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              // 2026-12-14: keeps the form a comfortable width on wide screens (Chrome)
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                // 2026-12-19: the shake moves everything sideways a little, then settles
                child: AnimatedBuilder(
                  animation: _shake,
                  builder: (context, child) {
                    final t = _shake.value;
                    final dx = math.sin(t * math.pi * 4) * 10 * (1 - t);
                    return Transform.translate(offset: Offset(dx, 0), child: child);
                  },
                  child: Form(
                    key: _form,
                    child: Column(children: [
                      // 2026-12-14: the app icon's symbol replaces the plain leaf icon
                      // 2026-12-19: Hero, so the logo flies here from the splash screen
                      Hero(
                        tag: 'nexora-logo',
                        child: Image.asset('assets/icon/nexora_symbol.png',
                            width: 96, height: 96, semanticLabel: 'Nexora logo'),
                      ),
                      const SizedBox(height: 8),
                      // 2026-12-20: const removed on the two Texts below (dark mode colours)
                      Text('Nexora', style: heading),
                      const SizedBox(height: 4),
                      Text('Focus, tasks and progress in one calm place.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.muted)),
                      const SizedBox(height: 24),
                      // 2026-12-19: the sliding Log in / Register switch (replaces the "New here? Register" link)
                      AuthPill(
                          isLogin: _login,
                          enabled: !_busy,
                          onChanged: (v) => setState(() => _login = v)),
                      const SizedBox(height: 20),
                      // 2026-12-10: full name, only when registering
                      _extra(
                          const ValueKey('name-box'),
                          TextFormField(
                              key: const ValueKey('name'),
                              controller: _name,
                              decoration: const InputDecoration(labelText: 'Full name'),
                              validator: requiredField)),
                      TextFormField(
                          key: const ValueKey('user'),
                          controller: _user,
                          decoration: const InputDecoration(labelText: 'Username'),
                          validator: _login ? requiredField : usernameField), // 2026-12-10
                      const SizedBox(height: 12),
                      TextFormField(
                          key: const ValueKey('pass'),
                          controller: _pass,
                          obscureText: !_showPass, // 2026-12-22
                          decoration: InputDecoration(labelText: 'Password', suffixIcon: _eye()),
                          validator: _login ? requiredField : passwordField), // 2026-12-10
                      const SizedBox(height: 12),
                      // 2026-12-10: confirm password, only when registering
                      _extra(
                          const ValueKey('confirm-box'),
                          TextFormField(
                              key: const ValueKey('confirm'),
                              controller: _confirm,
                              obscureText: !_showPass, // 2026-12-22: same eye controls both fields
                              decoration: const InputDecoration(labelText: 'Confirm password'),
                              validator: (v) =>
                                  v == _pass.text ? null : 'Passwords do not match')),
                      const SizedBox(height: 12),
                      SizedBox(
                          width: double.infinity,
                          // 2026-12-19: stays enabled while busy (so it keeps its colour); _submit ignores taps then
                          child: FilledButton(
                              onPressed: _submit,
                              // 2026-12-19: the label turns into a small spinner while the password is checked
                              child: AnimatedSwitcher(
                                duration: Motion.of(context, Motion.fast),
                                child: _busy
                                    ? const SizedBox(
                                        key: ValueKey('spinner'),
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2.5, color: Colors.white))
                                    : Text(_login ? 'Log in' : 'Register',
                                        key: ValueKey(_login)),
                              ))),
                      const SizedBox(height: 12),
                      SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                              onPressed: _busy
                                  ? null
                                  : () {
                                      context.read<AuthProvider>().logout();
                                      _go();
                                    },
                              child: const Text('Continue as Guest'))),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}